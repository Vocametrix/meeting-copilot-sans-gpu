"""Print the new transcript lines in batches (Monitor event stream).

A batch goes out as soon as one of the other participants finishes an
utterance (they may have just asked something), at most every --min-gap
seconds; lines that are only "Moi" wait at most --every seconds.
Exception: when the last line of the others holds a "?" or a keyword (the user's
first name), the batch goes out after 2 seconds whatever --min-gap says.
A batch with nothing to say (only filler words such as "Merci.", "C'est bon.")
is held back, not dropped: its lines go out with the next batch that has content.
The read position is kept in `<transcript>.offset`, so a re-armed watcher
continues where the previous one stopped, without loss or repeat.
"""
import argparse
import re
import sys
import time
from datetime import datetime
from pathlib import Path


# Words and phrases that carry nothing (Whisper also invents "Merci." and subtitle credits on silence).
FILLER = {
    "merci", "oui", "non", "ok", "okay", "d'accord", "voilà", "ouais", "euh", "hum", "mmh", "bon", "ben", "bah",
    "alors", "très", "bien", "c'est", "est", "ça", "marche", "salut", "bonjour", "au", "revoir", "à", "tout",
    "l'heure", "super", "parfait", "exactement", "donc", "et", "le", "la", "les", "de", "je", "tu", "on", "a",
}
CREDITS = re.compile(r"sous-?titr|amara\.org|abonne", re.I)
LINE = re.compile(r"^\[[\d:]+\] [^:]+: ?(.*)$")


def has_content(batch: str, min_words=6, keywords=("patrick",)) -> bool:
    """True when the lines hold a question, an error, a keyword or at least `min_words` words that are not filler."""
    if "### ERREUR" in batch:
        return True
    words = 0
    for line in batch.splitlines():
        m = LINE.match(line)
        text = m.group(1) if m else line
        if CREDITS.search(text):
            continue
        if "?" in text or any(k in text.lower() for k in keywords):
            return True
        words += sum(1 for w in re.findall(r"[\w']+", text.lower()) if w not in FILLER)
    return words >= min_words


def urgent(batch: str, keywords=("patrick",)) -> bool:
    """True when the last line of the others holds a question or a keyword: the answer is wanted now."""
    others = [l for l in batch.splitlines() if "] Autres: " in l]
    return bool(others) and ("?" in others[-1] or any(k in others[-1].lower() for k in keywords))


def batches(transcript: Path, every=30.0, min_gap=2.0, min_words=6, keywords=("patrick",), urgent_gap=2.0):
    """Yield the new complete lines of the transcript, one batch at a time."""
    offset_file = transcript.with_name(transcript.name + ".offset")
    offset = int(offset_file.read_text()) if offset_file.exists() else 0
    last_emit = time.time()
    while True:
        time.sleep(0.25)
        if not transcript.exists():
            continue
        with open(transcript, "rb") as f:
            f.seek(offset)
            new = f.read()
        # Only hand over complete lines; a partial last line waits for the next batch.
        new = new[: new.rfind(b"\n") + 1]
        if not new:
            continue
        waited = time.time() - last_emit
        others_spoke = b"] Autres: " in new or b"### ERREUR" in new
        text = new.decode("utf-8")
        due = waited >= every or (others_spoke and waited >= min_gap) or (waited >= urgent_gap and urgent(text, keywords))
        if due and has_content(text, min_words, keywords):
            offset += len(new)
            offset_file.write_text(str(offset))
            last_emit = time.time()
            yield new.decode("utf-8").rstrip()


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("transcript", type=Path)
    p.add_argument("--every", type=float, default=30, help="max wait for lines that are only 'Moi'")
    p.add_argument("--min-gap", type=float, default=30, help="min seconds between two batches (a question or a keyword goes out after 2 s)")
    p.add_argument("--min-words", type=int, default=6, help="words that are not filler needed to send a batch (a '?' or a keyword always sends)")
    p.add_argument("--keywords", default="patrick", help="comma-separated words that always send the batch")
    args = p.parse_args()
    for batch in batches(args.transcript, args.every, args.min_gap, args.min_words, tuple(k.strip().lower() for k in args.keywords.split(",") if k.strip())):
        print(f"=== Réunion, nouvelles lignes à {datetime.now():%H:%M:%S} ===\n{batch}", flush=True)
