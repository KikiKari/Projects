// abstraction-provenance: {"artifact_sha256": "7c9229bb3a159656f577e0d5c80d38598ac6dfde737a3dce868fbdeaad8fb584", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "fsharp"}
// test_sidepanel_player_guard.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text.RegularExpressions
open Microsoft.JavaScript.NodeApi
open Microsoft.JavaScript.NodeApi.Runtime

let source = File.ReadAllText(Path.Combine(__SOURCE_DIRECTORY__, "../browser-extension/sidepanel.js"))
let start = source.IndexOf("  async function refreshPlayer()")
let endPos = source.IndexOf("  function setButtonBusy", start)
if start < 0 || endPos <= start then
    failwith "Function boundaries not found"

let main() =
    async {
        let mutable reply = None
        let mutable calls = 0
        let rendered = ResizeArray<obj>()
        
        // Create JavaScript context
        use runtime = NodejsRuntime.Create()
        use env = runtime.CreateEnvironment()
        
        // Create context object with required properties and functions
        let contextObj = JSObject.Create()
        contextObj.["activeTabId"] <- JSValue.From(1)
        contextObj.["activeIsTikTok"] <- JSValue.From(true)
        contextObj.["playerContextGeneration"] <- JSValue.From(0)
        
        contextObj.["send"] <- JSValue.From(Func<unit, JSValue>(fun () ->
            calls <- calls + 1
            let promise = JSPromise.Create(fun resolve _ ->
                reply <- Some resolve
                JSValue.Undefined
            )
            JSValue.From(promise)
        ))
        
        contextObj.["renderPlayer"] <- JSValue.From(Action<JSValue>(fun state ->
            rendered.Add(state)
        ))
        
        // Execute the JavaScript code in context
        let script = source.Substring(start, endPos - start)
        let scriptObj = JSValue.From(script)
        env.RunScript(scriptObj, "<sidepanel>", contextObj)
        
        // Get reference to refreshPlayer function
        let refreshPlayer = contextObj.["refreshPlayer"].AsFunction()
        
        let pending = refreshPlayer.InvokeAsync([||])
        contextObj.["activeTabId"] <- JSValue.From(2)
        match reply with
        | Some r -> r.Invoke(JSValue.From("""{"response": {"playerState": {"playing": true}}}""")) |> ignore
        | None -> ()
        
        do! pending
        
        if rendered.Count <> 0 then
            failwith "Old tab response must be ignored"
            
        contextObj.["activeIsTikTok"] <- JSValue.From(false)
        
        let! _ = refreshPlayer.InvokeAsync([||])
        
        if calls <> 1 then
            failwith "Non-TikTok tabs must not be polled"
            
        contextObj.["activeIsTikTok"] <- JSValue.From(true)
        
        let pending2 = refreshPlayer.InvokeAsync([||])
        match reply with
        | Some r -> r.Invoke(JSValue.From("""{"response": {"playerState": {"playing": true}}}""")) |> ignore
        | None -> ()
        
        do! pending2
        
        if rendered.Count <> 1 then
            failwith "Current tab response must render"
            
        let pending3 = refreshPlayer.InvokeAsync([||])
        contextObj.["activeTabId"] <- JSValue.From(3)
        contextObj.["playerContextGeneration"] <- JSValue.From(contextObj.["playerContextGeneration"].AsInt32() + 1)
        contextObj.["activeTabId"] <- JSValue.From(2)
        contextObj.["playerContextGeneration"] <- JSValue.From(contextObj.["playerContextGeneration"].AsInt32() + 1)
        
        match reply with
        | Some r -> r.Invoke(JSValue.From("""{"response": {"playerState": {"playing": false}}}""")) |> ignore
        | None -> ()
        
        do! pending3
        
        if rendered.Count <> 1 then
            failwith "Returning to the same tab must not revive an old response"
            
        if not (Regex.IsMatch(source, @"async function refresh\(\)\s*\{\s*playerContextGeneration\+\+;")) then
            failwith "Context invalidation must precede asynchronous tab lookup"
            
        printfn "PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered"
    }

try
    main()
    |> Async.RunSynchronously
with
    ex -> 
        eprintfn "%s" ex.Message
        exit 1
