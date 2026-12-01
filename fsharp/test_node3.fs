// abstraction-provenance: {"artifact_sha256": "f3c8693568edfedb5bd793fd96cf509d3a086de0ab6fdb2cc5e65d8f96ef1c99", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "fsharp"}
// test_node3.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
// auch in: OpenClaw@gateway2:scripts/test_node3.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

// Test Node 3 Connection
open System
open System.Diagnostics

let runNodeConnectionTest () =
    // Set environment variable
    Environment.SetEnvironmentVariable("OPENCLAW_ALLOW_INSECURE_PRIVATE_WS", "1")
    
    printfn "Starting node connection test..."
    
    // Create process start info
    let psi = ProcessStartInfo()
    psi.FileName <- "/usr/local/bin/openclaw"
    psi.Arguments <- "node run --host 152.53.145.65 --port 18789"
    psi.UseShellExecute <- false
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    
    // Start process with timeout
    use proc = new Process()
    proc.StartInfo <- psi
    proc.Start() |> ignore
    
    // Wait for exit with timeout of 15 seconds
    let exited = proc.WaitForExit(15000)
    
    if not exited then
        proc.Kill()
        proc.WaitForExit() |> ignore
    
    // Output any captured output
    let output = proc.StandardOutput.ReadToEnd()
    let error = proc.StandardError.ReadToEnd()
    
    if not (String.IsNullOrEmpty(output)) then
        printf "%s" output
        
    if not (String.IsNullOrEmpty(error)) then
        fprintf stderr "%s" error
    
    printfn "Exit code: %d" proc.ExitCode

// Run the test
runNodeConnectionTest ()
