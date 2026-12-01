#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "e33633c6a918e232f701e6b6ae5e717b57ac3029a59a73ecb16ca400b08d3bc4", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "powershell"}
# test_pipeline_client.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Import necessary .NET assemblies for crypto and structured clone simulation
Add-Type -AssemblyName System.Security.Cryptography
Add-Type -AssemblyName System.Runtime.Serialization

# Mock node.js modules behavior using PowerShell equivalents
$script:webcrypto = [System.Security.Cryptography.RandomNumberGenerator]

# Define the client function equivalent
function client {
    $local = @{ 'tlc-settings' = @{ universalCaptionApiKey = 'universal-secret'; pairingCode = 'pair-secret' } }
    $session = @{}
    $rows = @{}
    $received = @()
    
    # Storage mock
    $storage = {
        param($data)
        @{
            Get = {
                param($keys)
                $result = @{}
                if ($keys -isnot [array]) { $keys = @($keys) }
                foreach ($key in $keys) {
                    if ($data.ContainsKey($key)) {
                        $result[$key] = $data[$key]
                    }
                }
                return $result
            }.GetNewClosure()
            Set = {
                param($values)
                foreach ($kv in $values.GetEnumerator()) {
                    $data[$kv.Key] = $kv.Value
                }
            }.GetNewClosure()
        }
    }.Invoke($local)

    # Database mock with transaction support
    $database = @{
        Transaction = {
            $tx = @{}
            $operation = {
                param($fn)
                $req = @{}
                $job = Start-Job -ScriptBlock {
                    param($fnScript)
                    & ([ScriptBlock]::Create($fnScript))
                } -ArgumentList $fn.ToString()
                $req.Result = Receive-Job $job -Wait
                Remove-Job $job
                $req.OnSuccess.Invoke() | Out-Null
                $tx.OnComplete.Invoke() | Out-Null
                return $req
            }.GetNewClosure()
            
            $tx.ObjectStore = {
                return @{
                    Put = {
                        param($row)
                        $operation.Invoke({
                            $rows[$row.eventId] = $row.PSObject.Copy()
                        })
                    }.GetNewClosure()
                    
                    Delete = {
                        param($id)
                        $operation.Invoke({
                            $rows.Remove($id)
                        })
                    }.GetNewClosure()
                    
                    GetAll = {
                        $operation.Invoke({
                            return @($rows.Values | ForEach-Object { $_.PSObject.Copy() })
                        })
                    }.GetNewClosure()
                }
            }.GetNewClosure()
            
            return $tx
        }.GetNewClosure()
    }

    # IndexedDB mock
    $indexedDB = @{
        Open = {
            $req = @{}
            Start-Sleep -Milliseconds 1
            $req.Result = $database
            $req.OnSuccess.Invoke() | Out-Null
            return $req
        }.GetNewClosure()
    }

    # Context setup similar to VM context in Node.js
    $context = @{
        crypto = $webcrypto
        indexedDB = $indexedDB
        AbortSignal = $null
        console = @{
            log = { Write-Host $args }
        }
        
        chrome = @{
            storage = @{
                local = $storage
                session = (& { param($d) (& $storage $d) } $session)
            }
            runtime = @{ id = 'self' }
            alarms = @{
                create = {}
                onAlarm = @{ addListener = {} }
            }
        }
        
        fetch = {
            param($url, $options)
            if ($url.EndsWith('/events')) {
                $bodyObj = $options.Body | ConvertFrom-Json
                $received.Add($bodyObj)
            }
            return @{
                ok = $true
                json = { return @{ cursor = $received.Count } }
            }
        }.GetNewClosure()
    }

    # Load and execute pipeline-client.js script content
    $scriptPath = Join-Path $PSScriptRoot "../browser-extension/pipeline-client.js"
    $scriptContent = Get-Content -Path $scriptPath -Raw
    
    # Execute script within context (limited emulation)
    Invoke-Expression $scriptContent
    
    return @{
        api = $TLCPipelines
        local = $local
        session = $session
        received = $received
        rows = $rows
    }
}

# Test implementation
Describe "one key, two tabs, reload and delayed old-document events stay separate" {
    It "should process events correctly" {
        $c = client
        
        # Simulate asynchronous operations
        $c.api.start(1, 'doc-a') | Out-Null
        $c.api.start(2, 'doc-b') | Out-Null
        $c.api.publish(1, 'chat', @{ text = 'first' }, 'pair-secret', 'chat', 'doc-a') | Out-Null
        $c.api.start(1, 'doc-c') | Out-Null
        $c.api.publish(1, 'chat', @{ text = 'late' }, 'late', 'chat', 'doc-a') | Out-Null
        $c.api.publish(1, 'chat', @{ text = 'current' }, 'current', 'chat') | Out-Null
        
        # Wait for async completion (emulated via sleep)
        for ($i = 0; $i -lt 30; $i++) {
            Start-Sleep -Milliseconds 1
            $c.api.flush() | Out-Null
        }
        
        # Assertions
        $c.rows.Count | Should -Be 0
        
        $chats = $c.received | Where-Object { $_.pipeline -eq 'chat' -and $_.availability -eq 'available' }
        ($chats | ForEach-Object { $_.documentId }) | Should -Be @('doc-a', 'doc-a', 'doc-c')
        $chats[0].raw | Should -Be '[credential removed]'
        $chats[0].credentialsRedacted | Should -BeTrue
        
        $b = $c.received | Where-Object { $_.documentId -eq 'doc-b' }
        $chats[0].tabId | Should -Not -Be $b.tabId
        $chats[0].clientId | Should -Be $b.clientId
        
        ($c.received | ForEach-Object { $_.eventId } | Sort-Object -Unique).Count | Should -Be $c.received.Count
    }
}
