// abstraction-provenance: {"artifact_sha256": "7e07c619904d6b7918bee8e38a98d6fd7d194c85eeb6c0b1646799f27d0e6251", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "fsharp"}
// test_android_recovery.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

module TestAndroidRecovery

open System.Diagnostics
open System.IO
open Xunit

let sourceDir = __SOURCE_DIRECTORY__
let testFile = Path.Combine(sourceDir, "test_android_recovery.cjs")

let runNodeTest (testName: string) =
    let psi = ProcessStartInfo("node")
    psi.ArgumentList.Add("--test")
    psi.ArgumentList.Add("--test-name-pattern")
    psi.ArgumentList.Add(testName)
    psi.ArgumentList.Add(testFile)
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    psi.UseShellExecute <- false
    use p = Process.Start(psi)
    let stdout = p.StandardOutput.ReadToEnd()
    let stderr = p.StandardError.ReadToEnd()
    p.WaitForExit()
    if p.ExitCode <> 0 then
        failwithf "Test '%s' failed.\nSTDOUT:\n%s\nSTDERR:\n%s" testName stdout stderr

[<Fact>]
let ``player recovery waits configured interval once and never touches navigation`` () =
    runNodeTest "player recovery waits configured interval once and never touches navigation"

[<Fact>]
let ``user pause and VLC cancel pending recovery`` () =
    runNodeTest "user pause and VLC cancel pending recovery"

[<Fact>]
let ``media progress cancels attempt without replacing media`` () =
    runNodeTest "media progress cancels attempt without replacing media"

[<Fact>]
let ``caption websocket activity expires independently from menu`` () =
    runNodeTest "caption websocket activity expires independently from menu"

[<Fact>]
let ``Android uses byte-identical browser controller and protocol parser`` () =
    runNodeTest "Android uses byte-identical browser controller and protocol parser"

[<Fact>]
let ``iOS WebKit bridge receives correlated recovery observations`` () =
    runNodeTest "iOS WebKit bridge receives correlated recovery observations"

[<Fact>]
let ``iOS and Android inject identical recovery implementations`` () =
    runNodeTest "iOS and Android inject identical recovery implementations"

[<Fact>]
let ``Connection off stops Companion chat delivery, on resumes without touching player`` () =
    runNodeTest "Connection off stops Companion chat delivery, on resumes without touching player"
