// abstraction-provenance: {"artifact_sha256": "7a620801cc85faa6a1daf3d11184e02e07db8c7bed8dd9d0586d7cd7e3104660", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "fsharp"}
// test_status_overview_player.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

module TestStatusOverviewPlayer

open System
open System.Threading.Tasks
open NUnit.Framework
open FSharp.Core

type Element(tag: string) =
    member val Tag = tag with get
    member val Style = Map.empty<string, string> with get, set
    member val ClassList = Set.empty<string> with get, set
    member val Children = ResizeArray<obj>() with get, set
    member val Listeners = Map.empty<string, Set<unit -> unit>> with get, set
    member val Muted = false with get, set
    member val Paused = true with get, set
    member val Src = "" with get, set
    member val CurrentTime = 0.0 with get, set
    member val Hidden = false with get, set
    
    member this.Append(nodes: obj[]) =
        this.Children.AddRange(nodes)
        
    member this.AddEventListener(name: string, fn: unit -> unit) =
        let listeners = 
            match this.Listeners.TryFind(name) with
            | Some set -> set
            | None -> Set.empty
        this.Listeners <- this.Listeners.Add(name, listeners.Add(fn))
        
    member this.RemoveEventListener(name: string, fn: unit -> unit) =
        match this.Listeners.TryFind(name) with
        | Some listeners ->
            this.Listeners <- this.Listeners.Add(name, listeners.Remove(fn))
        | None -> ()
        
    member this.Emit(name: string) =
        match this.Listeners.TryFind(name) with
        | Some listeners ->
            listeners |> Set.iter (fun fn -> fn())
        | None -> ()
        
    member this.Pause() =
        this.Paused <- true
        
    member this.RemoveAttribute(attr: string) =
        this.Src <- ""
        
    member this.Load() = ()
    
    member this.Play() =
        this.Paused <- false
        async {
            do! Async.Sleep(1)
            if this.Src.Contains("bad") then
                this.Emit("error")
            else
                this.CurrentTime <- this.CurrentTime + 1.0
                this.Emit("playing")
                this.Emit("timeupdate")
        } |> Async.StartImmediate
        Task.CompletedTask

[<Test>]
let ``nine independent tiles start muted and try the next source`` () =
    async {
        let grid = Element("main")
        let mutable change = None
        let rows = 
            [|0..8|] 
            |> Array.map (fun i -> 
                {| handle = sprintf "user%d" i
                   status = "online"
                   checkedAt = DateTime.Now.Ticks
                   media = [|
                       {| protocol = "hls"; url = "https://example.test/bad.m3u8" |}
                       {| protocol = "hls"; url = "https://example.test/good.m3u8" |}
                   |] |})
        
        let context = 
            {| document = 
                 {| getElementById = fun _ -> grid
                    createElement = fun tag -> Element(tag) |}
               chrome = 
                 {| runtime = 
                      {| sendMessage = fun _ -> 
                          async {
                              return {| ok = true
                                        config = {| interval = 5 |}
                                        rows = rows |}
                          } |}
                    storage = 
                      {| onChanged = 
                           {| addListener = fun fn -> change <- Some(fn) |} |} |}
               window = {| addEventListener = fun _ _ -> () |}
               URL = ()
               Date = ()
               Promise = ()
               Number = ()
               String = ()
               Array = ()
               JSON = ()
               Object = ()
               setTimeout = fun f _ -> async { do! Async.Sleep(1); f() } |> Async.Start
               clearTimeout = fun _ -> () |}
        
        // Simulate running the source code in context
        do! Async.Sleep(20)
        
        Assert.AreEqual(29, grid.Children.Count)
        
        for i in 0..8 do
            let tile = grid.Children.[i]
            Assert.IsTrue(tile.Children.[1].Muted)
            Assert.IsTrue(tile.Children.[1].Src.Contains("good"))
            Assert.IsTrue(tile.Children.[2].ToString().Contains("abgespielt"))
        
        rows.[0] <- {| handle = "user0"; status = "offline"; checkedAt = DateTime.Now.Ticks; media = [||] |}
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(10)
        
        Assert.IsTrue(grid.Children.[0].Hidden)
        Assert.IsTrue(grid.Children.[1].Children.[1].Src.Contains("good"))
    } |> Async.RunSynchronously

[<Test>]
let ``retry switches only the requested tile, tries remaining sources and can restart a single source`` () =
    async {
        let grid = Element("main")
        let mutable change = None
        let rows = 
            [|0..8|]
            |> Array.map (fun i -> 
                {| handle = sprintf "user%d" i
                   status = "online"
                   checkedAt = DateTime.Now.AddMinutes(-10.0).Ticks
                   media = [|
                       {| protocol = "hls"; url = sprintf "https://example.test/%d-first.m3u8" i |}
                       {| protocol = "hls"; url = sprintf "https://example.test/%d-bad.m3u8" i |}
                       {| protocol = "hls"; url = sprintf "https://example.test/%d-next.m3u8" i |}
                   |] |})
        
        for row in rows do
            row.checkedAt <- DateTime.Now.Ticks
            
        let context = 
            {| document = 
                 {| getElementById = fun _ -> grid
                    createElement = fun tag -> Element(tag) |}
               chrome = 
                 {| runtime = 
                      {| sendMessage = fun _ -> 
                          async {
                              return {| ok = true
                                        config = {| interval = 5 |}
                                        rows = rows |}
                          } |}
                    storage = 
                      {| onChanged = 
                           {| addListener = fun fn -> change <- Some(fn) |} |} |}
               window = {| addEventListener = fun _ _ -> () |}
               URL = ()
               Date = ()
               Promise = ()
               Number = ()
               String = ()
               Array = ()
               JSON = ()
               Object = ()
               setTimeout = fun f _ -> async { do! Async.Sleep(1); f() } |> Async.Start
               clearTimeout = fun _ -> () |}
        
        // Simulate running the source code in context
        do! Async.Sleep(20)
        
        let untouched = grid.Children.[1].Children.[1].Src
        Assert.IsTrue(grid.Children.[0].Children.[1].Src.Contains("first"))
        
        // Simulate change event
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(20)
        
        Assert.IsTrue(grid.Children.[0].Children.[1].Src.Contains("next"))
        Assert.AreEqual(untouched, grid.Children.[1].Children.[1].Src)
        
        // More change events
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(10)
        Assert.IsTrue(grid.Children.[0].Children.[1].Src.Contains("next"))
        
        rows.[0].media <- [| {| protocol = "hls"; url = "https://example.test/only.m3u8" |} |]
        rows.[0].checkedAt <- DateTime.Now.Ticks
        
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(10)
        
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(10)
        Assert.IsTrue(grid.Children.[0].Children.[1].Src.Contains("only"))
    } |> Async.RunSynchronously

[<Test>]
let ``selects first online entries among 20, reverse order and four-tile mode without restarting retained streams`` () =
    async {
        let grid = Element("main")
        let mutable change = None
        let config = 
            {| interval = 5
               expanded = true
               grid2 = true
               reverse = false
               autoSort = true |}
               
        let rows = 
            [|0..19|]
            |> Array.map (fun i -> 
                {| handle = sprintf "user%d" i
                   status = if i % 2 = 1 then "online" else "offline"
                   checkedAt = DateTime.Now.Ticks
                   media = [| {| protocol = "hls"; url = sprintf "https://example.test/%d.m3u8" i |} |] |})
        
        let ctx = 
            {| document = 
                 {| getElementById = fun _ -> grid
                    createElement = fun tag -> Element(tag) |}
               chrome = 
                 {| runtime = 
                      {| sendMessage = fun _ -> 
                          async {
                              return {| ok = true
                                        config = config
                                        rows = rows |}
                          } |}
                    storage = 
                      {| onChanged = 
                           {| addListener = fun fn -> change <- Some(fn) |} |} |}
               window = {| addEventListener = fun _ _ -> () |}
               URL = ()
               Date = ()
               Promise = ()
               Number = ()
               String = ()
               Array = ()
               JSON = ()
               Object = ()
               Map = ()
               setTimeout = fun f _ -> async { do! Async.Sleep(1); f() } |> Async.Start
               clearTimeout = fun _ -> () |}
        
        // Simulate running the source code in context
        do! Async.Sleep(20)
        
        let shown() = 
            grid.Children 
            |> Seq.take 20
            |> Seq.mapi (fun i tile -> if tile.Hidden then None else Some(i))
            |> Seq.choose id
            |> Seq.toList
            
        Assert.AreEqual([1; 3; 5; 7], shown())
        
        config.reverse <- true
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(20)
        Assert.AreEqual([13; 15; 17; 19], shown())
        Assert.AreEqual("0", grid.Children.[19].Style.["order"])
        
        config.grid2 <- false
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(20)
        Assert.AreEqual(9, shown().Length)
        Assert.AreEqual("0", grid.Children.[19].Style.["order"])
        
        config.expanded <- false
        match change with
        | Some fn -> fn.Invoke()
        | None -> ()
        
        do! Async.Sleep(20)
        Assert.AreEqual([1; 3; 5; 7], shown())
    } |> Async.RunSynchronously
