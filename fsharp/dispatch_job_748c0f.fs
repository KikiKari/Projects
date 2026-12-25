// abstraction-provenance: {"artifact_sha256": "c46aba891169dc09e592209888fc25a163058d31412339b6451fb50b31cea094", "source_sha256": "748c0fc07a58caf07d4983d358cf0e1ce57c4e180b87ae617d598f53c61efcec", "target_language": "fsharp"}
// dispatch_job.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/multi-nodes-utils/scripts/dispatch_job.py
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

namespace JobDispatcher

open System
open System.Diagnostics
open System.IO
open System.Text.Json
open System.Text.Json.Serialization

module internal JsonOptions =
    let private defaultOptions = JsonSerializerOptions()
    defaultOptions.PropertyNameCaseInsensitive <- true
    defaultOptions

type NodeConfig = {
    [<JsonPropertyName("always_available")>]
    AlwaysAvailable: bool
    [<JsonPropertyName("capacity")>]
    Capacity: string
    [<JsonPropertyName("priority")>]
    Priority: int
    [<JsonPropertyName("description")>]
    Description: string
    [<JsonPropertyName("device")>]
    Device: string option
}

type NodeAliases = Set<string>

module NodeData =
    let nodes = 
        Map [
            ("node1", { AlwaysAvailable = true; Capacity = "medium"; Priority = 3; Description = "Gateway"; Device = None })
            ("node2", { AlwaysAvailable = false; Capacity = "high"; Priority = 1; Description = "ARM Server"; Device = Some "ARM Server" })
            ("node3", { AlwaysAvailable = false; Capacity = "medium"; Priority = 4; Description = "AMD Server"; Device = Some "AMD Server" })
            ("node4", { AlwaysAvailable = false; Capacity = "low"; Priority = 5; Description = "Redmi Note 11S"; Device = Some "Redmi Note 11S" })
            ("node5", { AlwaysAvailable = false; Capacity = "high"; Priority = 2; Description = "Lenovo"; Device = Some "Lenovo" })
            ("node6", { AlwaysAvailable = false; Capacity = ""; Priority = 0; Description = "Lenovo (Docker)"; Device = Some "Lenovo (Docker)" })
        ]

    let nodeAliases = 
        Map [
            ("node2", Set ["openclaw-node2"; "arm64-node"; "v2202604104722449961"; "v2202604104722449961.taild25fea.ts.net"; "100.82.198.122"])
            ("node3", Set ["openclaw-node3"; "openclaw-node3.taild25fea.ts.net"; "100.73.154.125"])
            ("node4", Set ["openclaw-node4"; "redmi-note-11s"; "redmi-note-11s.taild25fea.ts.net"; "100.94.134.39"])
            ("node5", Set ["openclaw-node5"; "windows node (lenovo-7)"])
            ("node6", Set ["openclaw-node6"])
        ]

    let allNodes = Set.ofSeq (Seq.map fst nodes)

type NodeStatus = Map<string, bool>

module NodeStatus =
    let fetchNodeStatus () : NodeStatus option =
        try
            let psi = ProcessStartInfo()
            psi.FileName <- "openclaw"
            psi.ArgumentList.Add("nodes")
            psi.ArgumentList.Add("status")
            psi.ArgumentList.Add("--json")
            psi.RedirectStandardOutput <- true
            psi.UseShellExecute <- false
            psi.CreateNoWindow <- true

            use proc = Process.Start(psi)
            proc.WaitForExit(10000) |> ignore

            if proc.ExitCode <> 0 then
                None
            else
                let output = proc.StandardOutput.ReadToEnd()
                let doc = JsonDocument.Parse(output)
                let root = doc.RootElement

                if root.TryGetProperty("nodes", &JsonElement()) && root.GetProperty("nodes").ValueKind = JsonValueKind.Array then
                    let mutable states = Map.empty<string, bool>
                    for node in NodeData.allNodes do
                        states <- Map.add node false states

                    let nodesArray = root.GetProperty("nodes")
                    for item in nodesArray do
                        if item.ValueKind <> JsonValueKind.Object then
                            continue

                        let mutable names = Set.empty<string>
                        for key in [|"displayName"; "nodeId"; "remoteIp"|] do
                            if item.TryGetProperty(key, &JsonElement()) then
                                let value = item.GetProperty(key).GetString() |> Option.ofObj
                                match value with
                                | Some s -> names <- names.Add(s.ToLowerInvariant())
                                | None -> ()

                        for node, aliases in NodeData.nodeAliases do
                            if not (names.IsEmpty || aliases.IsEmpty) && 
                               Set.intersect names aliases |> Set.isEmpty |> not &&
                               item.TryGetProperty("connected", &JsonElement()) && 
                               item.GetProperty("connected").GetBoolean() then
                                states <- Map.add node true states

                    // node1 is always considered available if the status request succeeded
                    states <- Map.add "node1" true states
                    Some states
                else
                    None
        with
        | :? IOException | :? InvalidOperationException | :? JsonException | :? TimeoutException -> None
        | _ -> None

type JobDispatcher() =
    static member JobWeightBytes (scriptPath: FileInfo) (targetLangsCount: int) : int =
        scriptPath.Length * targetLangsCount

    member this.GetJobWeight (scriptPath: FileInfo) ?(targetLangsCount = 1) : string =
        if not (scriptPath.Exists) then
            "medium"
        else
            let totalWork = JobDispatcher.JobWeightBytes scriptPath targetLangsCount
            if totalWork > 50000 then
                "heavy"
            elif totalWork > 10000 then
                "medium"
            else
                "light"

    member this.SelectNode (jobWeight: string) : string option =
        let preferred =
            match jobWeight with
            | "heavy" -> ["node1"; "node2"; "node5"; "node6"]
            | "medium" -> ["node1"; "node2"; "node3"; "node6"]
            | "light" -> ["node2"; "node1"; "node3"; "node4"]
            | _ -> raise (ArgumentOutOfRangeException(nameof jobWeight, $"Unknown job weight: {jobWeight}"))

        let states = NodeStatus.fetchNodeStatus()
        for node in preferred do
            if states.IsSome && states.Value.ContainsKey(node) && states.Value.[node] then
                return Some node
        None

    member this.CheckNodeAvailable (nodeId: string) : bool =
        let states = NodeStatus.fetchNodeStatus()
        states.IsSome && states.Value.ContainsKey(nodeId) && states.Value.[nodeId]

    member this.Dispatch (jobScript: FileInfo) ?(targetLangs = ["perl5"]) ?(sourceText: string option) ?(sourceLanguage: string option) : Map<string, obj> =
        let weight = this.GetJobWeight jobScript targetLangs.Length
        let selectedNode = this.SelectNode weight

        let translationJobs =
            targetLangs
            |> List.map (fun language ->
                let job = Map [
                    ("job_id", Guid.NewGuid().ToString())
                    ("source", jobScript.FullName)
                    ("target_language", language)
                    ("selected_node", selectedNode |> Option.defaultValue "")
                ]
                match sourceText with
                | Some text -> Map.add "source_text" text job
                | None -> job
                |> fun job ->
                    match sourceLanguage with
                    | Some lang -> Map.add "source_language" lang job
                    | None -> job
            )

        Map [
            ("job", jobScript.FullName)
            ("weight", weight)
            ("selected_node", selectedNode |> Option.defaultValue "")
            ("target_langs", targetLangs)
            ("translation_jobs", translationJobs :> obj)
            ("status", if selectedNode.IsSome then "selected" else "unavailable")
        ]

module ExecuteTranslation =
    let executeTranslation (job: Map<string, obj>) (transport: Map<string, obj> -> Map<string, obj>) : string =
        let selectedNode = job.["selected_node"] :?> string
        if String.IsNullOrEmpty(selectedNode) || transport = null then
            raise (RuntimeIOException("no verified node or authorized translation transport"))

        let response = transport job

        if response.GetType() <> typeof<Map<string, obj>> then
            raise (InvalidCastException("invalid transport response"))

        let jobKeys = ["job_id"; "selected_node"; "target_language"]
        for key in jobKeys do
            let jobValue = job.[key]
            let responseValue = response.[key]
            if jobValue <> responseValue then
                raise (InvalidCastException("transport response does not match job"))

        let code = response.["code"] :?> string
        let status = response.["status"] :?> string

        if status <> "ok" || String.IsNullOrEmpty(code.Trim()) then
            raise (InvalidCastException("translation did not complete with code"))

        code

module Abstraction =
    let dispatchAbstractionJob (jobScript: FileInfo) (targetLangs: string list) : Map<string, obj> =
        let dispatcher = JobDispatcher()
        dispatcher.Dispatch jobScript targetLangs

[<EntryPoint>]
let main argv =
    let parser = new ArgumentParser()
    parser.Description <- "Dispatch job to optimal node"

    let! jobArg = parser.AddArgument("job", "Path to job script", isRequired = true)
    let! langsArg = parser.AddOption("--langs", "-l", "Comma-separated target languages", defaultValue = "perl5")
    let! weightArg = parser.AddOption("--weight", "-w", "Force job weight", choices = ["light"; "medium"; "heavy"])
    let! executeArg = parser.AddSwitch("--execute", "-x", "Actually execute on selected node")

    try
        let args = parser.Parse argv

        let jobPath = FileInfo(args.[jobArg].ToString())
        if not jobPath.Exists then
            Console.Error.WriteLine($"❌ Job not found: {jobPath.FullName}")
            return 1

        let dispatcher = JobDispatcher()
        let targetLangs = args.[langsArg].ToString().Split(',') |> Array.toList

        let weight =
            match args.[weightArg] with
            | null -> dispatcher.GetJobWeight jobPath targetLangs.Length
            | w -> w.ToString()

        let selectedNode = dispatcher.SelectNode weight

        Console.WriteLine("📦 Job Dispatch Information")
        Console.WriteLine(String.replicate 50 "=")
        Console.WriteLine($"Job: {jobPath.FullName}")
        Console.WriteLine($"Size: {jobPath.Length} bytes")
        Console.WriteLine($"Target langs: {String.Join(", ", targetLangs)}")
        Console.WriteLine($"Job weight: {weight}")
        Console.WriteLine($"Selected node: {selectedNode |> Option.defaultValue "None"}")
        Console.WriteLine(String.replicate 50 "=")

        if args.[executeArg] then
            Console.Error.WriteLine($"Translation dispatch on {selectedNode |> Option.defaultValue "none"} is not implemented.")
            return 1
        else
            Console.WriteLine($"\n💡 To execute: {Environment.GetCommandLineArgs().[0]} --job {args.[jobArg]} --execute")
            return 0
    with
    | :? ArgumentException as ex ->
        Console.Error.WriteLine($"Error: {ex.Message}")
        return 1
    | ex ->
        Console.Error.WriteLine($"Unexpected error: {ex}")
        return 1
