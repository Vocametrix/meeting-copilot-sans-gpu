# Double-click launcher: asks for the meeting language and an optional subject,
# then starts Claude Code in the folder given as argument with /reunion:meeting.
# Copied to %LOCALAPPDATA%\reunion by the skill; Reunion.bat calls it.
param([string]$Dossier = (Get-Location).Path)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = "Réunion avec Claude"
$form.Size = New-Object System.Drawing.Size(420, 220)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.TopMost = $true

$l1 = New-Object System.Windows.Forms.Label
$l1.Text = "Langue de la réunion"; $l1.Location = "15,18"; $l1.AutoSize = $true
$langue = New-Object System.Windows.Forms.ComboBox
$langue.DropDownStyle = "DropDownList"; $langue.Location = "160,15"; $langue.Width = 220
$codes = [ordered]@{ "Français" = "fr"; "English" = "en"; "Deutsch" = "de"; "Italiano" = "it"; "Español" = "es" }
$codes.Keys | ForEach-Object { [void]$langue.Items.Add($_) }
$langue.SelectedIndex = 0

$l2 = New-Object System.Windows.Forms.Label
$l2.Text = "Sujet (facultatif)"; $l2.Location = "15,58"; $l2.AutoSize = $true
$sujet = New-Object System.Windows.Forms.TextBox
$sujet.Location = "160,55"; $sujet.Width = 220

$l3 = New-Object System.Windows.Forms.Label
$l3.Text = "Dossier : $Dossier"; $l3.Location = "15,95"; $l3.Size = "380,30"

$ok = New-Object System.Windows.Forms.Button
$ok.Text = "Démarrer"; $ok.Location = "200,135"; $ok.DialogResult = "OK"
$annuler = New-Object System.Windows.Forms.Button
$annuler.Text = "Annuler"; $annuler.Location = "290,135"; $annuler.DialogResult = "Cancel"
$form.AcceptButton = $ok; $form.CancelButton = $annuler
$form.Controls.AddRange(@($l1, $langue, $l2, $sujet, $l3, $ok, $annuler))

if ($form.ShowDialog() -ne "OK") { exit 1 }

$commande = "/reunion:meeting " + $codes[$langue.SelectedItem]
$texte = ($sujet.Text -replace '"', "'").Trim()
if ($texte) { $commande += " sujet $texte" }

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    [System.Windows.Forms.MessageBox]::Show("Claude Code est introuvable. Installez-le, puis réessayez.", "Réunion avec Claude") | Out-Null
    exit 1
}
# Latest plugin before every meeting; offline or on failure, the installed version is used.
Write-Host "Mise à jour du plugin réunion..."
claude plugin marketplace update meeting-copilot-sans-gpu
claude plugin update reunion@meeting-copilot-sans-gpu
Set-Location -LiteralPath $Dossier
claude "$commande"
