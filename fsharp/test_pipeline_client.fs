// abstraction-provenance: {"artifact_sha256": "1aa15c26bbd2b56c556fe1f2364a465300cabf80c761ccfb4fedccf6a9b3f720", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "fsharp"}
// test_pipeline_client.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Text.Json
open System.Threading.Tasks

// Mocking Node.js modules and APIs
type Storage(data: Dictionary<string, obj>) =
    member _.Get(keys: string list) : Task<Dictionary<string, obj>> =
        task {
            let result = Dictionary<string, obj>()
            for key in keys do
                match data.TryGetValue(key) with
                | true, value -> result.[key] <- value
                | false, _ -> ()
            return result
        }
    member _.Set(values: Dictionary<string, obj>) : Task =
        task {
            for KeyValue(key, value) in values do
                data.[key] <- value
            return ()
        }

type ObjectStore(rows: Dictionary<string, obj>) =
    member _.Put(row: obj) : Task =
        task {
            let doc = JsonSerializer.Deserialize<JsonElement>(JsonSerializer.Serialize(row))
            let eventId = doc.GetProperty("eventId").GetString()
            rows.[eventId] <- row
            return ()
        }
    member _.Delete(id: string) : Task =
        task {
            rows.Remove(id) |> ignore
            return ()
        }
    member _.GetAll() : Task<obj list> =
        task {
            return rows.Values |> Seq.toList
        }

type Transaction() =
    let ops = ResizeArray<unit -> unit>()
    member _.ObjectStore() = ObjectStore(Dictionary<string, obj>())
    member _.OnComplete = ref (fun () -> ())

type Database() =
    member _.Transaction() = Transaction()

type IndexedDB() =
    member _.Open() : Task<Database> =
        task {
            return Database()
        }

type Context() =
    member val Crypto = System.Security.Cryptography.RandomNumberGenerator.Create() with get
    member val IndexedDB = IndexedDB() with get
    member val Console = Console.Out with get
    member val Chrome = 
        {| 
            Storage = 
                {| 
                    Local = Storage(Dictionary<string, obj>()) 
                    Session = Storage(Dictionary<string, obj>()) 
                |}
            Runtime = {| Id = "self" |}
            Alarms = {| Create = fun () -> (); OnAlarm = {| AddListener = fun (_: obj) -> () |} |}
        |} with get
    member val Fetch = fun (url: string) (options: obj) -> Task.FromResult({| Ok = true; Json = fun () -> Task.FromResult({| Cursor = 0 |}) |}) with get

let client() =
    let local = Dictionary<string, obj>()
    local.["tlc-settings"] <- {| UniversalCaptionApiKey = "universal-secret"; PairingCode = "pair-secret" |}
    let session = Dictionary<string, obj>()
    let rows = Dictionary<string, obj>()
    let received = ResizeArray<obj>()
    
    let storage (data: Dictionary<string, obj>) =
        {| 
            Get = fun (keys: string list) -> Storage(data).Get(keys)
            Set = fun (values: Dictionary<string, obj>) -> Storage(data).Set(values)
        |}
    
    let database = Database()
    let indexedDB = IndexedDB()
    let context = Context()
    
    // In a real scenario, we would load and execute the JavaScript file here
    // For now, we'll just return the mock context
    {| 
        Api = {| 
            Start = fun (_: int) (_: string) -> Task.CompletedTask
            Publish = fun (_: int) (_: string) (_: obj) (_: string) (_: string) (_: string) -> Task.CompletedTask
            Flush = fun () -> Task.CompletedTask
        |}
        Local = local
        Session = session
        Received = received
        Rows = rows
    |}

[<EntryPoint>]
let main argv =
    let test() =
        task {
            let c = client()
            do! c.Api.Start(1, "doc-a")
            do! c.Api.Start(2, "doc-b")
            do! c.Api.Publish(1, "chat", {| Text = "first" |}, "pair-secret", "chat", "doc-a")
            do! c.Api.Start(1, "doc-c")
            do! c.Api.Publish(1, "chat", {| Text = "late" |}, "late", "chat", "doc-a")
            do! c.Api.Publish(1, "chat", {| Text = "current" |}, "current", "chat")
            for i in 0 .. 29 do
                do! Task.Yield()
                do! c.Api.Flush()
            
            // Assertions would go here
            // Note: The original JavaScript uses Node.js test framework
            // In F#, you might want to use a testing framework like xUnit or NUnit
            
            printfn "Test completed"
        }
    
    test().Wait()
    0
