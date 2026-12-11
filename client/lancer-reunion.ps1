# Double-click launcher: walks the user through the Vocametrix key if none is saved, asks for the
# meeting language, the microphone, the output Teams/Zoom plays on, an optional subject and the minutes format,
# shows the connection to Vocametrix, then starts Claude Code in the folder given as argument with /reunion:meeting.
# Reunion.bat updates the plugin, then calls this file from the marketplace clone.
param([string]$Dossier = (Get-Location).Path)
$Dossier = (Resolve-Path -LiteralPath $Dossier).Path  # Reunion.bat passes "<folder>\."
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# No Vocametrix key saved yet: walk the user through the account, then the key dialog.
if (-not (Test-Path (Join-Path $env:LOCALAPPDATA "reunion\cle.txt"))) {
    $devant = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }  # keeps the boxes in front
    function Show-Etape([string]$texte, [string]$boutons = "OKCancel") {
        [System.Windows.Forms.MessageBox]::Show($devant, $texte, "Réunion avec Claude : compte Vocametrix", $boutons)
    }
    $compte = Show-Etape ("La réunion est transcrite par Vocametrix. Il vous faut un compte Vocametrix avec des minutes d'audio.`n`n" +
        "Avez-vous déjà un compte Vocametrix ?`n`nOui : j'ai un compte.`nNon : je le crée maintenant.") "YesNoCancel"
    if ($compte -eq "Cancel") { exit 1 }
    if ($compte -eq "No") {
        Start-Process "https://www.vocametrix.com/registration"
        if ((Show-Etape ("La page d'inscription de Vocametrix vient de s'ouvrir dans votre navigateur.`n`n" +
            "1. Remplissez le formulaire et validez.`n" +
            "2. Ouvrez l'email envoyé par Vocametrix et cliquez le lien de confirmation (regardez dans les spams s'il n'arrive pas).`n" +
            "3. Connectez-vous sur vocametrix.com.`n" +
            "4. Si votre compte n'a pas de minutes, achetez un pack : https://www.vocametrix.com/pricing`n`n" +
            "Cliquez OK quand c'est fait.")) -ne "OK") { exit 1 }
    }
    if ((& (Join-Path $PSScriptRoot "demander-cle.ps1")) -notcontains "CLE_ENREGISTREE") {
        Show-Etape "Aucune clé enregistrée : la réunion ne peut pas être transcrite. Double-cliquez de nouveau sur Reunion.bat pour reprendre." "OK" | Out-Null
        exit 1
    }
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "Réunion avec Claude"
$form.Size = New-Object System.Drawing.Size(520, 510)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.TopMost = $true

$logo = New-Object System.Windows.Forms.PictureBox
$logo.Image = [System.Drawing.Image]::FromFile((Join-Path $PSScriptRoot "logo-vocametrix.png"))
$logo.SizeMode = "Zoom"; $logo.Location = "15,10"; $logo.Size = "198,40"

$avec = New-Object System.Windows.Forms.Label
$avec.Text = "Fonctionne avec Claude Code"; $avec.Location = "230,25"; $avec.AutoSize = $true
$avec.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$avec.ForeColor = [System.Drawing.Color]::DimGray

$l1 = New-Object System.Windows.Forms.Label
$l1.Text = "Langue de la réunion"; $l1.Location = "15,73"; $l1.AutoSize = $true
$langue = New-Object System.Windows.Forms.ComboBox
$langue.DropDownStyle = "DropDownList"; $langue.Location = "160,70"; $langue.Width = 320
$codes = [ordered]@{ "Français" = "fr"; "English" = "en"; "Deutsch" = "de"; "Italiano" = "it"; "Español" = "es" }
$codes.Keys | ForEach-Object { [void]$langue.Items.Add($_) }
$langue.SelectedIndex = 0

# Device names come from the tool's Python (missing before the first meeting: Windows' defaults then).
$python = Join-Path $env:LOCALAPPDATA "reunion\.venv\Scripts\python.exe"
$client = Join-Path $PSScriptRoot "client.py"
function Get-Devices([string]$option) {
    if (-not (Test-Path $python)) { return @() }
    @(& $python $client --out x $option 2>$null | Where-Object { $_ })
}

$l4 = New-Object System.Windows.Forms.Label
$l4.Text = "Micro"; $l4.Location = "15,113"; $l4.AutoSize = $true
$micro = New-Object System.Windows.Forms.ComboBox
$micro.DropDownStyle = "DropDownList"; $micro.Location = "160,110"; $micro.Width = 320
[void]$micro.Items.Add("Micro par défaut de Windows")
Get-Devices "--lister-micros" | ForEach-Object { [void]$micro.Items.Add($_) }
$micro.SelectedIndex = 0

$l5 = New-Object System.Windows.Forms.Label
$l5.Text = "Haut-parleur"; $l5.Location = "15,153"; $l5.AutoSize = $true
$hp = New-Object System.Windows.Forms.ComboBox
$hp.DropDownStyle = "DropDownList"; $hp.Location = "160,150"; $hp.Width = 320
[void]$hp.Items.Add("Toutes les sorties son")
Get-Devices "--lister-haut-parleurs" | ForEach-Object { [void]$hp.Items.Add($_) }
$hp.SelectedIndex = 0
$l6 = New-Object System.Windows.Forms.Label
$l6.Text = "La voix des autres participants est prise ici : choisissez la sortie où vous entendez Teams ou Zoom (Teams : Paramètres > Périphériques). Micro : le même que dans Teams."
$l6.Location = "160,177"; $l6.Size = "320,45"; $l6.ForeColor = [System.Drawing.Color]::DimGray

$l2 = New-Object System.Windows.Forms.Label
$l2.Text = "Sujet (facultatif)"; $l2.Location = "15,233"; $l2.AutoSize = $true
$sujet = New-Object System.Windows.Forms.TextBox
$sujet.Location = "160,230"; $sujet.Width = 320

# Minutes format: HTML opens with a double-click in any browser; .md needs a Markdown viewer.
$l10 = New-Object System.Windows.Forms.Label
$l10.Text = "Compte rendu"; $l10.Location = "15,268"; $l10.AutoSize = $true
$html = New-Object System.Windows.Forms.CheckBox
$html.Text = "HTML (s'ouvre dans le navigateur)"; $html.Location = "160,265"; $html.AutoSize = $true; $html.Checked = $true
$md = New-Object System.Windows.Forms.CheckBox
$md.Text = "Markdown (.md)"; $md.Location = "370,265"; $md.AutoSize = $true

# Connection: time to open a connection to the transcription server (median of 3), no data sent.
$ms = @(1..3 | ForEach-Object {
    $tcp = New-Object System.Net.Sockets.TcpClient
    $chrono = [System.Diagnostics.Stopwatch]::StartNew()
    try { if ($tcp.ConnectAsync("platform.vocametrix.com", 443).Wait(3000)) { $chrono.ElapsedMilliseconds } } catch {}
    $tcp.Dispose()
}) | Sort-Object
$l7 = New-Object System.Windows.Forms.Label
$l7.Location = "15,305"; $l7.Size = "470,20"
if ($ms.Count -eq 0) {
    $l7.Text = "Connexion : Vocametrix injoignable. Vérifiez Internet, sinon la réunion ne sera pas transcrite."
    $l7.ForeColor = [System.Drawing.Color]::Firebrick
} else {
    $mediane = $ms[[int][math]::Floor($ms.Count / 2)]
    if ($mediane -lt 150) { $etat = "bonne"; $couleur = "ForestGreen" }
    elseif ($mediane -lt 400) { $etat = "moyenne, la transcription peut prendre du retard"; $couleur = "DarkOrange" }
    else { $etat = "lente, la transcription risque d'arriver en retard ou de couper"; $couleur = "Firebrick" }
    $l7.Text = "Connexion à Vocametrix : $etat ($mediane ms)."
    $l7.ForeColor = [System.Drawing.Color]::$couleur
}

# Remaining credit: the microphone and the PC sound are billed each, so a meeting uses it twice.
$l9 = New-Object System.Windows.Forms.Label
$l9.Location = "15,330"; $l9.Size = "470,20"
$solde = if (Test-Path $python) { & $python $client --out x --solde 2>$null | Select-String '^SOLDE (\d+)' } else { $null }
if ($solde) {
    $minutes = [int]$solde.Matches[0].Groups[1].Value
    $l9.Text = "Minutes restantes : environ $([math]::Floor($minutes / 2)) min de réunion (solde $minutes min, micro et son du PC décomptés chacun)."
    $l9.ForeColor = if ($minutes -lt 60) { [System.Drawing.Color]::Firebrick } else { [System.Drawing.Color]::DimGray }
} else {
    $l9.Text = "Minutes restantes : non disponibles ici, voir https://www.vocametrix.com/profile"
    $l9.ForeColor = [System.Drawing.Color]::DimGray
}

$l3 = New-Object System.Windows.Forms.Label
$l3.Text = "Cette réunion concerne"; $l3.Location = "15,373"; $l3.AutoSize = $true
$dossierBox = New-Object System.Windows.Forms.TextBox
$dossierBox.Text = $Dossier; $dossierBox.Location = "160,370"; $dossierBox.Width = 230; $dossierBox.ReadOnly = $true
$parcourir = New-Object System.Windows.Forms.Button
$parcourir.Text = "Parcourir…"; $parcourir.Location = "400,369"; $parcourir.Width = 80
$parcourir.Add_Click({
    $choix = New-Object System.Windows.Forms.FolderBrowserDialog
    $choix.Description = "Dossier des documents de la réunion : Claude y cherche les réponses et y écrit le compte rendu."
    $choix.SelectedPath = $dossierBox.Text
    if ($choix.ShowDialog($form) -eq "OK") { $dossierBox.Text = $choix.SelectedPath; Update-Index }
})
$l8 = New-Object System.Windows.Forms.Label
$l8.Location = "160,396"; $l8.Size = "320,18"; $l8.ForeColor = [System.Drawing.Color]::DimGray
function Update-Index {
    $index = Get-Item -LiteralPath (Join-Path $dossierBox.Text "INDEX.md") -ErrorAction SilentlyContinue
    $l8.Text = if (-not $index) { "Pas encore d'index : Claude le crée au démarrage." }
        elseif ($index.LastWriteTime -lt (Get-Date).AddHours(-24)) { "Index du $($index.LastWriteTime.ToString('dd.MM HH:mm')) : Claude le refait au démarrage." }
        else { "Index à jour ($($index.LastWriteTime.ToString('dd.MM HH:mm')))." }
}
Update-Index

$ok = New-Object System.Windows.Forms.Button
$ok.Text = "Démarrer"; $ok.Location = "310,430"; $ok.DialogResult = "OK"
$annuler = New-Object System.Windows.Forms.Button
$annuler.Text = "Annuler"; $annuler.Location = "400,430"; $annuler.DialogResult = "Cancel"
$html.Add_CheckedChanged({ $ok.Enabled = $html.Checked -or $md.Checked })  # at least one format
$md.Add_CheckedChanged({ $ok.Enabled = $html.Checked -or $md.Checked })
$form.AcceptButton = $ok; $form.CancelButton = $annuler
$form.Controls.AddRange(@($logo, $avec, $l1, $langue, $l4, $micro, $l5, $hp, $l6, $l2, $sujet, $l10, $html, $md, $l7, $l9, $l3, $dossierBox, $parcourir, $l8, $ok, $annuler))

if ($form.ShowDialog() -ne "OK") { exit 1 }

$commande = "/reunion:meeting " + $codes[$langue.SelectedItem]
if ($micro.SelectedIndex -gt 0) { $commande += ' micro "' + $micro.SelectedItem + '"' }
if ($hp.SelectedIndex -gt 0) { $commande += ' hp "' + $hp.SelectedItem + '"' }
$formats = @(); if ($md.Checked) { $formats += "md" }; if ($html.Checked) { $formats += "html" }
$commande += " format " + ($formats -join ",")
$texte = ($sujet.Text -replace '"', "'").Trim()
if ($texte) { $commande += " sujet $texte" }

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    [System.Windows.Forms.MessageBox]::Show("Claude Code est introuvable. Installez-le, puis réessayez.", "Réunion avec Claude") | Out-Null
    exit 1
}
Set-Location -LiteralPath $dossierBox.Text
claude "$commande"
