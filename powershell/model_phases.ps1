# abstraction-provenance: {"artifact_sha256": "15de57fac925b42273427fc71efcb6ffa7a0317126f08f6f7bb87d014e83c2d9", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "powershell"}
# model_phases.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
# Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

# Configured translation model chains for each execution phase.

$script:PHASE_MODELS = @{
    "external" = @(
        "openrouter/deepseek/deepseek-v4.1-flash-1017",
        "openrouter/z-ai/glm-5.3",
        "openrouter/qwen/qwen3-coder-next",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openai/gpt-6-luna"
    )
    "hybrid" = @(
        "ollama/gemma4:12b",
        "ollama/qwen3.5:9b",
        "openai/gpt-6-luna",
        "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "openrouter/auto-code"
    )
    "local" = @(
        "ollama/mimo-v2.6:9b",
        "ollama/qwen3.5:9b",
        "ollama/gemma4:12b",
        "ollama/qwen3.5:4b",
        "ollama/gemma4:e4b"
    )
}

function Get-ModelsForPhase {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet("external", "hybrid", "local")]
        [string]$Phase,
        [string]$Override = $null
    )
    if ($Override) {
        return @($Override)
    } else {
        return [System.Collections.ArrayList]$script:PHASE_MODELS[$Phase]
    }
}

function Get-NextPhase {
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$NodeState,
        [Parameter(Mandatory = $true)]
        [datetime]$CycleEnd,
        [datetime]$Now = [datetime]::UtcNow
    )
    if ($Now -ge $CycleEnd) {
        return $null
    }
    if (-not $NodeState.ContainsKey("external_finished") -or -not $NodeState["external_finished"]) {
        return "external"
    }
    if (-not $NodeState.ContainsKey("hybrid_finished") -or -not $NodeState["hybrid_finished"]) {
        return "hybrid"
    }
    return "local"
}

function Finish-Phase {
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$NodeState,
        [Parameter(Mandatory = $true)]
        [ValidateSet("external", "hybrid", "local")]
        [string]$Phase
    )
    if ($Phase -eq "external") {
        $NodeState["external_finished"] = $true
    } elseif ($Phase -eq "hybrid") {
        if (-not $NodeState.ContainsKey("external_finished") -or -not $NodeState["external_finished"]) {
            throw "external phase has not finished"
        }
        $NodeState["hybrid_finished"] = $true
    } elseif ($Phase -ne "local") {
        throw "unknown translation phase"
    }
}

function Test-CanRetryFailed {
    param(
        [Parameter(Mandatory = $true)]
        $Entry,
        [Parameter(Mandatory = $true)]
        [ValidateSet("external", "hybrid", "local")]
        [string]$Phase,
        [Nullable[double]]$Now = $null
    )
    if (-not ($Entry -is [hashtable]) -or $Entry['status'] -ne 'failed') {
        return $false
    }
    $job = $Entry['job']
    if (-not ($job -is [hashtable])) {
        return $false
    }
    $old = $job['model_phase']
    if (($old -eq 'external' -and $Phase -eq 'hybrid') -or ($old -eq 'hybrid' -and $Phase -eq 'local')) {
        return $true
    }
    $failedAt = $Entry['failed_at']
    $retryableCapacity = $Entry['failure_reason'] -eq 'worker_capacity'
    $currentTime = if ($Now -eq $null) { (Get-Date).ToUniversalTime().Subtract([datetime]::UnixEpoch).TotalSeconds } else { $Now }
    return ($old -eq $Phase -and ($Phase -eq 'local' -or $retryableCapacity) -and
            $failedAt -is [double] -and $failedAt -isnot [bool] -and
            ($currentTime - $failedAt) -ge 300)
}

function Run-GatewayCycle {
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$State,
        [Parameter(Mandatory = $true)]
        [array]$Nodes,
        [Parameter(Mandatory = $true)]
        [array]$LocalNodes,
        [Parameter(Mandatory = $true)]
        [scriptblock]$RunPass,
        [Parameter(Mandatory = $true)]
        [scriptblock]$Save,
        [scriptblock]$Clock = { (Get-Date).ToUniversalTime().Subtract([datetime]::UnixEpoch).TotalSeconds },
        [scriptblock]$Sleep = { Start-Sleep -Seconds $args[0] },
        [double]$Duration = (6 * 60 * 60),
        [string]$PendingCollection = 'auftraege',
        [string]$Priority = $null
    )
    if ($Duration -le 0) {
        throw 'cycle duration must be positive'
    }
    $now = & $Clock
    $cycle = $State['modellzyklus']
    if (-not ($cycle -is [hashtable]) -or $now -ge ($cycle['ende'] -as [double] -as [datetime] -or 0)) {
        $cycle = @{
            'start' = $now
            'ende'  = $now + $Duration
            'nodes' = [System.Collections.ArrayList]@()
            'status' = @{}
        }
        foreach ($node in $Nodes) {
            if (-not $cycle['nodes'].Contains($node)) {
                $cycle['nodes'].Add($node) | Out-Null
            }
        }
        if ($Priority) {
            $cycle['prioritaet'] = $Priority
        }
        $State['modellzyklus'] = $cycle
        & $Save $State
    }
    $totals = @{
        'erzeugt'       = 0
        'uebersprungen' = 0
        'verworfen'     = 0
        'dateien'       = 0
    }
    $unassigned = 0

    function Add-Result {
        param($Result)
        if ($Result -is [hashtable]) {
            foreach ($key in $totals.Keys) {
                $totals[$key] += $Result[$key] -as [int] -as [int] ?? 0
            }
            $unassigned += $Result['nicht_zugeordnet'] -as [int] -as [int] ?? 0
        }
    }

    function Finish-Cycle {
        $unresolved = 0
        $pendingState = $State[$PendingCollection]
        if ($pendingState -is [hashtable]) {
            foreach ($entry in $pendingState.Values) {
                if (-not ($entry -is [hashtable]) -or -not ($entry['job'] -is [hashtable])) {
                    continue
                }
                $job = $entry['job']
                if ($job['model_cycle'] -ne $cycle['start']) {
                    continue
                }
                if ($entry['status'] -ne 'completed' -or -not $entry['accepted']) {
                    $unresolved++
                }
            }
        }
        $unfinishedNodes = 0
        foreach ($node in $cycle['nodes']) {
            $nodeStatus = $cycle['status'][$node]
            $allPhasesFinished = $true
            foreach ($phase in @('external', 'hybrid')) {
                $finishedKey = $phase + '_finished'
                if (-not $nodeStatus.ContainsKey($finishedKey) -or -not $nodeStatus[$finishedKey]) {
                    $allPhasesFinished = $false
                    break
                }
            }
            if (-not $allPhasesFinished) {
                $unfinishedNodes++
            }
        }
        $totals['verworfen'] = $unassigned + $unresolved + $unfinishedNodes
        return $totals
    }

    while (& $Clock -lt $cycle['ende']) {
        foreach ($phase in @('external', 'hybrid')) {
            foreach ($node in $cycle['nodes']) {
                if (& $Clock -ge $cycle['ende']) {
                    return Finish-Cycle
                }
                $nodeState = $cycle['status'].SetDefault($node, @{})
                $finishedKey = $phase + '_finished'
                if ($nodeState.ContainsKey($finishedKey) -and $nodeState[$finishedKey]) {
                    continue
                }
                if ($phase -eq 'hybrid' -and (-not $nodeState.ContainsKey('external_finished') -or -not $nodeState['external_finished'])) {
                    continue
                }
                $result = & $RunPass $node $phase $cycle['ende']
                Add-Result $result
                if ($result['zeitfenster_abgelaufen']) {
                    return Finish-Cycle
                }
                if (-not $result['node_nicht_verfuegbar'] -and ($result['gestartet'] -as [int] -as [int] ?? 1) -gt 0) {
                    Finish-Phase $nodeState $phase
                    & $Save $State
                }
            }
        }
        $progress = 0
        $failed = $false
        foreach ($node in $cycle['nodes']) {
            if (& $Clock -ge $cycle['ende']) {
                break
            }
            if (-not $LocalNodes.Contains($node) -or -not $cycle['status'][$node]['hybrid_finished']) {
                continue
            }
            $result = & $RunPass $node 'local' $cycle['ende']
            Add-Result $result
            $progress += $result['erzeugt'] -as [int] -as [int] ?? 0
            $failed = $failed -or ($result['verworfen'] -or $result['node_nicht_verfuegbar'])
            if ($result['zeitfenster_abgelaufen']) {
                return Finish-Cycle
            }
        }
        if ($progress -eq 0) {
            $pending = $false
            $pendingState = $State[$PendingCollection]
            if ($pendingState -is [hashtable]) {
                foreach ($entry in $pendingState.Values) {
                    if (-not ($entry -is [hashtable]) -or -not ($entry['job'] -is [hashtable])) {
                        continue
                    }
                    $job = $entry['job']
                    $modelPhase = $job['model_phase']
                    if ($modelPhase -in @('external', 'hybrid', 'local')) {
                        $failedAt = $entry['failed_at']
                        if ($failedAt -is [double] -and $failedAt -ge $cycle['start']) {
                            $pending = $true
                            break
                        }
                    }
                }
            }
            if (-not ($failed -or $pending)) {
                break
            }
            $remaining = $cycle['ende'] - (& $Clock)
            if ($remaining -le 0) {
                break
            }
            & $Sleep ([math]::Min(300, $remaining))
        }
    }
    return Finish-Cycle
}
