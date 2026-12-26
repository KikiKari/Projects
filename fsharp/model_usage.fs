// abstraction-provenance: {"artifact_sha256": "27c8007ac4ea911f2630885df4ebc8f16675f8c4eae3c2100316f7253d5f132e", "source_sha256": "502dcda47466a4ab74da59badbe4b12c4782ed031c43d5038f8bd8534373cd35", "target_language": "fsharp"}
// model_usage.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/model-usage/scripts/model_usage.py
// auch in: OpenClaw@gateway2:skills/model-usage/scripts/model_usage.py
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

module ModelUsage

open System
open System.IO
open System.Text.Json
open System.Runtime.InteropServices

type ModelCost = {
    Model: string
    Cost: float
}

type DailyEntry = {
    Date: string
    ModelBreakdowns: obj list
    ModelsUsed: string list
}

type Provider = Codex | Claude

type Mode = Current | All

type OutputFormat = Text | Json

let eprint (msg: string) =
    Console.Error.WriteLine(msg)

let runCodexbarCost (provider: string) : obj list =
    let cmd = 
        if RuntimeInformation.IsOSPlatform(OSPlatform.Windows) then
            "codexbar.bat"
        else
            "codexbar"
    let args = $"cost --format json --provider {provider}"
    let psi = System.Diagnostics.ProcessStartInfo(
        FileName = cmd,
        Arguments = args,
        RedirectStandardOutput = true,
        UseShellExecute = false,
        CreateNoWindow = true
    )
    try
        use proc = System.Diagnostics.Process.Start psi
        let output = proc.StandardOutput.ReadToEnd()
        proc.WaitForExit()
        if proc.ExitCode <> 0 then
            raise (RuntimeError $"codexbar cost failed (exit {proc.ExitCode}).")
        try
            let payload = JsonSerializer.Deserialize<obj list>(output)
            if payload = null then
                raise (RuntimeError "Expected codexbar cost JSON array.")
            payload
        with :? JsonException as exc ->
            raise (RuntimeError $"Failed to parse codexbar JSON output: {exc.Message}")
    with :? System.ComponentModel.Win32Exception as _ ->
        raise (RuntimeError "codexbar not found on PATH. Install CodexBar CLI first.")

let loadPayload (inputPath: string option) (provider: string) : obj =
    match inputPath with
    | Some path ->
        let raw =
            if path = "-" then
                Console.In.ReadToEnd()
            else
                File.ReadAllText path
        try
            let data = JsonSerializer.Deserialize<obj>(raw)
            if data = null then
                raise (RuntimeError "Unsupported JSON input format.")
            data
        with :? JsonException as exc ->
            raise (RuntimeError $"Failed to parse JSON input: {exc.Message}")
    | None ->
        runCodexbarCost provider

let parseDailyEntries (payload: obj) : DailyEntry list =
    match payload with
    | :? System.Collections.Generic.Dictionary<string, obj> as dict ->
        match dict.TryGetValue "daily" with
        | true, :? System.Collections.Generic.List<obj> as dailyList ->
            dailyList
            |> List.filter (fun entry ->
                match entry with
                | :? System.Collections.Generic.Dictionary<string, obj> -> true
                | _ -> false)
            |> List.map (fun entry ->
                let entryDict = entry :?> System.Collections.Generic.Dictionary<string, obj>
                let date = 
                    match entryDict.TryGetValue "date" with
                    | true, :? string as d -> d
                    | _ -> ""
                let modelBreakdowns = 
                    match entryDict.TryGetValue "modelBreakdowns" with
                    | true, :? System.Collections.Generic.List<obj> as mb -> mb
                    | _ -> []
                let modelsUsed = 
                    match entryDict.TryGetValue "modelsUsed" with
                    | true, :? System.Collections.Generic.List<string> as mu -> mu
                    | _ -> []
                {
                    Date = date
                    ModelBreakdowns = modelBreakdowns
                    ModelsUsed = modelsUsed
                })
        | _ -> []
    | _ -> []

let parseDate (value: string) : DateTime option =
    try
        DateTime.ParseExact(value, "yyyy-MM-dd", null) |> Some
    with _ ->
        None

let filterByDays (entries: DailyEntry list) (days: int option) : DailyEntry list =
    match days with
    | Some d when d > 0 ->
        let cutoff = DateTime.Today.AddDays(1.0 - float d)
        entries
        |> List.filter (fun entry ->
            match parseDate entry.Date with
            | Some dt when dt >= cutoff -> true
            | _ -> false)
    | _ -> entries

let aggregateCosts (entries: seq<DailyEntry>) : Map<string, float> =
    let totals = System.Collections.Generic.Dictionary<string, float>()
    for entry in entries do
        for item in entry.ModelBreakdowns do
            match item with
            | :? System.Collections.Generic.Dictionary<string, obj> as itemDict ->
                let model =
                    match itemDict.TryGetValue "modelName" with
                    | true, :? string as m -> m
                    | _ -> null
                let cost =
                    match itemDict.TryGetValue "cost" with
                    | true, (:? float as c) -> c
                    | true, (:? int as ci) -> float ci
                    | _ -> 0.0
                if not (String.IsNullOrEmpty model) then
                    let current = 
                        match totals.TryGetValue model with
                        | true, v -> v
                        | _ -> 0.0
                    totals.[model] <- current + cost
            | _ -> ()
    totals |> Map.ofSeq

let pickCurrentModel (entries: DailyEntry list) : string * string option =
    if List.isEmpty entries then
        "", None
    else
        let sortedEntries = 
            entries 
            |> List.sortBy (fun e -> e.Date)
        let mutable resultModel = ""
        let mutable resultDate = None
        for entry in List.rev sortedEntries do
            let mutable found = false
            for item in entry.ModelBreakdowns do
                match item with
                | :? System.Collections.Generic.Dictionary<string, obj> as itemDict ->
                    let model =
                        match itemDict.TryGetValue "modelName" with
                        | true, :? string as m -> m
                        | _ -> null
                    let cost =
                        match itemDict.TryGetValue "cost" with
                        | true, (:? float as c) -> c
                        | true, (:? int as ci) -> float ci
                        | _ -> 0.0
                    if not (String.IsNullOrEmpty model) && cost > 0.0 then
                        resultModel <- model
                        resultDate <- Some entry.Date
                        found <- true
                        break
                | _ -> ()
            if found then
                break
            if not found && not (List.isEmpty entry.ModelsUsed) then
                resultModel <- List.last entry.ModelsUsed
                resultDate <- Some entry.Date
                break
        if String.IsNullOrEmpty resultModel then
            "", None
        else
            resultModel, resultDate

let usd (value: float option) : string =
    match value with
    | Some v -> $"${v:N2}"
    | None -> "—"

let latestDayCost (entries: DailyEntry list) (model: string) : string option * float option =
    if List.isEmpty entries then
        None, None
    else
        let sortedEntries = 
            entries 
            |> List.sortBy (fun e -> e.Date)
        for entry in List.rev sortedEntries do
            for item in entry.ModelBreakdowns do
                match item with
                | :? System.Collections.Generic.Dictionary<string, obj> as itemDict ->
                    let itemName =
                        match itemDict.TryGetValue "modelName" with
                        | true, :? string as m -> m
                        | _ -> null
                    if itemName = model then
                        let cost =
                            match itemDict.TryGetValue "cost" with
                            | true, (:? float as c) -> Some c
                            | true, (:? int as ci) -> Some (float ci)
                            | _ -> None
                        let date = 
                            if String.IsNullOrEmpty entry.Date then None else Some entry.Date
                        return date, cost
                | _ -> ()
        None, None

let renderTextCurrent 
    (provider: string) 
    (model: string) 
    (latestDate: string option) 
    (totalCost: float option) 
    (latestCost: float option) 
    (latestCostDate: string option) 
    (entryCount: int) : string =
    let lines = [
        $"Provider: {provider}"
        $"Current model: {model}"
        if latestDate.IsSome then $"Latest model date: {latestDate.Value}"
        $"Total cost (rows): {usd totalCost}"
        if latestCostDate.IsSome then $"Latest day cost: {usd latestCost} ({latestCostDate.Value})"
        $"Daily rows: {entryCount}"
    ]
    String.Join("\n", lines)

let renderTextAll (provider: string) (totals: Map<string, float>) : string =
    let lines = [
        $"Provider: {provider}"
        "Models:"
        for KeyValue(model, cost) in totals |> Map.toList |> List.sortByDescending snd do
            $"- {model}: {usd (Some cost)}"
    ]
    String.Join("\n", lines)

let buildJsonCurrent 
    (provider: string) 
    (model: string) 
    (latestDate: string option) 
    (totalCost: float option) 
    (latestCost: float option) 
    (latestCostDate: string option) 
    (entryCount: int) : obj =
    let dict = System.Collections.Generic.Dictionary<string, obj>()
    dict.["provider"] <- provider
    dict.["mode"] <- "current"
    dict.["model"] <- model
    dict.["latestModelDate"] <- latestDate :> obj
    dict.["totalCostUSD"] <- totalCost :> obj
    dict.["latestDayCostUSD"] <- latestCost :> obj
    dict.["latestDayCostDate"] <- latestCostDate :> obj
    dict.["dailyRowCount"] <- entryCount
    dict :> obj

let buildJsonAll (provider: string) (totals: Map<string, float>) : obj =
    let dict = System.Collections.Generic.Dictionary<string, obj>()
    dict.["provider"] <- provider
    dict.["mode"] <- "all"
    let models = 
        totals 
        |> Map.toList 
        |> List.sortByDescending snd 
        |> List.map (fun (model, cost) ->
            let modelDict = System.Collections.Generic.Dictionary<string, obj>()
            modelDict.["model"] <- model
            modelDict.["totalCostUSD"] <- cost
            modelDict :> obj)
    dict.["models"] <- models :> obj
    dict :> obj

[<EntryPoint>]
let main argv =
    let parser = 
        new ArgParser(
            "Summarize CodexBar model usage from local cost logs.",
            [
                "--provider", "codex|claude", "Provider name (default: codex)"
                "--mode", "current|all", "Report mode (default: current)"
                "--model", "string", "Explicit model name to report instead of auto-current"
                "--input", "string", "Path to codexbar cost JSON (or '-' for stdin)"
                "--days", "int", "Limit to last N days (based on daily rows)"
                "--format", "text|json", "Output format (default: text)"
                "--pretty", "bool", "Pretty-print JSON output"
            ],
            "model_usage"
        )
    
    let args = 
        try
            parser.Parse argv
        with :? ArgParserException as ex ->
            eprint ex.Message
            return 1
    
    let provider = 
        match args.["--provider"] with
        | "codex" -> "codex"
        | "claude" -> "claude"
        | _ -> "codex"
    
    let mode = 
        match args.["--mode"] with
        | "current" -> Current
        | "all" -> All
        | _ -> Current
    
    let inputPath = 
        if args.ContainsKey "--input" then Some args.["--input"] else None
    
    let days = 
        if args.ContainsKey "--days" then 
            int args.["--days"] |> Some 
        else 
            None
    
    let format = 
        match args.["--format"] with
        | "json" -> Json
        | _ -> Text
    
    let pretty = 
        args.ContainsKey "--pretty"
    
    try
        let payload = loadPayload inputPath provider
        let entries = parseDailyEntries payload
        let entries = filterByDays entries days
        
        match mode with
        | Current ->
            let mutable model = 
                if args.ContainsKey "--model" then args.["--model"] else ""
            let mutable latestDate = None
            if String.IsNullOrEmpty model then
                model, latestDate <- pickCurrentModel entries
            if String.IsNullOrEmpty model then
                eprint "No model data found in codexbar cost payload."
                return 2
            
            let totals = aggregateCosts entries
            let totalCost = 
                match totals.TryGetValue model with
                | true, v -> Some v
                | _ -> None
            let latestCostDate, latestCost = latestDayCost entries model
            
            match format with
            | Json ->
                let payloadOut = buildJsonCurrent provider model latestDate totalCost latestCost latestCostDate (List.length entries)
                let options = JsonSerializerOptions(WriteIndented = pretty, PropertyNamingPolicy = null)
                if pretty then
                    Console.WriteLine(JsonSerializer.Serialize(payloadOut, options))
                else
                    Console.WriteLine(JsonSerializer.Serialize(payloadOut, options))
            | Text ->
                Console.WriteLine(renderTextCurrent provider model latestDate totalCost latestCost latestCostDate (List.length entries))
            return 0
        
        | All ->
            let totals = aggregateCosts entries
            if Map.isEmpty totals then
                eprint "No model breakdowns found in codexbar cost payload."
                return 2
            
            match format with
            | Json ->
                let payloadOut = buildJsonAll provider totals
                let options = JsonSerializerOptions(WriteIndented = pretty, PropertyNamingPolicy = null)
                if pretty then
                    Console.WriteLine(JsonSerializer.Serialize(payloadOut, options))
                else
                    Console.WriteLine(JsonSerializer.Serialize(payloadOut, options))
            | Text ->
                Console.WriteLine(renderTextAll provider totals)
            return 0
            
    with :? RuntimeError as ex ->
        eprint ex.Message
        return 1
