# Réunion en direct avec Claude Code (PC sans carte graphique)

Pendant une réunion Teams ou Zoom, Claude lit la transcription toutes les minutes. Il affiche dans le terminal les questions qui vous sont posées, avec une réponse tirée de vos documents, ainsi que les décisions et les actions. À la fin, il écrit le compte rendu dans le dossier `meetings/`.

La transcription est faite en direct par l'API [Vocametrix](https://www.vocametrix.com) : votre micro est noté « Moi » et le son du PC « Autres ». Aucun son n'est enregistré sur le disque, et la transcription est effacée après le compte rendu. Votre PC n'a donc besoin d'aucune carte graphique.

## Ce que l'outil fait pendant l'appel

Claude travaille sur le dossier de votre ordinateur depuis lequel vous l'avez lancé, pendant que la réunion a lieu :
- quand on vous pose une question, il cherche la réponse dans vos documents (un chiffre, une date, une décision passée) et vous l'affiche avec le nom du fichier ;
- il prépare la réponse à la question qu'on risque de vous poser ensuite ;
- quand la discussion fait ressortir une tâche, comme mettre un document à jour ou préparer un brouillon, il propose de la faire, puis la fait dans le dossier dès que vous répondez oui ;
- il signale ce qu'il vaut mieux ne pas dire, par exemple un chiffre confidentiel ou une promesse difficile à tenir.

En fin de réunion, le compte rendu liste aussi les écarts entre ce qui a été dit et ce que contiennent vos documents.

## Prérequis

- Windows 10 ou 11.
- [Claude Code](https://claude.com/claude-code), avec un abonnement Claude ou un compte API.
- Un compte [Vocametrix](https://www.vocametrix.com/registration) avec des minutes d'audio (packs API sur https://www.vocametrix.com/pricing).

## Installation (une fois)

1. Installez [Git pour Windows](https://git-scm.com/download/win) : lancez l'installateur, cliquez « Next » à chaque écran, puis « Install ». Les réglages par défaut conviennent, et aucun compte n'est demandé. Claude Code en a besoin pour suivre la réunion en direct ; vous n'aurez jamais à vous en servir.
2. Installez [Python](https://www.python.org/downloads/) (3.10 ou plus récent) en cochant « Add python.exe to PATH » au premier écran.
3. Installez Claude Code. S'il était déjà ouvert, fermez-le et rouvrez-le après avoir installé Git.
4. Dans Claude Code, tapez :
   ```
   /plugin marketplace add Vocametrix/meeting-copilot-sans-gpu
   /plugin install reunion@meeting-copilot-sans-gpu
   ```
5. Enregistrez votre clé API Vocametrix, sans la coller dans Claude :
   1. Ouvrez PowerShell, copiez cette commande, collez-la et appuyez sur Entrée :
      ```powershell
      New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\reunion" | Out-Null; Read-Host "Clé API Vocametrix" -AsSecureString | ConvertFrom-SecureString | Set-Content "$env:LOCALAPPDATA\reunion\cle.txt"
      ```
      PowerShell affiche « Clé API Vocametrix: » et attend.
   2. Sur https://www.vocametrix.com/profile, bloc « Your API Key », cliquez « Copy ».
   3. Revenez dans PowerShell, collez la clé (clic droit ou Ctrl+V ; rien ne s'affiche, c'est normal) et appuyez sur Entrée. Elle est chiffrée par Windows pour votre seul compte utilisateur.

## À chaque réunion

1. Lancez Claude Code depuis le dossier de travail de la réunion, c'est-à-dire le dossier qui contient les documents utiles (ordre du jour, notes, chiffres, échanges). Claude ne cherche les réponses que dans ce dossier pendant l'appel, et c'est là qu'il écrit le compte rendu. Pour l'ouvrir, allez dans ce dossier avec l'Explorateur, faites un clic droit dans un espace vide, choisissez « Ouvrir dans le Terminal », puis tapez `claude`.
2. La première fois dans un dossier, tapez `/reunion:meeting index`. Claude parcourt le dossier une fois et écrit `INDEX.md` (où se trouve quoi). Il s'en sert ensuite pour chercher vite pendant les réunions.
3. Juste avant l'appel, tapez `/reunion:meeting`. Pour une réunion en anglais, tapez `/reunion:meeting en`. Si vous portez un casque, ajoutez `casque`.
4. Vérifiez les deux sources affichées (votre micro et la sortie son de Teams ou Zoom). Annoncez ensuite aux participants que la réunion est transcrite : leur accord est exigé par la loi dans de nombreux pays, en Suisse par l'art. 179bis du Code pénal.
5. Pendant l'appel, lisez les lignes courtes :
   - `❓` question qui vous est posée, avec la réponse ;
   - `🔮` question probable ;
   - `✅` décision ;
   - `📌` action ;
   - `⚠️` à ne pas dire.

   Si Claude propose `👉 A1 Je fais : … ? (o/n)`, répondez `1o` ou `1n`.
6. À la fin, tapez `/reunion:meeting fin`. Le compte rendu est écrit dans `meetings/`.

## Bon à savoir

- Le compteur ne tourne que lorsque quelqu'un parle, mais votre micro et le son du PC sont décomptés chacun. Votre solde est visible sur https://www.vocametrix.com/profile.
- Sans casque, votre micro est coupé quand les autres parlent, pour éviter l'écho. Vous n'êtes donc pas transcrit si vous coupez la parole.
- Le texte de la réunion passe par Vocametrix (Azure, Europe du Nord), puis par Claude.
- Pour mettre l'outil à jour, tapez `/plugin marketplace update meeting-copilot-sans-gpu`, puis `/plugin update reunion@meeting-copilot-sans-gpu`.
- En cas de problème, envoyez la ligne `### ERREUR` affichée par Claude à info@vocametrix.com, ou ouvrez une issue sur ce dépôt.
