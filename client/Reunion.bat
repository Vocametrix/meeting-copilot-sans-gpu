@echo off
rem Lance une reunion avec Claude dans ce dossier (fenetre : langue et sujet).
powershell -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\reunion\lancer-reunion.ps1" "%~dp0."
