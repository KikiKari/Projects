// abstraction-provenance: {"artifact_sha256": "ea7d0974942bed9cdb9a97598053bef3ed3d6618f93241c9cd9d232093371ea3", "source_sha256": "7e97c2943a2a98c7793d10409722083d11d54efdb0bda40c99be12efcff72f21", "target_language": "fsharp"}
// model_phases.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/model_phases.py
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

/// Configured translation model chains for each execution phase.

module ModelPhases

open System

type NodeState = System.Collections.Generic.IDictionary<string, obj>

type CycleState = {
    Start: DateTime
    End: DateTime
    Nodes: string list
    Status: System.Collections.Generic.IDictionary<string, NodeState>
    [<System.Runtime.Serialization.OptionalField>]
    Priority: obj option
}

type State = {
    ModelCycle: CycleState option
    PendingCollection: System.Collections.Generic.IDictionary<string, obj> // 'auftraege'
    // other fields may exist in actual implementation
}

type RunPassResult = {
    Erzeugt: int
    Uebersprungen: int
    Verworfen: int
    Dateien: int
    NichtZugeordnet: int
    NodeNichtVerfuegbar: bool
    ZeitfensterAbgelaufen: bool
    Gestartet: int
}

type Job = {
    ModelPhase: string
    ModelCycle: DateTime
}

type Entry = {
    Status: string
    Job: Job option
    FailedAt: DateTime option
    FailureReason: string option
}

let PHASE_MODELS = 
    Map [
        "external", 
            [|
                "openrouter/deepseek/deepseek-v4.1-flash-1017"
                "openrouter/z-ai/glm-5.3"
                "openrouter/qwen/qwen3-coder-next"
                "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free"
                "openai/gpt-6-luna"
            |]
        "hybrid", 
            [|
                "ollama/gemma4:12b"
                "ollama/qwen3.5:9b"
                "openai/gpt-6-luna"
                "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free"
                "openrouter/auto-code"
            |]
        "local", 
            [|
                "ollama/mimo-v2.6:9b"
                "ollama/qwen3.5:9b"
                "ollama/gemma4:12b"
                "ollama/qwen3.5:4b"
                "ollama/gemma4:e4b"
            |]
    ]

let modelsForPhase (phase: string) (?override: string) =
    if not (PHASE_MODELS.ContainsKey phase) then
        raise (ArgumentException("unknown translation phase"))
    match override with
    | Some o -> [o]
    | None -> List.ofArray PHASE_MODELS.[phase]

let nextPhase (nodeState: NodeState) (cycleEnd: DateTime) (now: DateTime) =
    if now >= cycleEnd then
        None
    elif not (nodeState.ContainsKey "external_finished" && box nodeState.["external_finished"] = box true) then
        Some "external"
    elif not (nodeState.ContainsKey "hybrid_finished" && box nodeState.["hybrid_finished"] = box true) then
        Some "hybrid"
    else
        Some "local"

let finishPhase (nodeState: NodeState) (phase: string) =
    match phase with
    | "external" -> nodeState.["external_finished"] <- box true
    | "hybrid" ->
        if not (nodeState.ContainsKey "external_finished" && box nodeState.["external_finished"] = box true) then
            raise (ArgumentException("external phase has not finished"))
        nodeState.["hybrid_finished"] <- box true
    | "local" -> ()
    | _ -> raise (ArgumentException("unknown translation phase"))

let canRetryFailed (entry: obj) (phase: string) (?now: DateTime) =
    let now = defaultArg now DateTime.UtcNow
    if not (entry :? System.Collections.Generic.IDictionary<_,_>) then
        false
    else
        let entryDict = entry :?> System.Collections.Generic.IDictionary<_,_>
        if not (entryDict.ContainsKey "status" && box entryDict.["status"] = box "failed") then
            false
        else
            let jobObj = entryDict.["job"]
            if not (jobObj :? System.Collections.Generic.IDictionary<_,_>) then
                false
            else
                let job = jobObj :?> System.Collections.Generic.IDictionary<_,_>
                let old = 
                    if job.ContainsKey "model_phase" then 
                        box job.["model_phase"] :?> string 
                    else 
                        ""
                let retryableCapacity = 
                    entryDict.ContainsKey "failure_reason" && 
                    box entryDict.["failure_reason"] = box "worker_capacity"
                let failedAtObj = 
                    if entryDict.ContainsKey "failed_at" then entryDict.["failed_at"] else null
                let failedAt =
                    match failedAtObj with
                    | :? DateTime as dt -> Some dt
                    | :? int64 as ticks -> Some (DateTime(ticks))
                    | :? float as secs when Double.IsNaN secs = false && Double.IsInfinity secs = false -> 
                        Some (DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(secs))
                    | _ -> None
                match (old, phase) with
                | ("external", "hybrid") | ("hybrid", "local") -> true
                | _ when old = phase && (phase = "local" || retryableCapacity) ->
                    match failedAt with
                    | Some dt -> (now - dt).TotalSeconds >= 300.0
                    | None -> false
                | _ -> false

let runGatewayCycle 
    (state: State) 
    (nodes: string list) 
    (localNodes: string list) 
    (runPass: string -> string -> DateTime -> RunPassResult) 
    (save: State -> unit)
    (?clock: unit -> DateTime)
    (?sleep: TimeSpan -> unit)
    (?duration: TimeSpan)
    (?pendingCollection: string)
    (?priority: obj) =
    let clock = defaultArg clock DateTime.UtcNow
    let sleep = defaultArg sleep (fun ts -> System.Threading.Thread.Sleep ts)
    let duration = defaultArg duration (TimeSpan.FromHours 6.0)
    let pendingCollection = defaultArg pendingCollection "auftraege"

    if duration.TotalSeconds <= 0.0 then
        raise (ArgumentException("cycle duration must be positive"))

    let now = clock()
    let mutable cycle = 
        match state.ModelCycle with
        | Some c when now < c.End -> c
        | _ -> 
            let newCycle = {
                Start = now
                End = now + duration
                Nodes = nodes |> List.distinct
                Status = System.Collections.Generic.Dictionary<string, NodeState>()
                Priority = priority
            }
            { state with ModelCycle = Some newCycle }
            |> save |> ignore
            newCycle

    let mutable totals = { 
        Erzeugt = 0
        Uebersprungen = 0
        Verworfen = 0
        Dateien = 0
        NichtZugeordnet = 0
    }
    let mutable unassigned = 0

    let add result =
        totals <- { 
            totals with 
                Erzeugt = totals.Erzeugt + result.Erzeugt
                Uebersprungen = totals.Uebersprungen + result.Uebersprungen
                Verworfen = totals.Verworfen + result.Verworfen
                Dateien = totals.Dateien + result.Dateien
                NichtZugeordnet = totals.NichtZugeordnet + result.NichtZugeordnet
        }
        unassigned <- unassigned + result.NichtZugeordnet

    let finish () =
        let mutable unresolved = 0
        let pending = 
            match state with
            | { PendingCollection = pc } when pc.ContainsKey pendingCollection -> pc.[pendingCollection]
            | _ -> System.Collections.Generic.Dictionary<string, obj>()

        for entry in pending.Values do
            if entry :? System.Collections.Generic.IDictionary<_,_> then
                let entryDict = entry :?> System.Collections.Generic.IDictionary<_,_>
                if entryDict.ContainsKey "job" && entryDict.["job"] :? System.Collections.Generic.IDictionary<_,_> then
                    let jobDict = entryDict.["job"] :?> System.Collections.Generic.IDictionary<_,_>
                    if jobDict.ContainsKey "model_cycle" then
                        let jobCycle = 
                            match jobDict.["model_cycle"] with
                            | :? DateTime as dt -> dt
                            | :? int64 as ticks -> DateTime(ticks)
                            | :? float as secs -> DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(secs)
                            | _ -> DateTime.MinValue
                        if jobCycle = cycle.Start then
                            let status = 
                                if entryDict.ContainsKey "status" then 
                                    box entryDict.["status"] :?> string 
                                else 
                                    ""
                            let accepted = 
                                if entryDict.ContainsKey "accepted" then 
                                    box entryDict.["accepted"] = box true 
                                else 
                                    false
                            if status <> "completed" || not accepted then
                                unresolved <- unresolved + 1

        let mutable unfinishedNodes = 0
        for node in cycle.Nodes do
            let nodeState = 
                if cycle.Status.ContainsKey node then 
                    cycle.Status.[node] 
                else 
                    System.Collections.Generic.Dictionary<string, obj>()
            let externalFinished = 
                nodeState.ContainsKey "external_finished" && 
                box nodeState.["external_finished"] = box true
            let hybridFinished = 
                nodeState.ContainsKey "hybrid_finished" && 
                box nodeState.["hybrid_finished"] = box true
            if not (externalFinished && hybridFinished) then
                unfinishedNodes <- unfinishedNodes + 1

        totals <- { totals with Verworfen = totals.Verworfen + unassigned + unresolved + unfinishedNodes }
        totals

    while clock() < cycle.End do
        for phase in [ "external"; "hybrid" ] do
            for node in cycle.Nodes do
                if clock() >= cycle.End then
                    return! finish()
                let nodeState = 
                    if cycle.Status.ContainsKey node then 
                        cycle.Status.[node] 
                    else 
                        let ns = System.Collections.Generic.Dictionary<string, obj>()
                        cycle.Status.[node] <- ns
                        ns

                let phaseFinishedKey = phase + "_finished"
                if nodeState.ContainsKey phaseFinishedKey && box nodeState.[phaseFinishedKey] = box true then
                    continue

                if phase = "hybrid" && 
                   (not (nodeState.ContainsKey "external_finished") || 
                    box nodeState.["external_finished"] <> box true) then
                    continue

                let result = runPass node phase cycle.End
                add result

                if result.ZeitfensterAbgelaufen then
                    return! finish()

                if not result.NodeNichtVerfuegbar && result.Gestartet > 0 then
                    finishPhase nodeState phase
                    save state

        let mutable progress = 0
        let mutable failed = false
        for node in cycle.Nodes do
            if clock() >= cycle.End then
                break
            if not (localNodes |> List.contains node) || 
               not (cycle.Status.ContainsKey node && 
                    cycle.Status.[node].ContainsKey "hybrid_finished" && 
                    box cycle.Status.[node].["hybrid_finished"] = box true) then
                continue

            let result = runPass node "local" cycle.End
            add result
            progress <- progress + result.Erzeugt
            failed <- failed || (result.Verworfen > 0 || result.NodeNichtVerfuegbar)
            if result.ZeitfensterAbgelaufen then
                return! finish()

        if progress = 0 then
            let mutable pending = false
            let pendingEntries = 
                match state with
                | { PendingCollection = pc } when pc.ContainsKey pendingCollection -> pc.[pendingCollection]
                | _ -> System.Collections.Generic.Dictionary<string, obj>()

            for entry in pendingEntries.Values do
                if entry :? System.Collections.Generic.IDictionary<_,_> then
                    let entryDict = entry :?> System.Collections.Generic.IDictionary<_,_>
                    if entryDict.ContainsKey "status" && 
                       box entryDict.["status"] = box "failed" &&
                       entryDict.ContainsKey "job" && 
                       entryDict.["job"] :? System.Collections.Generic.IDictionary<_,_> then
                        let jobDict = entryDict.["job"] :?> System.Collections.Generic.IDictionary<_,_>
                        if jobDict.ContainsKey "model_phase" then
                            let modelPhase = box jobDict.["model_phase"] :?> string
                            if modelPhase = "external" || modelPhase = "hybrid" || modelPhase = "local" then
                                if entryDict.ContainsKey "failed_at" then
                                    let failedAtObj = entryDict.["failed_at"]
                                    match failedAtObj with
                                    | :? DateTime as dt when dt >= cycle.Start -> pending <- true
                                    | :? int64 as ticks when DateTime(ticks) >= cycle.Start -> pending <- true
                                    | :? float as secs when 
                                        Double.IsNaN secs = false && 
                                        Double.IsInfinity secs = false && 
                                        DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(secs) >= cycle.Start -> 
                                        pending <- true
                                    | _ -> ()

            if not (failed || pending) then
                break

            let remaining = cycle.End - clock()
            if remaining.TotalSeconds <= 0.0 then
                break
            sleep (TimeSpan.FromSeconds (min 300.0 remaining.TotalSeconds))

    finish ()
