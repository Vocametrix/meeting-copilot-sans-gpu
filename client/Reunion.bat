@echo off
rem Double-clic : installe ou met a jour l'outil reunion, demande la langue et le sujet,
rem puis lance Claude Code dans le dossier de ce fichier.
where claude >nul 2>nul || (echo Claude Code est introuvable : installez-le depuis https://claude.com/claude-code & pause & exit /b 1)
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
