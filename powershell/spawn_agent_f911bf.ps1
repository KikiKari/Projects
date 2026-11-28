#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "ae63a2243a02d4d1738f48056585267446359a696a7c71f90b02a6c339dd179d", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "powershell"}
# spawn_agent.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Sub-Agent spawner - Einfache CLI für sessions_spawn

.DESCRIPTION
Hilft beim Spawnen von Sub-Agents und gibt verschiedene Ausgabeformate aus.

.PARAMETER Task
Aufgabenbeschreibung (required)

.PARAMETER Label
Optionaler Label

.PARAMETER Model
KI-Modell

.PARAMETER Thinking
Thinking Level (low, medium, high)

.PARAMETER Timeout
Timeout in Sekunden (default: 900)

.PARAMETER Thread
Thread-Binding aktivieren

.PARAMETER Mode
Run mode (run, session)

.PARAMETER Output
Output format (tool, slash, json)

.EXAMPLE
.\spawn_agent.ps1 -Task "Analyze logs"

.EXAMPLE
.\spawn_agent.ps1 -Task "Code review" -Model "openrouter/anthropic/claude-haiku-4.5" -Timeout 1800

.EXAMPLE
.\spawn_agent.ps1 -Task "Batch process" -Label "batch-worker" -Thread
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$Task,
    
    [string]$Label,
    
    [string]$Model,
    
    [ValidateSet("low", "medium", "high")]
    [string]$Thinking,
    
    [int]$Timeout = 900,
    
    [switch]$Thread,
    
    [ValidateSet("run", "session")]
    [string]$Mode = "run",
    
    [ValidateSet("tool", "slash", "json")]
    [string]$Output = "tool"
)

# Definiere den Workspace-Pfad
$WORKSPACE = "/home/openclaw/.openclaw/workspace"

# Füge den Workspace zum Suchpfad hinzu, falls noch nicht vorhanden
if (-not ($env:PSModulePath -split [System.IO.Path]::PathSeparator | Where-Object { $_ -eq $WORKSPACE })) {
    $env:PSModulePath = "$WORKSPACE$([System.IO.Path]::PathSeparator)$env:PSModulePath"
}

# Lade die benötigten Module/Klassen
# In PowerShell müssten diese als .psm1 oder .ps1 Dateien vorliegen
# Da dies hier nicht der Fall ist, simulieren wir die Modelldaten

# Verfügbare Modelle (Simulation)
# In einer echten Implementierung würden diese dynamisch geladen
$MODELS = @(
    "openrouter/anthropic/claude-haiku-4.5",
    "openrouter/google/gemini-pro",
    "openai/gpt-4"
)

# Prüfe ob das angegebene Modell gültig ist
if ($Model -and $MODELS -notcontains $Model) {
    Write-Error "Ungültiges Modell: $Model"
    exit 1
}

class SubAgentSpawner {
    static [hashtable] GetSpawnConfig(
        [string]$Task,
        [string]$Label,
        [string]$Model,
        [string]$Thinking,
        [int]$Timeout,
        [bool]$Thread,
        [string]$Mode
    ) {
        $config = @{
            task = $Task
        }
        
        if ($Label) {
            $config.label = $Label
        }
        
        if ($Model -and $script:MODELS -contains $Model) {
            $config.model = $Model
        }
        
        if ($Thinking) {
            $config.thinking = $Thinking
        }
        
        if ($Timeout) {
            $config.runTimeoutSeconds = $Timeout
        }
        
        if ($Thread) {
            $config.thread = $true
            if ($Mode -eq "run") {
                $config.mode = "session"  # thread requires session mode
            }
        } else {
            $config.mode = $Mode
        }
        
        return $config
    }
    
    static [void] PrintSpawnCommand([hashtable]$Config) {
        Write-Host "`n🛠️  Tool-Aufruf:"
        Write-Host ("=" * 50)
        Write-Host "sessions_spawn("
        
        foreach ($key in $Config.Keys) {
            $value = $Config[$key]
            if ($value -is [string]) {
                Write-Host "    $key=`"$value`""
            } else {
                Write-Host "    $key=$value"
            }
        }
        
        Write-Host ")"
        Write-Host ("=" * 50)
    }
    
    static [void] PrintSlashCommand([hashtable]$Config) {
        $task = $Config.task ?? ""
        $label = $Config.label ?? "agent"
        $model = $Config.model ?? ""
        
        $cmd = "/subagents spawn $label `"$task`""
        if ($model) {
            $cmd += " --model $model"
        }
        if ($Config.thinking) {
            $cmd += " --thinking $($Config.thinking)"
        }
        
        Write-Host "`n💬 Slash Command:"
        Write-Host ("=" * 50)
        Write-Host $cmd
        Write-Host ("=" * 50)
    }
}

# Hauptprogramm
try {
    $spawner = [SubAgentSpawner]::new()
    $config = [SubAgentSpawner]::GetSpawnConfig(
        $Task, $Label, $Model, $Thinking, $Timeout, 
        $Thread.IsPresent, $Mode
    )
    
    Write-Host "✅ Sub-Agent Konfiguration:"
    $configJson = $config | ConvertTo-Json -Depth 10
    Write-Host $configJson
    
    switch ($Output) {
        "tool" {
            [SubAgentSpawner]::PrintSpawnCommand($config)
        }
        "slash" {
            [SubAgentSpawner]::PrintSlashCommand($config)
        }
        "json" {
            Write-Host "`n📄 JSON:"
            Write-Host $configJson
            
            # Speichere als Datei
            $labelName = if ($config.label) { $config.label } else { "spawn" }
            $outputFile = "/tmp/subagent_$labelName.json"
            $config | ConvertTo-Json -Depth 10 | Out-File -FilePath $outputFile -Encoding utf8
            Write-Host "💾 Gespeichert: $outputFile"
        }
    }
}
catch {
    Write-Error "Fehler beim Ausführen: $_"
    exit 1
}
