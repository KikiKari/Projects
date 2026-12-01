// abstraction-provenance: {"artifact_sha256": "df0b0f58127398bd29639683e027d0bcbab1248e3e4151e505462a25f10a2e51", "source_sha256": "52b3516148b12072bbff77599a6faac284607fbc005a73f93c2b7f4f349cf6f1", "target_language": "fsharp"}
// test_multinode_fallback.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/test_multinode_fallback.py
// auch in: OpenClaw@gateway2:scripts/test_multinode_fallback.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

// Testet Multi-Node Fallback-Logik des db-maintainer
// Simuliert: Worker-Node nicht erreichbar → Fallback auf lokal

open System
open System.Diagnostics
open System.IO

let WORKSPACE = "/home/openclaw/.openclaw/workspace"

let checkNodeReachable (nodeId: string) : bool =
    // Prüft ob Node erreichbar ist
    try
        let psi = ProcessStartInfo("openclaw", "nodes status")
        psi.UseShellExecute <- false
        psi.RedirectStandardOutput <- true
        psi.RedirectStandardError <- true
        let proc = Process.Start(psi)
        let finished = proc.WaitForExit(10000) // 10 Sekunden Timeout
        if not finished then
            proc.Kill()
            false
        else
            let output = proc.StandardOutput.ReadToEnd()
            output.Contains(nodeId) && output.Contains("connected")
    with _ ->
        false

let spawnOnNode (nodeId: string) (task: string) : bool =
    // Versucht Task auf Node auszuführen
    printfn $"Versuche Task auf Node {nodeId} zu starten..."
    try
        let psi = ProcessStartInfo("echo", $"Spawned on {nodeId}: {task}")
        psi.UseShellExecute <- false
        psi.RedirectStandardOutput <- true
        let proc = Process.Start(psi)
        let finished = proc.WaitForExit(5000) // 5 Sekunden Timeout
        if not finished then
            proc.Kill()
            printfn $"❌ Node {nodeId} nicht erreichbar: Timeout"
            false
        else
            printfn $"✅ Erfolgreich delegiert an {nodeId}"
            true
    with ex ->
        printfn $"❌ Node {nodeId} nicht erreichbar: {ex.Message}"
        false

let executeLocally (task: string) : bool =
    // Führt Task lokal aus (Fallback)
    printfn "🔄 Fallback: Führe Task lokal aus..."
    try
        if task = "db_maintainer" then
            let scriptPath = Path.Combine(WORKSPACE, "skills", "db-maintainer", "scripts", "db_maintainer.py")
            let psi = ProcessStartInfo("python3", scriptPath)
            psi.UseShellExecute <- false
            psi.RedirectStandardOutput <- true
            psi.RedirectStandardError <- true
            let proc = Process.Start(psi)
            let finished = proc.WaitForExit(60000) // 60 Sekunden Timeout
            if not finished then
                proc.Kill()
                printfn "❌ Fehler: Timeout bei lokaler Ausführung"
                false
            elif proc.ExitCode = 0 then
                printfn "✅ Lokale Ausführung erfolgreich"
                true
            else
                let error = proc.StandardError.ReadToEnd()
                let errorMsg = if error.Length > 200 then error.Substring(0, 200) else error
                printfn $"❌ Fehler: {errorMsg}"
                false
        else
            printfn $"❌ Unbekannter Task: {task}"
            false
    with ex ->
        printfn $"❌ Lokale Ausführung fehlgeschlagen: {ex.Message}"
        false

let main () : int =
    printfn "%s" (String.replicate 60 "=")
    printfn "MULTI-NODE FALLBACK TEST"
    printfn "%s" (String.replicate 60 "=")
    printfn ""
    
    // Konfiguration
    let primaryNode = "v2202603104722445775" // Node 2
    let task = "db_maintainer"
    
    printfn $"Primärer Node: {primaryNode}"
    printfn $"Task: {task}"
    printfn ""
    
    // 1. Prüfe Node-Erreichbarkeit
    printfn "--- 1. Prüfe Node-Erreichbarkeit ---"
    if checkNodeReachable primaryNode then
        printfn $"✅ Node {primaryNode} ist erreichbar"
        
        // 2. Versuche Delegation
        printfn "\n--- 2. Versuche Delegation ---"
        if spawnOnNode primaryNode task then
            printfn "\n✅ MULTI-NODE: Task erfolgreich delegiert"
            0
        else
            printfn "\n⚠️ Delegation fehlgeschlagen, aktiviere Fallback..."
            // Fortfahren mit Fallback
            ()
    else
        printfn $"❌ Node {primaryNode} nicht erreichbar"
        printfn "🔄 Fallback wird aktiviert..."
    
    // 3. Lokale Ausführung (Fallback)
    printfn "\n--- 3. Lokale Ausführung (Fallback) ---"
    if executeLocally task then
        printfn "\n✅ FALLBACK: Task lokal erfolgreich ausgeführt"
        0
    else
        printfn "\n❌ FEHLER: Weder Delegation noch Fallback erfolgreich"
        1

[<EntryPoint>]
let entryPoint args =
    main ()
