# Réunion en direct avec Claude Code (pour PC sans GPU)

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
- [Git pour Windows](https://git-scm.com/download/win) et [Python](https://www.python.org/downloads/) 3.10 ou plus récent.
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
5. Copiez votre clé API Vocametrix : sur https://www.vocametrix.com/profile, bloc « Your API Key », cliquez « Copy ». Au premier `/reunion:meeting`, une fenêtre s'ouvre et reste devant le navigateur : collez la clé dans le champ, puis cliquez « Enregistrer ». Ne la collez pas dans Claude. Elle est chiffrée par Windows pour votre seul compte utilisateur. Pour changer de clé plus tard, tapez `/reunion:meeting cle`.

## À chaque réunion

1. Lancez Claude Code depuis le dossier de travail de la réunion, c'est-à-dire le dossier qui contient les documents utiles (ordre du jour, notes, chiffres, échanges). Claude ne cherche les réponses que dans ce dossier pendant l'appel, et c'est là qu'il écrit le compte rendu. Pour l'ouvrir, allez dans ce dossier avec l'Explorateur, faites un clic droit dans un espace vide, choisissez « Ouvrir dans le Terminal », puis tapez `claude`.
2. Au démarrage, Claude crée `INDEX.md` (où se trouve quoi dans le dossier) s'il n'existe pas, ou le refait s'il a plus de 24 h. Il s'en sert pour chercher vite pendant la réunion. Pour le refaire à la demande, tapez `/reunion:meeting index`.
3. Juste avant l'appel, tapez `/reunion:meeting`. Vous pouvez préciser le sujet à la fin : `/reunion:meeting sujet revue du budget`. Pour une réunion en anglais, tapez `/reunion:meeting en`. Si vous portez un casque, ajoutez `casque`. Le compte rendu est écrit en HTML, qui s'ouvre d'un double-clic dans le navigateur ; pour du Markdown, ajoutez `format md`, pour les deux `format md,html`. Si Teams ou Zoom utilise un autre micro que celui de Windows (par exemple une Meeting Owl), ajoutez `micro` suivi d'une partie de son nom : `/reunion:meeting micro owl`. De même, si Teams ou Zoom joue le son sur une sortie précise, ajoutez `hp` suivi d'une partie de son nom : `/reunion:meeting hp casque` (sans cela, toutes les sorties son sont écoutées).
4. Vérifiez les deux sources affichées (votre micro et la sortie son de Teams ou Zoom). Annoncez ensuite aux participants que la réunion est transcrite : leur accord est exigé par la loi dans de nombreux pays, en Suisse par l'art. 179bis du Code pénal.
5. Pendant l'appel, lisez les lignes courtes :
   - `❓` question qui vous est posée, avec la réponse ;
   - `🔮` question probable ;
   - `✅` décision ;
   - `📌` action ;
   - `⚠️` à ne pas dire.

   Si Claude propose `👉 A1 Je fais : … ? (o/n)`, répondez `1o` ou `1n`.
6. À la fin, tapez `/reunion:meeting fin`. Le compte rendu est écrit dans `meetings/`. Pour lire la version `.md` avec sa mise en forme, installez l'extension [Markdown Viewer](https://github.com/simov/markdown-viewer) dans votre navigateur.

## Lancer d'un double-clic

Téléchargez `Reunion.bat` : ouvrez [sa page](client/Reunion.bat), cliquez l'icône « Download raw file » (flèche vers le bas, en haut à droite du code), puis placez le fichier dans le dossier de la réunion. Si Claude Code est déjà installé, vous pouvez aussi taper `/reunion:meeting raccourci` dans Claude Code ouvert depuis ce dossier.

Double-cliquez sur `Reunion.bat`. Il vous guide pas à pas :

1. Il vérifie que Git, Python 3.10 ou plus récent et Claude Code sont installés. S'il en manque un, il ouvre sa page de téléchargement et explique quoi cliquer. Une fois tout installé, double-cliquez de nouveau sur `Reunion.bat`.
2. Il installe l'outil réunion, ou le met à jour.
3. Si aucune clé Vocametrix n'est enregistrée, il demande si vous avez déjà un compte. Sinon, il ouvre la page d'inscription et rappelle de cliquer le lien de l'email de confirmation. Il ouvre ensuite une fenêtre qui explique où copier la clé sur votre profil Vocametrix et où la coller.
4. Une fenêtre demande la langue, le micro, le haut-parleur où vous entendez Teams ou Zoom, le sujet (facultatif), le format du compte rendu (HTML coché par défaut, Markdown en option, ou les deux) et le dossier de la réunion (celui de `Reunion.bat` par défaut). Elle affiche aussi la qualité de la connexion à Vocametrix et l'état de l'index. Claude Code met ensuite l'outil à jour, démarre dans ce dossier, crée l'index s'il manque ou le refait s'il a plus de 24 h, et lance la transcription.

## Bon à savoir

- Le compteur ne tourne que lorsque quelqu'un parle, mais votre micro et le son du PC sont décomptés chacun. Votre solde est visible sur https://www.vocametrix.com/profile.
- Sans casque, votre micro est coupé quand les autres parlent, pour éviter l'écho. Vous n'êtes donc pas transcrit si vous coupez la parole.
- Le texte de la réunion passe par Vocametrix (Azure, Europe du Nord), puis par Claude.
- Pour mettre l'outil à jour, tapez `/plugin marketplace update meeting-copilot-sans-gpu`, puis `/plugin update reunion@meeting-copilot-sans-gpu`.
- En cas de problème, envoyez la ligne `### ERREUR` affichée par Claude à info@vocametrix.com, ou ouvrez une issue sur ce dépôt.
