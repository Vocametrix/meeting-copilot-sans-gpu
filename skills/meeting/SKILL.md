---
name: meeting
description: Mode réunion pour un PC sans carte graphique. Transcrit la réunion en direct par l'API Vocametrix (micro = « Moi », son du PC = « Autres »), lit la transcription toutes les minutes et commente dans le terminal (questions posées, décisions, actions, réponses tirées du dossier de travail). À la fin, écrit le compte rendu dans meetings/ et efface la transcription. Arguments : langue (fr par défaut, en, de…), « casque », « format md|html|md,html » (html par défaut), « sujet <texte> » (en dernier), « fin » pour terminer, « index » pour refaire l'index du dossier, « raccourci » pour déposer Reunion.bat dans le dossier.
argument-hint: "[langue] [casque] [micro <nom>] [hp <nom>] [format <md|html|md,html>] [sujet <texte>] | fin | index | cle | raccourci"
---

# Mode réunion (sans carte graphique)

Arguments reçus : `$ARGUMENTS`

Le dossier courant est le dossier de travail de l'utilisateur : c'est la seule source de contexte pour répondre pendant la réunion, et le compte rendu y est écrit. Le son est transcrit par l'API Vocametrix (Azure Speech, Europe du Nord) : le texte de la réunion passe chez Vocametrix puis chez Claude. Aucun son n'est enregistré sur le disque.

Chemins (les variables shell ne survivent pas d'un appel à l'autre : les réécrire en clair à chaque appel) :
- client : `${CLAUDE_PLUGIN_ROOT}/client`
- état local (environnement Python, clé, transcriptions) : `$LOCALAPPDATA/reunion`
- Python : `$LOCALAPPDATA/reunion/.venv/Scripts/python.exe`

## 0. Première fois (ou si quelque chose manque)

1. **Environnement Python.** S'il n'existe pas `$LOCALAPPDATA/reunion/.venv/Scripts/python.exe` : vérifier `python --version` (3.10 ou plus ; sinon dire d'installer Python 3.11 depuis python.org en cochant « Add to PATH », puis s'arrêter). Annoncer en une ligne ce qui est installé (soundcard, numpy, websockets : quelques dizaines de Mo, aucun modèle), puis :
   `python -m venv "$LOCALAPPDATA/reunion/.venv"` et `"$LOCALAPPDATA/reunion/.venv/Scripts/python.exe" -m pip install -q -r "${CLAUDE_PLUGIN_ROOT}/client/requirements.txt"`.
2. **Clé API Vocametrix.** Lancer `"$LOCALAPPDATA/reunion/.venv/Scripts/python.exe" "${CLAUDE_PLUGIN_ROOT}/client/client.py" --out x --verifier-cle`. Si la sortie est `CLE_ABSENTE` (ou si l'argument est `cle`, pour changer de clé) :
   1. Dire en trois lignes : « Il faut un compte Vocametrix avec des minutes d'audio. Pas encore de compte : crée-le sur https://www.vocametrix.com/registration, puis clique le lien de l'email de confirmation. Une fenêtre va s'ouvrir : elle explique où copier ta clé ; colle-la dans le champ, puis Enregistrer. Ne la colle pas ici. »
   2. Lancer (timeout 600000) `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/client/demander-cle.ps1"`. `CLE_ENREGISTREE` → relancer la vérification et continuer. `CLE_ANNULEE` → s'arrêter.
   Si l'utilisateur colle quand même sa clé dans la conversation : ne pas la réutiliser, lui dire de passer par la fenêtre. Ne jamais demander, afficher ni lire la clé autrement que par ces scripts.
3. **Index du dossier.** Indexer = agent `Explore` (modèle sonnet) qui parcourt le dossier, puis écrire `INDEX.md` avec son résultat : un paragraphe par sous-dossier (sujet, clients ou projets, types de documents, où sont les chiffres clés), les fichiers les plus utiles avec leur chemin, la date et l'heure de l'index. Pas de contenu confidentiel recopié, seulement où le trouver. Au démarrage, c'est automatique (étape 1.2).
   `/reunion:meeting index` refait l'index.
4. **Lanceur.** Avec l'argument `raccourci` : copier `${CLAUDE_PLUGIN_ROOT}/client/Reunion.bat` dans le dossier courant, dire « Double-cliquez sur Reunion.bat pour lancer une réunion depuis ce dossier : une fenêtre demande la langue, le micro, le haut-parleur, le sujet, le format du compte rendu et le dossier, et teste la connexion. », puis s'arrêter.

## 1. Démarrer (`/reunion:meeting [langue] [casque] [micro <nom>] [hp <nom>] [format <md|html|md,html>] [sujet <texte>]`)

1. Arguments : langue `fr` par défaut (`en`, `de`, `fr-CH`…) ; `casque` → `--casque` (sans casque, le micro est coupé quand les autres parlent, contre l'écho) ; `micro <nom>` → `--micro "<nom>"` (une partie du nom suffit, majuscules indifférentes ; sans cet argument, micro par défaut de Windows ; le nom peut être entre guillemets, comme l'écrit Reunion.bat) ; `hp <nom>` → `--haut-parleur "<nom>"` (sortie son où joue Teams/Zoom, même règle ; sans cet argument, toutes les sorties) ; `format <md|html|md,html>` : format(s) du compte rendu, `html` par défaut (il s'ouvre d'un double-clic dans le navigateur) ; `sujet <texte>` : tout ce qui suit le mot `sujet`, facultatif. Le sujet oriente les recherches dans le dossier dès le démarrage et donne le titre et le nom du compte rendu.
2. `INDEX.md` absent, ou modifié il y a plus de 24 h (date du fichier) : le dire en une ligne (« index absent, je le crée » ou « index du JJ.MM, je le refais »), lancer l'indexation (étape 0.3) en arrière-plan et continuer le démarrage sans l'attendre ; lire `INDEX.md` dès qu'il est écrit. Sinon, le lire tout de suite.
3. Transcription : `T="$LOCALAPPDATA/reunion/live/$(date +%Y%m%d-%H%M).txt"`, `mkdir -p` du dossier, afficher le chemin développé. Lancer avec Bash `run_in_background: true` :
   `"$LOCALAPPDATA/reunion/.venv/Scripts/python.exe" -u "${CLAUDE_PLUGIN_ROOT}/client/client.py" --out "$T" --language <langue> [--casque] [--micro "<nom>"] [--haut-parleur "<nom>"] > "$T.log" 2>&1`
   puis attendre (au plus 40 s) `PRET`, `ECHEC`, `MICRO_INCONNU`, `HAUT_PARLEUR_INCONNU` ou `Traceback` dans `$T.log`. `MICRO_INCONNU` ou `HAUT_PARLEUR_INCONNU` : montrer la liste de la ligne et demander lequel prendre. `ECHEC` : montrer les lignes `### ERREUR` de `$T` et s'arrêter (clé refusée ou crédits épuisés → lien https://www.vocametrix.com/profile). `Traceback` : montrer l'erreur et s'arrêter.
4. Lancer le suivi avec Monitor : `"$LOCALAPPDATA/reunion/.venv/Scripts/python.exe" -u "${CLAUDE_PLUGIN_ROOT}/client/watch.py" "$T" --every 60 --min-gap 30 --keywords <prénom>`, où `<prénom>` est le prénom de l'utilisateur en minuscules, avec et sans accent, séparés par une virgule sans espace (ex. `--keywords cedric,cédric`), `timeout_ms: 1800000`, description « transcription de la réunion, par minute ». À chaque expiration, le réarmer (même commande : `$T.offset` garde la position, rien n'est perdu ni répété). Le prénom vient de `git config user.name` ou, à défaut, est demandé une fois.
5. Dire en quatre lignes : les deux sources de la ligne `PRET` (vérifier que ce sont celles de Teams/Zoom ; si « Moi » n'est pas le micro choisi dans Teams/Zoom, proposer de relancer avec `micro <nom>` en citant les noms donnés par `"$LOCALAPPDATA/reunion/.venv/Scripts/python.exe" "${CLAUDE_PLUGIN_ROOT}/client/client.py" --out x --lister-micros`), « Annonce aux participants que la réunion est transcrite (obligatoire en Suisse, art. 179bis CP). », « Tape `/fast` pour des réponses plus rapides pendant l'appel. » et, en gras, « **Pour finir : `/reunion:meeting fin`** ».

## 2. Pendant la réunion

**Très court** : l'utilisateur lit pendant qu'il parle. Au plus 3 lignes par lot, 12 mots par ligne, aucune phrase d'introduction, aucun tableau. Une ligne = un symbole, puis le contenu :
- `❓` question posée à l'utilisateur → la réponse à dire, dans la langue de la réunion, chiffre + source courte (`marge 2025 : 18 % (budget.xlsx)`) ;
- `🔮` question probable dans la minute → réponse prête ;
- `✅` décidé ou demandé (qui) ; `📌` action (qui fait quoi) ;
- `⚠️` à ne pas dire (chiffre confidentiel, promesse intenable, nom mal transcrit corrigé).
Rien de nouveau → écrire seulement `·`. Une ligne `### ERREUR` ou `### ALERTE` dans un lot : la répéter telle quelle en une ligne.

**Chercher dans le dossier dès qu'un sujet est évoqué** (client, projet, chiffre, document) : d'abord `INDEX.md` pour savoir où chercher, puis Grep/Read ciblés. Recherche large (plus de 3 fichiers) → agent `Explore` (sonnet) en arrière-plan, réponse au lot suivant. Ne jamais citer un chiffre qui n'a pas été lu dans un fichier.

**Questions à poser.** Si la conversation contient des questions préparées, les numéroter Q1…Qn et les afficher une fois, un mot-clé chacune. Une question est réglée dès que le sujet est traité (`☑ Q3`). L'utilisateur tape `s3` pour en abandonner une. Rappeler les restantes sur une ligne `❔ Q2 · Q5` seulement à un temps mort ou à un signal de fin (« autre chose ? », « pour conclure »), au plus deux fois par question.

**Actions.** Si une action à faire ressort de la discussion et qu'elle se fait dans le dossier (mettre à jour un document, préparer un brouillon) : `👉 A1 Je fais : <action> ? (o/n)`, numérotée A1, A2… L'utilisateur répond `1o` ou `1n`. Ne rien faire avant ce oui. Ne rien envoyer à personne.

**Compactage.** Environ 30 min après le démarrage, sur un lot `·`, écrire une fois `💡 /compact conseillé (30 min)`. Le résumé doit garder les Q restantes, les A et leur état, les noms corrigés, les chiffres cités et leur source.

## 3. Terminer (`/reunion:meeting fin`, « fin de réunion », « stop »)

1. TaskStop du Monitor, puis arrêter le client :
   `powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" | ? { $_.CommandLine -like '*reunion*client.py*' -or $_.CommandLine -like '*reunion*watch.py*' } | % { Stop-Process -Id $_.ProcessId -Force }"`, TaskStop de la tâche du client. Vérifier qu'aucun de ces processus ne reste. Ne jamais tuer les `python.exe` par leur seul nom.
2. Lire la transcription complète `$T`.
3. Écrire le compte rendu dans `meetings/AAAA-MM-JJ-HHMM-<sujet-court>` (sujet donné au démarrage, sinon tiré de la discussion), dans le dossier courant, en français, dans chaque format demandé au démarrage (`html` par défaut) : `.md` en Markdown ; `.html` en page autonome (`<meta charset="utf-8">`, styles dans une balise `<style>`, aucune ressource externe : police système, largeur de lecture d'environ 800 px centrée, tableaux à bordures fines, titres de section distincts). Même contenu dans les deux :
   `# Réunion du JJ.MM.AAAA — <sujet>` puis **Résumé** (3–5 lignes), **Décisions**, **Actions** (tableau Qui | Quoi | Échéance), **Questions ouvertes**, **À vérifier** (écarts entre la discussion et les documents du dossier), **Questions non posées**. Aucune longue citation, rien d'inventé : un point incertain porte « (à confirmer) ». Reprendre les corrections de noms faites pendant la réunion.
4. Supprimer `$T`, `$T.offset`, `$T.log` et vérifier qu'ils n'existent plus. La transcription n'est jamais conservée.
5. Afficher le ou les chemins du compte rendu et son contenu. Ne rien envoyer ni commiter sans demande.
