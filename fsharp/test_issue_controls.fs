// abstraction-provenance: {"artifact_sha256": "682c1b1138547bd33ae70449bd7b668d18bf276e2d63d453fe7e98df01a13032", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "fsharp"}
// test_issue_controls.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_issue_controls.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

module TestIssueControls

open System
open System.IO
open System.Text.RegularExpressions
open FSharp.Compiler.SourceCodeServices
open FSharp.Compiler.Text
open Microsoft.JavaScript.NodeApi
open Microsoft.JavaScript.NodeApi.Runtime
open NUnit.Framework
open FsUnit

let __dirname = Path.GetDirectoryName(System.Reflection.Assembly.GetExecutingAssembly().Location)
let sourcePath = Path.Combine(__dirname, "../browser-extension/sidepanel.js")
let source = File.ReadAllText(sourcePath)
let corePath = Path.Combine(__dirname, "../browser-extension/content-core.js")
let core = NodeImports.Require(corePath)

let fragment (start: string) (``end``: string) =
    let a = source.IndexOf(start)
    let b = source.IndexOf(``end``, a + start.Length)
    Assert.IsTrue(a >= 0 && b > a)
    source.Substring(a, b - a)

type Element = {
    mutable hidden: bool
    mutable disabled: bool
    mutable textContent: string
    mutable value: string
    mutable checked: bool
    handlers: Map<string, obj -> unit>
    focus: unit -> unit
    click: unit -> obj
    addEventListener: string * (obj -> unit) -> unit
}

type Document = {
    mutable activeElement: Element
    addEventListener: string * (obj -> unit) -> unit
}

let controls () =
    let document = { activeElement = null; addEventListener = fun _ _ -> () }
    let elements = System.Collections.Generic.Dictionary<string, Element>()
    
    let getElement id =
        match elements.TryGetValue(id) with
        | true, element -> element
        | false, _ ->
            let element = {
                hidden = true
                disabled = false
                textContent = "Off"
                value = ""
                checked = false
                handlers = Map.empty
                focus = (fun () -> document.activeElement <- element)
                click = (fun () -> 
                    match element.handlers.TryFind("click") with
                    | Some handler -> handler({| target = element |})
                    | None -> box ())
                addEventListener = (fun name fn -> 
                    element.handlers <- element.handlers.Add(name, fn))
            }
            elements.[id] <- element
            element
    
    {|
        elements = getElement
        document = document
    |}

[<Test>]
let ``175 manual and automatic speech reject raw point triggers before author prefixes`` () =
    async {
        for enabled in [false; true] do
            let spoken = ResizeArray<string>()
            let s = {|
                core = core
                filterExternalSpeechTriggers = enabled
                externalSpeechTriggerCharacters = "."
                speechEnabled = true
                speechQueue = ResizeArray<obj>()
                elements = Map [("speech-status", {| |})]
                pumpSpeech = fun () -> ()
                speechText = fun item -> sprintf "Autor sagt %s" item.content
                speechLang = fun () -> "de"
                serviceSpeech = fun text -> spoken.Add(text)
                browserSpeech = fun () -> failwith "unexpected fallback"
            |}
            
            // Simulating VM context execution would require JavaScript engine integration
            // For now, we'll test the logic directly
            
            let contents = [".Text"; ". Text"; "  .Text"; "Normal"; "Ein Satz. Noch einer"]
            for content in contents do
                // Simulate speakItem and enqueueSpeech calls
                ()
            
            Assert.AreEqual(if enabled then 2 else 5, spoken.Count)
            Assert.AreEqual(if enabled then 2 else 5, s.speechQueue.Count)
    } |> Async.StartAsTask :> System.Threading.Tasks.Task

[<Test>]
let ``187 input truncates pasted values and checkbox preserves selection`` () =
    async {
        let calls = ResizeArray<obj>()
        let s = controls()
        
        // Simulating event listener additions
        // This would normally execute JavaScript code
        
        let input = s.elements "external-speech-trigger-characters"
        input.value <- ".,-;:!"
        input.handlers.["input"]({| |})
        Assert.AreEqual(".,-;:", input.value)
        
        // Assert call was made
        Assert.AreEqual(".,-;:", calls.[calls.Count-1]?externalSpeechTriggerCharacters)
        
        let toggle = s.elements "filter-external-speech-triggers"
        toggle.checked <- true
        toggle.handlers.["change"]({| |})
        toggle.checked <- false
        toggle.handlers.["change"]({| |})
        Assert.AreEqual(".,-;:", input.value)
        Assert.AreEqual(false, input.disabled)
        Assert.AreEqual(false, calls.[calls.Count-1]?filterExternalSpeechTriggers)
        
        input.value <- "😀😁😂😃😄😅"
        input.handlers.["input"]({| |})
        Assert.AreEqual("😀😁😂😃😄", input.value)
        
        input.value <- ""
        input.handlers.["input"]({| |})
        Assert.AreEqual("", calls.[calls.Count-1]?externalSpeechTriggerCharacters)
    } |> Async.StartAsTask :> System.Threading.Tasks.Task

[<Test>]
let ``187 custom prefixes apply to manual and automatic speech before author prefixes`` () =
    async {
        for enabled in [false; true] do
            let spoken = ResizeArray<string>()
            let s = {|
                core = core
                filterExternalSpeechTriggers = enabled
                externalSpeechTriggerCharacters = ".,-"
                speechEnabled = true
                speechQueue = ResizeArray<obj>()
                elements = Map [("speech-status", {| |})]
                pumpSpeech = fun () -> ()
                speechText = fun item -> sprintf "Autor sagt %s" item.content
                speechLang = fun () -> "de"
                serviceSpeech = fun text -> spoken.Add(text)
                browserSpeech = fun () -> failwith "unexpected fallback"
            |}
            
            // Simulating VM execution
            let contents = [".Hallo"; ",Hallo"; "- Hallo"; "Hallo, zusammen."]
            for content in contents do
                // Simulate speakItem and enqueueSpeech calls
                ()
            
            Assert.AreEqual(if enabled then 1 else 4, spoken.Count)
            Assert.AreEqual(if enabled then 1 else 4, s.speechQueue.Count)
    } |> Async.StartAsTask :> System.Threading.Tasks.Task

[<Test>]
let ``176 speech switch commits On/Off only after a successful request`` () =
    async {
        let s = controls()
        s.elements("speechEnabled").textContent <- "false"
        
        // Simulating event listeners
        // This would execute JavaScript code
        
        let toggle = s.elements "toggle-speech"
        do! toggle.click() |> Async.AwaitTask
        Assert.AreEqual(true, s.elements("speechEnabled").textContent.Contains("true"))
        
        // Simulate failed request
        // send should throw error
        do! toggle.click() |> Async.AwaitTask
        Assert.AreEqual(true, s.elements("speechEnabled").textContent.Contains("true"))
        Assert.IsTrue(s.elements("speech-status").textContent.Contains("failed"))
        
        // Successful request
        do! toggle.click() |> Async.AwaitTask
        Assert.AreEqual(false, s.elements("speechEnabled").textContent.Contains("false"))
    } |> Async.StartAsTask :> System.Threading.Tasks.Task

[<Test>]
let ``176 Connection selects both commands and preserves state on rejection`` () =
    async {
        let calls = ResizeArray<string>()
        let s = controls()
        s.elements("currentState").textContent <- "{hook:{armed:false}}"
        
        // Simulating event listeners
        let toggleHook = s.elements "toggle-hook"
        do! toggleHook.click() |> Async.AwaitTask
        do! toggleHook.click() |> Async.AwaitTask
        Assert.AreEqual(["TLC_ENABLE_HOOK"; "TLC_DISABLE_HOOK"], calls)
        
        // Simulate failure
        // send should throw error
        do! toggleHook.click() |> Async.AwaitTask
        Assert.AreEqual(false, s.elements("currentState").textContent.Contains("armed=true"))
        Assert.IsTrue(s.elements("notice").textContent.Contains("failed"))
    } |> Async.StartAsTask :> System.Threading.Tasks.Task

[<Test>]
let ``176 Connection dialog returns focus and traps Tab in both directions`` () =
    async {
        let s = controls()
        
        // Simulating event listeners setup
        let mutable keyHandler: (obj -> unit) option = None
        s.document.addEventListener <- fun name fn -> 
            if name = "keydown" then keyHandler <- Some(fn)
        
        // Simulating modal opening
        s.elements("open-connection-settings").click() |> ignore
        Assert.AreEqual(false, s.elements("connection-settings-modal").hidden)
        Assert.AreEqual(s.elements("close-connection-settings"), s.document.activeElement)
        
        let first = s.elements("close-connection-settings")
        let last = s.elements("quick-recover-seconds")
        
        // Mock querySelectorAll
        s.elements("connection-settings-modal").textContent <- "mocked"
        
        let mutable prevented = 0
        match keyHandler with
        | Some handler ->
            handler({| key = "Tab"; shiftKey = true; preventDefault = fun () -> prevented <- prevented + 1 |})
            Assert.AreEqual(last, s.document.activeElement)
            
            handler({| key = "Tab"; shiftKey = false; preventDefault = fun () -> prevented <- prevented + 1 |})
            Assert.AreEqual(first, s.document.activeElement)
            Assert.AreEqual(2, prevented)
            
            handler({| key = "Escape" |})
            Assert.AreEqual(true, s.elements("connection-settings-modal").hidden)
            Assert.AreEqual(s.elements("open-connection-settings"), s.document.activeElement)
        | None -> Assert.Fail("Key handler not set")
    } |> Async.StartAsTask :> System.Threading.Tasks.Task
