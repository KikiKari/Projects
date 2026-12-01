#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "5d8a6a54e7983273ddcc9eb2da22d75b8d6a4b5d68d4591e6387f7aca0cf0ee5", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "powershell"}
# test_node3.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
# auch in: OpenClaw@gateway2:scripts/test_node3.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Test Node 3 Connection
$env:OPENCLAW_ALLOW_INSECURE_PRIVATE_WS = "1"
Write-Host "Starting node connection test..."
$proc = Start-Process -FilePath "/usr/local/bin/openclaw" -ArgumentList "node", "run", "--host", "152.53.145.65", "--port", "18789" -NoNewWindow -PassThru -RedirectStandardError "stderr.log" -RedirectStandardOutput "stdout.log"
$proc | Wait-Process -Timeout 15
if ($proc.ExitCode -eq $null) {
    $proc | Stop-Process -Force
    Write-Host "Process timed out and was terminated"
    exit 1
} else {
    Get-Content "stdout.log" -ErrorAction SilentlyContinue
    Get-Content "stderr.log" -ErrorAction SilentlyContinue
    Remove-Item "stdout.log", "stderr.log" -ErrorAction SilentlyContinue
    Write-Host "Exit code: $($proc.ExitCode)"
    exit $proc.ExitCode
}
