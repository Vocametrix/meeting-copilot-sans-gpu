# Asks for the Vocametrix API key in a window that stays in front of the browser (the user copies
# the key there), and stores it encrypted with DPAPI (current Windows user only) in
# %LOCALAPPDATA%\reunion\cle.txt, the file client.py reads. The key never goes through Claude's conversation.
# Prints CLE_ENREGISTREE or CLE_ANNULEE.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = "Clé API Vocametrix"
$form.Size = New-Object System.Drawing.Size(500, 300)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.TopMost = $true

$aide = New-Object System.Windows.Forms.Label
$aide.Location = "15,15"; $aide.Size = "455,110"
$aide.Text = "1. Cliquez le lien ci-dessous : votre page de profil Vocametrix s'ouvre (connectez-vous si elle le demande).`n" +
    "2. Dans le bloc « Your API Key », cliquez le bouton « Copy ».`n" +
    "3. Revenez ici : cette fenêtre reste devant. Collez la clé dans le champ (Ctrl+V), puis cliquez Enregistrer.`n`n" +
    "La clé est chiffrée par Windows pour votre seul compte utilisateur. Ne la collez jamais dans Claude."

$lien = New-Object System.Windows.Forms.LinkLabel
$lien.Text = "Ouvrir ma page de profil Vocametrix"; $lien.Location = "15,130"; $lien.AutoSize = $true
$lien.Add_LinkClicked({ Start-Process "https://www.vocametrix.com/profile" })

$champ = New-Object System.Windows.Forms.TextBox
$champ.Location = "15,165"; $champ.Width = 455; $champ.UseSystemPasswordChar = $true

$ok = New-Object System.Windows.Forms.Button
$ok.Text = "Enregistrer"; $ok.Location = "300,215"; $ok.DialogResult = "OK"
$annuler = New-Object System.Windows.Forms.Button
$annuler.Text = "Annuler"; $annuler.Location = "390,215"; $annuler.DialogResult = "Cancel"
$form.AcceptButton = $ok; $form.CancelButton = $annuler
$form.Controls.AddRange(@($aide, $lien, $champ, $ok, $annuler))
$form.Add_Shown({ $champ.Focus() })

if ($form.ShowDialog() -ne "OK" -or -not ($cle = $champ.Text.Trim())) {
    "CLE_ANNULEE"
    exit 1
}
$dir = Join-Path $env:LOCALAPPDATA "reunion"
New-Item -ItemType Directory -Force $dir | Out-Null
ConvertTo-SecureString $cle -AsPlainText -Force | ConvertFrom-SecureString | Set-Content (Join-Path $dir "cle.txt")
"CLE_ENREGISTREE"
