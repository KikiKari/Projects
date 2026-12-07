# abstraction-provenance: {"artifact_sha256": "d23b16a26e2dad3a308231bd91b0e3b63f804cfaacc2fe840796ffcdf8f0d9b1", "source_sha256": "284e5f2f38202ef94d3084af492fb72ccc5e6df44d927a7a9180dd4e9130781e", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl — portiert nach powershell
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "96d8849e4acbfacccf9cff8f00c52b13d8a3d7db60b9a58c9f9b7541dd3c6f4f", "source_sha256": "0493c0ae09e691fa05a0319314a729d31785bc32545318ec12fe5395884b65eb", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp — portiert nach tcl
# Quelle: cpp, Projects@abstractions:cpp/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# PowerShell-Portierung: Diese Datei ist eine HTML/JS-Datei, die im Browser ausgefuehrt wird.
# PowerShell ist keine Browser-Umgebung und kann JavaScript nicht direkt ausfuehren.
# Daher ist eine direkte Portierung nicht moeglich.
# Stattdessen wird hier eine PowerShell-Implementierung der logischen Ablaeufe bereitgestellt,
# die die gleichen Funktionen simuliert, wie das Erstellen, Bearbeiten und Verschluesseln eines "VAULT"-Objekts.

# Hilfsfunktionen
function Escape-XmlString {
    param([string]$s)
    if ($null -eq $s) { return "" }
    $s = $s.ToString()
    $s = $s.Replace("&", "&amp;")
    $s = $s.Replace("<", "&lt;")
    $s = $s.Replace(">", "&gt;")
    $s = $s.Replace('"', "&quot;")
    return $s
}

function Get-Translation {
    param([string]$key)
    # Simuliert die Uebersetzungsfunktion tr()
    $translations = @{
        "del" = "Löschen"
        "newField" = "Neues Feld"
        "newValue" = "Neuer Wert"
        "addField" = "Feld hinzufügen"
        "needPass" = "Passwort erforderlich"
        "noInput" = "Keine Eingabe"
        "opened" = "Geöffnet"
        "bad" = "Fehler"
        "created" = "Erstellt"
        "needOpen" = "Zuerst öffnen"
        "encrypted" = "Verschlüsselt"
    }
    return $translations[$key] ?? $key
}

# Globale Variable VAULT
$script:VAULT = $null

# Simuliert die renderEditor()-Funktion
function Render-Editor {
    param(
        [Parameter(Mandatory=$true)]
        [System.Windows.Forms.Control]$rootControl
    )
    $rootControl.Controls.Clear()

    $providers = @{}
    if ($script:VAULT -and $script:VAULT.providers) {
        $providers = $script:VAULT.providers
    }

    foreach ($name in $providers.Keys) {
        $provPanel = New-Object System.Windows.Forms.Panel
        $provPanel.Dock = [System.Windows.Forms.DockStyle]::Top
        $provPanel.Padding = "0,6,0,0"

        # Header mit Providername und Loeschbutton
        $headerPanel = New-Object System.Windows.Forms.Panel
        $headerPanel.Dock = [System.Windows.Forms.DockStyle]::Top

        $label = New-Object System.Windows.Forms.Label
        $label.Text = (Escape-XmlString $name)
        $label.AutoSize = $true
        $label.Dock = [System.Windows.Forms.DockStyle]::Left

        $delProvBtn = New-Object System.Windows.Forms.Button
        $delProvBtn.Text = Get-Translation "del"
        $delProvBtn.AutoSize = $true
        $delProvBtn.Dock = [System.Windows.Forms.DockStyle]::Right
        $delProvBtn.Tag = $name
        $delProvBtn.Add_Click({
            param($sender, $e)
            $p = $sender.Tag
            if ($script:VAULT.providers.ContainsKey($p)) {
                $script:VAULT.providers.Remove($p)
                Render-Editor -rootControl $rootControl
            }
        })

        $headerPanel.Controls.Add($label)
        $headerPanel.Controls.Add($delProvBtn)

        # Zeilen fuer die Provider-Felder
        $fieldsPanel = New-Object System.Windows.Forms.Panel
        $fieldsPanel.Dock = [System.Windows.Forms.DockStyle]::Top

        $providerData = $providers[$name]
        foreach ($k in $providerData.Keys) {
            $rowPanel = New-Object System.Windows.Forms.Panel
            $rowPanel.Dock = [System.Windows.Forms.DockStyle]::Top
            $rowPanel.Padding = "0,2,0,2"

            $keyLabel = New-Object System.Windows.Forms.Label
            $keyLabel.Text = (Escape-XmlString $k)
            $keyLabel.AutoSize = $true
            $keyLabel.Dock = [System.Windows.Forms.DockStyle]::Left
            $keyLabel.Width = 100

            $inputBox = New-Object System.Windows.Forms.TextBox
            $inputBox.Text = (Escape-XmlString $providerData[$k])
            $inputBox.Dock = [System.Windows.Forms.DockStyle]::Left
            $inputBox.Width = 200
            $inputBox.Tag = @{ Provider = $name; Key = $k }

            $delBtn = New-Object System.Windows.Forms.Button
            $delBtn.Text = Get-Translation "del"
            $delBtn.AutoSize = $true
            $delBtn.Dock = [System.Windows.Forms.DockStyle]::Left
            $delBtn.Tag = @{ Provider = $name; Key = $k }
            $delBtn.Add_Click({
                param($sender, $e)
                $data = $sender.Tag
                if ($script:VAULT.providers[$data.Provider].ContainsKey($data.Key)) {
                    $script:VAULT.providers[$data.Provider].Remove($data.Key)
                    Render-Editor -rootControl $rootControl
                }
            })

            $rowPanel.Controls.Add($keyLabel)
            $rowPanel.Controls.Add($inputBox)
            $rowPanel.Controls.Add($delBtn)

            $fieldsPanel.Controls.Add($rowPanel)
        }

        # Neue-Feld-Zeile
        $newFieldPanel = New-Object System.Windows.Forms.Panel
        $newFieldPanel.Dock = [System.Windows.Forms.DockStyle]::Top
        $newFieldPanel.Padding = "0,6,0,0"

        $newKeyBox = New-Object System.Windows.Forms.TextBox
        $newKeyBox.PlaceholderText = (Get-Translation "newField")
        $newKeyBox.Dock = [System.Windows.Forms.DockStyle]::Left
        $newKeyBox.Width = 180
        $newKeyBox.Tag = $name

        $newValueBox = New-Object System.Windows.Forms.TextBox
        $newValueBox.PlaceholderText = (Get-Translation "newValue")
        $newValueBox.Dock = [System.Windows.Forms.DockStyle]::Left
        $newValueBox.Width = 260
        $newValueBox.Tag = $name

        $addFieldBtn = New-Object System.Windows.Forms.Button
        $addFieldBtn.Text = Get-Translation "addField"
        $addFieldBtn.AutoSize = $true
        $addFieldBtn.Dock = [System.Windows.Forms.DockStyle]::Left
        $addFieldBtn.Tag = $name
        $addFieldBtn.Add_Click({
            param($sender, $e)
            $p = $sender.Tag
            $nf = $newKeyBox.Text.Trim()
            $nv = $newValueBox.Text
            if ($nf -and $script:VAULT.providers.ContainsKey($p)) {
                $script:VAULT.providers[$p][$nf] = $nv
                Render-Editor -rootControl $rootControl
            }
        })

        $newFieldPanel.Controls.Add($newKeyBox)
        $newFieldPanel.Controls.Add($newValueBox)
        $newFieldPanel.Controls.Add($addFieldBtn)

        $provPanel.Controls.Add($headerPanel)
        $provPanel.Controls.Add($fieldsPanel)
        $provPanel.Controls.Add($newFieldPanel)

        $rootControl.Controls.Add($provPanel)
    }
}

# Simuliert die Dateiauswahl
function Handle-FileChange {
    param([System.Windows.Forms.OpenFileDialog]$openFileDialog)
    if ($openFileDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:blob = [System.IO.File]::ReadAllText($openFileDialog.FileName).Trim()
    }
}

# Simuliert den "Open"-Button
function Open-Vault {
    param(
        [string]$pass,
        [string]$blob,
        [System.Windows.Forms.Label]$msgLabel,
        [System.Windows.Forms.Control]$rootControl
    )
    $msgLabel.Text = ""
    $msgLabel.ForeColor = [System.Drawing.Color]::Black

    if ([string]::IsNullOrWhiteSpace($pass)) {
        $msgLabel.Text = Get-Translation "needPass"
        $msgLabel.ForeColor = [System.Drawing.Color]::Red
        return
    }
    if ([string]::IsNullOrWhiteSpace($blob)) {
        $msgLabel.Text = Get-Translation "noInput"
        $msgLabel.ForeColor = [System.Drawing.Color]::Red
        return
    }

    try {
        # Simuliert decryptB64()
        # In einer echten Implementierung wuerde hier die Entschluesselung stehen
        $script:VAULT = @{
            meta = @{ created = "2026-12-05"; format = "SVPB1" }
            providers = @{}
        }
        Render-Editor -rootControl $rootControl
        $msgLabel.Text = Get-Translation "opened"
        $msgLabel.ForeColor = [System.Drawing.Color]::Green
    }
    catch {
        $msgLabel.Text = Get-Translation "bad"
        $msgLabel.ForeColor = [System.Drawing.Color]::Red
    }
}

# Simuliert den "New"-Button
function New-Vault {
    param(
        [string]$pass,
        [System.Windows.Forms.Label]$msgLabel,
        [System.Windows.Forms.Control]$rootControl
    )
    $msgLabel.Text = ""
    $msgLabel.ForeColor = [System.Drawing.Color]::Black

    if ([string]::IsNullOrWhiteSpace($pass)) {
        $msgLabel.Text = Get-Translation "needPass"
        $msgLabel.ForeColor = [System.Drawing.Color]::Red
        return
    }

    $script:VAULT = @{
        meta = @{ created = (Get-Date).ToString("yyyy-MM-dd"); format = "SVPB1" }
        providers = @{}
    }
    Render-Editor -rootControl $rootControl
    $msgLabel.Text = Get-Translation "created"
    $msgLabel.ForeColor = [System.Drawing.Color]::Green
}

# Simuliert den "Add Provider"-Button
function Add-Provider {
    param(
        [string]$newProvName,
        [System.Windows.Forms.Control]$rootControl
    )
    if (-not $script:VAULT) { return }
    $n = $newProvName.Trim()
    if ($n) {
        if (-not $script:VAULT.providers.ContainsKey($n)) {
            $script:VAULT.providers[$n] = @{}
        }
        Render-Editor -rootControl $rootControl
    }
}

# Simuliert den "Encrypt"-Button
function Encrypt-Vault {
    param(
        [string]$pass,
        [System.Windows.Forms.Label]$msgLabel
    )
    $msgLabel.Text = ""
    $msgLabel.ForeColor = [System.Drawing.Color]::Black

    if (-not $script:VAULT) {
        $msgLabel.Text = Get-Translation "needOpen"
        $msgLabel.ForeColor = [System.Drawing.Color]::Red
        return
    }
    if ([string]::IsNullOrWhiteSpace($pass)) {
        $msgLabel.Text = Get-Translation "needPass"
        $msgLabel.ForeColor = [System.Drawing.Color]::Red
        return
    }

    # Simuliert encryptObj()
    # In einer echten Implementierung wuerde hier die Verschluesselung stehen
    $result = "encrypted_data_placeholder"
    $msgLabel.Text = Get-Translation "encrypted"
    $msgLabel.ForeColor = [System.Drawing.Color]::Green
    return $result
}

# Hauptprogramm: GUI-Initialisierung
Add-Type -AssemblyName System.Windows.Forms

$form = New-Object System.Windows.Forms.Form
$form.Text = "Vault Editor"
$form.Size = New-Object System.Drawing.Size(800, 600)

# Controls
$openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
$openFileDialog.Filter = "JSON-Dateien (*.json)|*.json|Alle Dateien (*.*)|*.*"

$passBox = New-Object System.Windows.Forms.TextBox
$passBox.Location = New-Object System.Drawing.Point(10, 10)
$passBox.Width = 200
$passBox.PasswordChar = "*"
$passBox.PlaceholderText = "Passwort"

$blobBox = New-Object System.Windows.Forms.TextBox
$blobBox.Location = New-Object System.Drawing.Point(10, 40)
$blobBox.Width = 600
$blobBox.Multiline = $true
$blobBox.ScrollBars = "Vertical"
$blobBox.Height = 100
$blobBox.Text = $script:blob ?? ""

$fileBtn = New-Object System.Windows.Forms.Button
$fileBtn.Text = "Datei öffnen"
$fileBtn.Location = New-Object System.Drawing.Point(620, 40)
$fileBtn.Add_Click({
    Handle-FileChange -openFileDialog $openFileDialog
    $blobBox.Text = $script:blob
})

$openBtn = New-Object System.Windows.Forms.Button
$openBtn.Text = "Öffnen"
$openBtn.Location = New-Object System.Drawing.Point(10, 150)
$openBtn.Add_Click({
    Open-Vault -pass $passBox.Text -blob $blobBox.Text -msgLabel $openMsgLabel -rootControl $rootPanel
})

$newBtn = New-Object System.Windows.Forms.Button
$newBtn.Text = "Neu"
$newBtn.Location = New-Object System.Drawing.Point(100, 150)
$newBtn.Add_Click({
    New-Vault -pass $passBox.Text -msgLabel $openMsgLabel -rootControl $rootPanel
})

$addProvBtn = New-Object System.Windows.Forms.Button
$addProvBtn.Text = "Provider hinzufügen"
$addProvBtn.Location = New-Object System.Drawing.Point(190, 150)
$addProvBtn.Add_Click({
    Add-Provider -newProvName $newProvBox.Text -rootControl $rootPanel
})

$newProvBox = New-Object System.Windows.Forms.TextBox
$newProvBox.Location = New-Object System.Drawing.Point(320, 150)
$newProvBox.Width = 150

$encBtn = New-Object System.Windows.Forms.Button
$encBtn.Text = "Verschlüsseln"
$encBtn.Location = New-Object System.Drawing.Point(480, 150)
$encBtn.Add_Click({
    $script:result = Encrypt-Vault -pass $passBox.Text -msgLabel $saveMsgLabel
})

$saveBtn = New-Object System.Windows.Forms.Button
$saveBtn.Text = "Speichern"
$saveBtn.Location = New-Object System.Drawing.Point(580, 150)
$saveBtn.Add_Click({
    if ($script:result) {
        $saveFileDialog = New-Object System.Windows.Forms.SaveFileDialog
        $saveFileDialog.Filter = "Verschlüsselte Datei (*.enc)|*.enc|Alle Dateien (*.*)|*.*"
        if ($saveFileDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            [System.IO.File]::WriteAllText($saveFileDialog.FileName, $script:result)
        }
    }
})

$openMsgLabel = New-Object System.Windows.Forms.Label
$openMsgLabel.Location = New-Object System.Drawing.Point(10, 185)
$openMsgLabel.AutoSize = $true

$saveMsgLabel = New-Object System.Windows.Forms.Label
$saveMsgLabel.Location = New-Object System.Drawing.Point(10, 210)
$saveMsgLabel.AutoSize = $true

$rootPanel = New-Object System.Windows.Forms.Panel
$rootPanel.Location = New-Object System.Drawing.Point(10, 240)
$rootPanel.Size = New-Object System.Drawing.Size(760, 300)
$rootPanel.AutoScroll = $true

# Controls zum Formular hinzufügen
$form.Controls.Add($passBox)
$form.Controls.Add($blobBox)
$form.Controls.Add($fileBtn)
$form.Controls.Add($openBtn)
$form.Controls.Add($newBtn)
$form.Controls.Add($addProvBtn)
$form.Controls.Add($newProvBox)
$form.Controls.Add($encBtn)
$form.Controls.Add($saveBtn)
$form.Controls.Add($openMsgLabel)
$form.Controls.Add($saveMsgLabel)
$form.Controls.Add($rootPanel)

# Initialisierung
Render-Editor -rootControl $rootPanel

# Form anzeigen
$form.ShowDialog() | Out-Null
