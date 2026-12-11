# Réunion en direct avec Claude Code (PC sans carte graphique)

Pendant une réunion Teams ou Zoom, Claude lit la transcription toutes les minutes et t'affiche dans le terminal les questions qu'on te pose avec une réponse tirée de tes documents, les décisions et les actions. À la fin, il écrit le compte rendu dans le dossier `meetings/`.

La transcription est faite par l'API Vocametrix : ton micro est noté « Moi », le son du PC « Autres ». Aucun son n'est enregistré sur ton disque, et la transcription est effacée après le compte rendu.

## Installation (une fois)

1. Installe [Git pour Windows](https://git-scm.com/download/win) : lance l'installateur et clique « Next » à chaque écran, puis « Install » (les réglages par défaut conviennent, aucun compte n'est demandé). Claude Code en a besoin pour suivre la réunion en direct ; tu n'auras jamais à t'en servir.
2. Installe [Python](https://www.python.org/downloads/) (3.10 ou plus récent) en cochant « Add python.exe to PATH » au premier écran.
3. Installe [Claude Code](https://claude.com/claude-code) (s'il était déjà ouvert, ferme-le et rouvre-le après Git), puis lance-le depuis le dossier de travail de ta prochaine réunion (voir « À chaque réunion »).
4. Dans Claude Code, tape :
   ```
   /plugin marketplace add Vocametrix/meeting-copilot-sans-gpu
   /plugin install reunion@meeting-copilot-sans-gpu
   ```
5. Enregistre ta clé API Vocametrix, sans la coller dans Claude :
   1. Va sur https://www.vocametrix.com/profile, bloc « Your API Key », bouton « Copy ».
   2. Ouvre PowerShell et colle :
      ```powershell
      New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\reunion" | Out-Null; Read-Host "Clé API Vocametrix" -AsSecureString | ConvertFrom-SecureString | Set-Content "$env:LOCALAPPDATA\reunion\cle.txt"
      ```
   3. Colle ta clé quand elle est demandée. Elle est chiffrée par Windows pour ton seul compte.
6. Tape `/reunion:meeting index` : Claude parcourt le dossier une fois et écrit `INDEX.md` (où se trouve quoi). Il s'en sert pendant les réunions pour chercher vite.

## À chaque réunion

1. Lance Claude Code depuis le dossier de travail de la réunion, c'est-à-dire le dossier qui contient les documents utiles (ordre du jour, notes, chiffres, échanges). C'est la seule source où Claude cherche les réponses pendant l'appel, et c'est là qu'il écrit le compte rendu. Pour l'ouvrir : dans l'Explorateur, va dans ce dossier, clic droit dans un espace vide, « Ouvrir dans le Terminal », puis tape `claude`. La première fois dans un dossier, fais `/reunion:meeting index` (étape 6 de l'installation).
2. Juste avant l'appel, tape `/reunion:meeting` (ou `/reunion:meeting en` pour une réunion en anglais, `/reunion:meeting casque` si tu portes un casque).
3. Vérifie les deux sources affichées (ton micro et la sortie son de Teams), puis annonce aux participants que la réunion est transcrite.
4. Pendant l'appel, lis les lignes courtes :
   - `❓` question qu'on te pose, avec la réponse ;
   - `🔮` question probable ;
   - `✅` décision ;
   - `📌` action ;
   - `⚠️` à ne pas dire.

   Si Claude propose `👉 A1 Je fais : … ? (o/n)`, réponds `1o` ou `1n`.
5. À la fin : `/reunion:meeting fin`. Le compte rendu est écrit dans `meetings/`.

## Bon à savoir

- Le compteur tourne seulement quand quelqu'un parle, mais ton micro et le son du PC comptent chacun. Ton solde est visible sur https://www.vocametrix.com/profile.
- Sans casque, ton micro est coupé quand les autres parlent, pour éviter l'écho. Tu n'es donc pas transcrit si tu leur coupes la parole.
- Le texte de la réunion passe chez Vocametrix (Azure, Europe du Nord) puis chez Claude.
- Mise à jour de l'outil : `/plugin marketplace update meeting-copilot-sans-gpu`, puis `/plugin update reunion@meeting-copilot-sans-gpu`.
- Un problème : envoie à Patrick la ligne `### ERREUR` affichée par Claude.
