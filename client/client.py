"""Live meeting transcription for a PC without a GPU, through the Vocametrix API.

Two sources are captured separately: the microphone ("Moi") and the PC sound
through WASAPI loopback of every output, summed ("Autres", i.e. the other
participants on Teams/Zoom). Each source is streamed to
wss://platform.vocametrix.com/api/live-speech-to-text (PCM 16 kHz, 16-bit,
mono) and every sentence that comes back is appended to a text file as
`[HH:MM:SS] Source: text`. Audio is never written to disk.

Billing is per second of audio sent, so silence is not sent: a block goes out
only while someone speaks, plus a short tail of silence that lets the service
close the sentence.

The API key is read from %LOCALAPPDATA%\\reunion\\cle.txt, written by
PowerShell's ConvertFrom-SecureString (Windows DPAPI, current user only).
"""
import argparse
import contextlib
import ctypes
import ctypes.wintypes
import json
import os
import queue
import sys
import threading
import time
import urllib.request
import warnings
from datetime import datetime
from pathlib import Path

import numpy as np
import soundcard as sc
from websockets.exceptions import ConnectionClosed, InvalidStatus
from websockets.sync.client import connect

SR = 16000
BLOCK = SR // 10                 # 0.1 s
SPEECH_RMS = 0.01                # shortcut: fixed energy gate, not a VAD; raise it if a noisy room is billed
TAIL_S = 1.5                     # silence sent after speech so the service ends the sentence
ECHO_MARGIN_S = 0.3
SILENT_PC_ALERT = 8
SERVER = "wss://platform.vocametrix.com/api/live-speech-to-text"
CREDITS_URL = "https://platform.vocametrix.com/api/credits"
KEY_FILE = Path(os.environ.get("LOCALAPPDATA", "")) / "reunion" / "cle.txt"
LOCALES = {"fr": "fr-FR", "en": "en-US", "de": "de-DE", "it": "it-IT", "es": "es-ES"}
# Close codes and statuses that retrying cannot fix.
FATAL = {401: "clé API absente", 403: "clé API refusée ou compte inactif", 429: "crédits Vocametrix épuisés",
         4002: "crédits Vocametrix épuisés"}
warnings.filterwarnings("ignore", category=sc.SoundcardRuntimeWarning)

write_lock = threading.Lock()
pc_speech_at = 0.0
said = {"Moi": 0, "Autres": 0}
stop = threading.Event()


def write_line(path, source, text):
    with write_lock, open(path, "a", encoding="utf-8") as f:
        f.write(f"[{datetime.now():%H:%M:%S}] {source}: {text}\n")


def read_key():
    """Decrypt the DPAPI blob written by ConvertFrom-SecureString (hex of UTF-16LE text)."""
    if not KEY_FILE.exists():
        return None
    blob = bytes.fromhex(KEY_FILE.read_text().strip())

    class BLOB(ctypes.Structure):
        _fields_ = [("cbData", ctypes.wintypes.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]

    src = BLOB(len(blob), ctypes.cast(ctypes.create_string_buffer(blob, len(blob)), ctypes.POINTER(ctypes.c_char)))
    out = BLOB()
    if not ctypes.windll.crypt32.CryptUnprotectData(ctypes.byref(src), None, None, None, None, 0, ctypes.byref(out)):
        return None
    data = ctypes.string_at(out.pbData, out.cbData)
    ctypes.windll.kernel32.LocalFree(out.pbData)
    return data.decode("utf-16-le").strip()


def gate(blocks, tail_blocks):
    """Keep speech blocks and a short silent tail after them; drop the rest (not billed)."""
    quiet = tail_blocks
    for block in blocks:
        if np.sqrt(np.mean(block ** 2)) >= SPEECH_RMS:
            quiet = 0
            yield block
        elif quiet < tail_blocks:
            quiet += 1
            yield block


def capture(devices, source, mute_echo, out):
    """Put 0.1 s mono float32 blocks in `out`, the devices summed. Without a headset the mic hears
    the speakers: with mute_echo, a mic block is silenced while the others speak."""
    global pc_speech_at
    with contextlib.ExitStack() as stack:
        recs = [stack.enter_context(d.recorder(samplerate=SR, channels=1)) for d in devices]
        while not stop.is_set():
            block = sum(r.record(numframes=BLOCK)[:, 0].astype(np.float32) for r in recs)
            if source == "Autres" and np.sqrt(np.mean(block ** 2)) >= SPEECH_RMS:
                pc_speech_at = time.time()
            elif source == "Moi" and mute_echo and pc_speech_at >= time.time() - BLOCK / SR - ECHO_MARGIN_S:
                block = np.zeros_like(block)
            out.put(block)


def to_pcm(block):
    return (np.clip(block, -1, 1) * 32767).astype("<i2").tobytes()


def stream(source, blocks, url, key, path, ready, alert):
    """Send the gated audio of one source, write what comes back; reconnect after a network drop."""
    def receive(ws):
        with contextlib.suppress(ConnectionClosed):  # the sending loop reports the drop
            for message in ws:
                handle(json.loads(message))

    def handle(m):
        if m["type"] == "ready":
            ready.set()
        elif m["type"] == "final":
            write_line(path, source, m["text"])
            said[source] += 1
            if alert and source == "Moi" and said["Moi"] == SILENT_PC_ALERT and not said["Autres"]:
                write_line(path, "### ALERTE", f"{SILENT_PC_ALERT} phrases au micro et rien du son du PC :"
                           " les autres sont peut-être notés « Moi » (sortie son de Teams ? appel sur le téléphone ?)")
        elif m["type"] == "error":
            write_line(path, "### ERREUR", f"{source} : {m.get('error')} {m.get('details', '')}".strip())

    def pull():
        while True:
            yield blocks.get()

    gated = gate(pull(), int(TAIL_S * SR / BLOCK))
    delay = 1
    while not stop.is_set():
        try:
            with connect(url, additional_headers={"X-API-Key": key}, open_timeout=15) as ws:
                delay = 1
                threading.Thread(target=receive, args=(ws,), daemon=True).start()
                for block in gated:
                    if stop.is_set():
                        ws.send("end")
                        time.sleep(3)  # last sentence
                        return
                    ws.send(to_pcm(block))
        except InvalidStatus as e:
            status = e.response.status_code
            if status in FATAL:
                write_line(path, "### ERREUR", f"{FATAL[status]} ({status}) : voir https://www.vocametrix.com/profile")
                stop.set()
                return
            write_line(path, "### ERREUR", f"{source} : serveur {status}, nouvel essai dans {delay} s")
        except ConnectionClosed as e:
            code = e.rcvd.code if e.rcvd else None
            if code in FATAL:
                write_line(path, "### ERREUR", f"{FATAL[code]} : voir https://www.vocametrix.com/profile")
                stop.set()
                return
            write_line(path, "### ERREUR", f"{source} : connexion coupée ({code}), reconnexion")
        except OSError as e:
            write_line(path, "### ERREUR", f"{source} : réseau ({e.__class__.__name__}), nouvel essai dans {delay} s")
        time.sleep(delay)
        delay = min(delay * 2, 30)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", required=True, help="transcript file (appended)")
    p.add_argument("--language", default="fr", help="fr, en, de, it, es or a locale such as fr-CH")
    p.add_argument("--casque", action="store_true", help="headset: keep the mic open while others speak")
    p.add_argument("--serveur", default=SERVER, help=argparse.SUPPRESS)
    p.add_argument("--verifier-cle", action="store_true", help="only check that a key is saved, then exit")
    p.add_argument("--solde", action="store_true", help="print the remaining credit in minutes of audio, then exit")
    p.add_argument("--micro", help="part of the name of the microphone for 'Moi' (default: Windows' default microphone)")
    p.add_argument("--lister-micros", action="store_true", help="print the microphone names, then exit")
    p.add_argument("--haut-parleur", help="part of the name of the output Teams/Zoom plays on, for 'Autres' "
                                          "(default: every output, summed)")
    p.add_argument("--lister-haut-parleurs", action="store_true", help="print the output names, then exit")
    args = p.parse_args()

    if args.lister_micros or args.lister_haut_parleurs:
        for d in sc.all_microphones() if args.lister_micros else sc.all_speakers():
            print(d.name, flush=True)
        return
    mic = sc.default_microphone()
    if args.micro:
        found = [m for m in sc.all_microphones() if args.micro.lower() in m.name.lower()]
        if not found:
            print(f"MICRO_INCONNU {args.micro} — micros : {' | '.join(m.name for m in sc.all_microphones())}", flush=True)
            sys.exit(2)
        mic = found[0]
    speakers = sc.all_speakers()
    if args.haut_parleur:
        speakers = [s for s in speakers if args.haut_parleur.lower() in s.name.lower()]
        if not speakers:
            print(f"HAUT_PARLEUR_INCONNU {args.haut_parleur} — sorties : "
                  f"{' | '.join(s.name for s in sc.all_speakers())}", flush=True)
            sys.exit(2)
        speakers = speakers[:1]

    key = read_key()
    if not key:
        print(f"CLE_ABSENTE {KEY_FILE}", flush=True)
        sys.exit(2)
    if args.verifier_cle:
        print(f"CLE_OK …{key[-4:]}", flush=True)
        return
    if args.solde:  # 1 credit = 60 s of audio
        with urllib.request.urlopen(urllib.request.Request(CREDITS_URL, headers={"X-API-Key": key}), timeout=10) as r:
            print(f"SOLDE {json.load(r)['voca_credits']}", flush=True)
        return

    locale = LOCALES.get(args.language, args.language)
    url = f"{args.serveur}?language={locale}"
    # Every output by default, not only Windows' default one: Teams can play on another device than the default.
    sources = [("Autres", [sc.get_microphone(s.name, include_loopback=True) for s in speakers]),
               ("Moi", [mic])]
    ready = {}
    for source, devices in sources:
        q = queue.Queue(maxsize=600)  # 60 s of audio at most if the network stalls
        ready[source] = threading.Event()
        threading.Thread(target=capture, args=(devices, source, not args.casque, q), daemon=True).start()
        threading.Thread(target=stream, args=(source, q, url, key, args.out, ready[source], True),
                         daemon=True).start()

    deadline = time.time() + 30
    while not all(r.is_set() for r in ready.values()) and not stop.is_set() and time.time() < deadline:
        time.sleep(0.2)
    if stop.is_set() or not all(r.is_set() for r in ready.values()):
        print("ECHEC — voir les lignes ### ERREUR de la transcription", flush=True)
        sys.exit(1)
    print(f"PRET — {', '.join(s + ' = ' + ' + '.join(d.name for d in ds) for s, ds in sources)} -> {args.out}",
          flush=True)
    try:
        while not stop.is_set():
            time.sleep(0.5)
    except KeyboardInterrupt:
        stop.set()
        time.sleep(4)


if __name__ == "__main__":
    main()
