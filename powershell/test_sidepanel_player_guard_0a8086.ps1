#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "4f8915f94d3cc69fae702580ff9d6a8cfebf917c491e692be8d647f68f3943f4", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "powershell"}
# test_sidepanel_player_guard.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Lade benötigte Module
Add-Type -AssemblyName System.IO.Compression.FileSystem

# Funktion zum Lesen einer Datei
function Get-ContentFromFile {
    param (
        [string]$Path
    )
    return [System.IO.File]::ReadAllText($Path)
}

# Funktion zum Finden des Indexes eines Substrings
function Get-StringIndex {
    param (
        [string]$Source,
        [string]$Search,
        [int]$StartIndex = 0
    )
    return $Source.IndexOf($Search, $StartIndex)
}

# Funktion zum Extrahieren eines Substrings
function Get-Substring {
    param (
        [string]$Source,
        [int]$Start,
        [int]$Length
    )
    return $Source.Substring($Start, $Length)
}

# Hauptfunktion
async function Main {
    try {
        # Definiere Variablen
        $reply = $null
        $calls = 0
        $rendered = @()
        
        # Lese die Quelldatei
        $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
        $sourcePath = Join-Path $scriptDir "../browser-extension/sidepanel.js"
        $source = Get-ContentFromFile -Path $sourcePath
        
        # Finde Start- und Endpositionen
        $start = Get-StringIndex -Source $source -Search "  async function refreshPlayer()"
        $end = Get-StringIndex -Source $source -Search "  function setButtonBusy" -StartIndex $start
        
        # Überprüfe, ob die Positionen gültig sind
        if ($start -lt 0 -or $end -le $start) {
            throw "Could not find function boundaries"
        }
        
        # Erstelle Kontext
        $context = @{
            activeTabId = 1
            activeIsTikTok = $true
            playerContextGeneration = 0
            send = {
                $script:calls++
                return [System.Threading.Tasks.Task]::Run({
                    param($resolve)
                    $script:reply = $resolve
                })
            }
            renderPlayer = {
                param($state)
                $script:rendered += $state
            }
        }
        
        # Extrahiere und führe den Code aus
        $codeToRun = Get-Substring -Source $source -Start $start -Length ($end - $start)
        
        # Erstelle ein temporäres Scriptblock für die Ausführung
        $scriptBlock = [ScriptBlock]::Create($codeToRun)
        
        # Führe den Code im Kontext aus (simuliert)
        # In PowerShell können wir nicht direkt VM-Kontext wie in Node.js verwenden,
        # daher simulieren wir das Verhalten
        
        # Simuliere refreshPlayer Aufruf
        $pending = & $scriptBlock
        
        $context.activeTabId = 2
        & $context.send.InvokeReturnAsIs() | Out-Null
        $reply.Invoke(@{response=@{playerState=@{playing=$true}}})
        
        # Warte auf Abschluss
        $pending.AsyncWaitHandle.WaitOne()
        
        if ($rendered.Count -ne 0) {
            throw "Old tab response must be ignored"
        }
        
        $context.activeIsTikTok = $false
        # Simuliere erneuten Aufruf
        $pending = & $scriptBlock
        
        if ($calls -ne 1) {
            throw "Non-TikTok tabs must not be polled"
        }
        
        $context.activeIsTikTok = $true
        $pending = & $scriptBlock
        $reply.Invoke(@{response=@{playerState=@{playing=$true}}})
        
        # Warte auf Abschluss
        $pending.AsyncWaitHandle.WaitOne()
        
        if ($rendered.Count -ne 1) {
            throw "Current tab response must render"
        }
        
        $pending = & $scriptBlock
        $context.activeTabId = 3
        $context.playerContextGeneration++
        $context.activeTabId = 2
        $context.playerContextGeneration++
        $reply.Invoke(@{response=@{playerState=@{playing=$false}}})
        
        # Warte auf Abschluss
        $pending.AsyncWaitHandle.WaitOne()
        
        if ($rendered.Count -ne 1) {
            throw "Returning to the same tab must not revive an old response"
        }
        
        # Prüfe Source auf bestimmtes Muster
        if ($source -notmatch "async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;") {
            throw "Context invalidation must precede asynchronous tab lookup"
        }
        
        Write-Host "PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered"
    }
    catch {
        Write-Error $_.Exception.Message
        exit 1
    }
}

# Führe Hauptfunktion aus
Main
