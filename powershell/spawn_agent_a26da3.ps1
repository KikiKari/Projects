#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "4e4c180640044a1178fc8af17473595464b2cfc38410cccd73ee2df1463c5ea1", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "powershell"}
# spawn_agent.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Sub-Agent spawner - Einfache CLI für sessions_spawn

.DESCRIPTION
Dieses Skript hilft beim Erstellen und Ausgeben von Konfigurationen für den sessions_spawn Befehl.
Es unterstützt verschiedene Ausgabeformate wie Tool-Aufruf, Slash Command und JSON.

.PARAMETER Task
Die Aufgabenbeschreibung für den Sub-Agenten.

.PARAMETER Label
Ein optionaler Label für den Sub-Agenten.

.PARAMETER Model
Das zu verwendende KI-Modell. Muss einer der verfügbaren Modelle sein.

.PARAMETER Thinking
Das Denklevel des Agenten. Mögliche Werte sind low, medium, high.

.PARAMETER Timeout
Timeout in Sekunden. Standardwert ist 900.

.PARAMETER Thread
Aktiviert Thread-Binding.

.PARAMETER Mode
Der Ausführungsmodus. Mögliche Werte sind run, session. Standardwert ist run.

.PARAMETER Output
Das Ausgabeformat. Mögliche Werte sind tool, slash, json. Standardwert ist tool.

.EXAMPLE
.\spawn_agent.ps1 -Task "Analyze logs"

.EXAMPLE
.\spawn_agent.ps1 -Task "Code review" -Model "openai/gpt-5.6-sol" -Timeout 1800

.EXAMPLE
.\spawn_agent.ps1 -Task "Batch process" -Label "batch-worker" -Thread
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$Task,

    [string]$Label,

    [ValidateScript({
        $models = Get-Models
        if ($models -contains $_) {
            return $true
        } else {
            throw "Modell '$_' ist nicht verfügbar. Verfügbare Modelle: $($models -join ', ')"
        }
    })]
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

function Get-Models {
    $configPath = $env:OPENCLAW_CONFIG ?? "/home/openclaw/.openclaw/openclaw.json"
    try {
        $configContent = Get-Content -Path $configPath -Encoding UTF8 -Raw
        $config = $configContent | ConvertFrom-Json
        $modelConfig = $config.agents.defaults.model
        $candidates = @($modelConfig.primary) + @($modelConfig.fallbacks)
    } catch {
        Write-Error "Modellkonfiguration kann nicht geladen werden: $configPath`: $_"
        exit 1
    }

    $models = @()
    foreach ($candidate in $candidates) {
        if ($candidate -is [string] -and $candidate -and -not $candidate.StartsWith("anthropic/")) {
            $models += $candidate
        }
    }

    $uniqueModels = $models | Sort-Object -Unique
    if (-not $uniqueModels) {
        Write-Error "Keine allgemein verfügbaren Modelle in $configPath"
        exit 1
    }

    return $uniqueModels
}

$MODELS = Get-Models

class SubAgentSpawner {
    static [hashtable] GetSpawnConfig([string]$Task, [string]$Label, [string]$Model, [string]$Thinking, [int]$Timeout, [bool]$Thread, [string]$Mode) {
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
                $config.mode = "session"
            }
        } else {
            $config.mode = $Mode
        }

        return $config
    }

    static [void] PrintSpawnCommand([hashtable]$Config) {
        Write-Host ""
        Write-Host "🛠️  Tool-Aufruf:"
        Write-Host "=================================================="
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
        Write-Host "=================================================="
    }

    static [void] PrintSlashCommand([hashtable]$Config) {
        $task = $Config.ContainsKey("task") ? $Config["task"] : ""
        $label = $Config.ContainsKey("label") ? $Config["label"] : "agent"
        $model = $Config.ContainsKey("model") ? $Config["model"] : ""

        $cmd = "/subagents spawn $label `"$task`""
        if ($model) {
            $cmd += " --model $model"
        }
        if ($Config.ContainsKey("thinking")) {
            $cmd += " --thinking $($Config["thinking"])"
        }

        Write-Host ""
        Write-Host "💬 Slash Command:"
        Write-Host "=================================================="
        Write-Host $cmd
        Write-Host "=================================================="
    }
}

try {
    $spawner = [SubAgentSpawner]::new()
    $config = [SubAgentSpawner]::GetSpawnConfig($Task, $Label, $Model, $Thinking, $Timeout, $Thread.IsPresent, $Mode)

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
            Write-Host ""
            Write-Host "📄 JSON:"
            Write-Host $configJson

            # Speichere als Datei
            $fileName = "subagent_$($config.label ?? 'spawn').json"
            $outputFile = Join-Path "/tmp" $fileName
            $config | ConvertTo-Json -Depth 10 | Out-File -FilePath $outputFile -Encoding utf8
            Write-Host "💾 Gespeichert: $outputFile"
        }
    }
} catch {
    Write-Error $_.Exception.Message
    exit 1
}
