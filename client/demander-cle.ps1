# Asks for the Vocametrix API key in a Windows dialog and stores it encrypted
# with DPAPI (current Windows user only) in %LOCALAPPDATA%\reunion\cle.txt,
# the file client.py reads. The key never goes through Claude's conversation.
# Prints CLE_ENREGISTREE or CLE_ANNULEE.
$dir = Join-Path $env:LOCALAPPDATA "reunion"
New-Item -ItemType Directory -Force $dir | Out-Null
$cred = Get-Credential -UserName "Vocametrix" -Message "Collez votre clé API Vocametrix (www.vocametrix.com/profile, bloc « Your API Key », bouton « Copy ») dans le champ Mot de passe."
if (-not $cred -or $cred.Password.Length -eq 0) {
    "CLE_ANNULEE"
    exit 1
}
$cred.Password | ConvertFrom-SecureString | Set-Content (Join-Path $dir "cle.txt")
"CLE_ENREGISTREE"
