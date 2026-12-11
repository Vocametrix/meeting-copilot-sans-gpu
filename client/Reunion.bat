@echo off
rem Double-clic : verifie Git, Python et Claude Code, installe ou met a jour l'outil reunion,
rem puis ouvre la fenetre de depart et lance Claude Code dans le dossier choisi.
set "MANQUE="
where git >nul 2>nul || (
  set "MANQUE=1"
  echo.
  echo [Manque] Git pour Windows : Claude Code s'en sert pour installer l'outil et suivre la reunion.
  echo   1. Sur la page qui s'ouvre, cliquez "Click here to download".
  echo   2. Lancez l'installateur, cliquez "Next" a chaque ecran, puis "Install". Aucun compte n'est demande.
  start "" https://git-scm.com/download/win
)
python -c "import sys; sys.exit(sys.version_info < (3, 10))" >nul 2>nul || (
  set "MANQUE=1"
  echo.
  echo [Manque] Python 3.10 ou plus recent : il capte le son de la reunion.
  echo   1. Sur la page qui s'ouvre, cliquez le bouton jaune "Download Python".
  echo   2. Lancez l'installateur. Au premier ecran, COCHEZ "Add python.exe to PATH", puis "Install Now".
  start "" https://www.python.org/downloads/
)
where claude >nul 2>nul || (
  set "MANQUE=1"
  echo.
  echo [Manque] Claude Code : c'est lui qui suit la reunion et ecrit le compte rendu.
  echo   Sur la page qui s'ouvre, suivez les instructions pour Windows, puis connectez-vous une fois en tapant claude dans un terminal.
  start "" https://claude.com/claude-code
)
if defined MANQUE (
  echo.
  echo Une fois tout installe, double-cliquez de nouveau sur Reunion.bat.
  pause
  exit /b 1
)
set "CFG=%USERPROFILE%\.claude"
if defined CLAUDE_CONFIG_DIR set "CFG=%CLAUDE_CONFIG_DIR%"
echo Mise a jour de l'outil reunion...
call claude plugin marketplace add Vocametrix/meeting-copilot-sans-gpu >nul 2>&1
call claude plugin marketplace update meeting-copilot-sans-gpu
call claude plugin install reunion@meeting-copilot-sans-gpu >nul 2>&1
call claude plugin update reunion@meeting-copilot-sans-gpu
set "PS1=%CFG%\plugins\marketplaces\meeting-copilot-sans-gpu\client\lancer-reunion.ps1"
if not exist "%PS1%" (echo Installation impossible : verifiez la connexion Internet, puis reessayez. & pause & exit /b 1)
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" "%~dp0."
