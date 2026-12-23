// abstraction-provenance: {"artifact_sha256": "49eb53d5e8f28f11214d02138484dea70b763d4dc1329cb59b94d3c3aef214a9", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "fsharp"}
// tavily_search.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
// auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Globalization
open System.Net.Http
open System.Text
open System.Text.Json
open System.Text.Json.Nodes

type SearchOptions =
    {
        SearchDepth: string
        Topic: string
        MaxResults: int
        IncludeAnswer: bool
        IncludeRawContent: bool
        IncludeImages: bool
        IncludeDomains: string list option
        ExcludeDomains: string list option
    }

let defaultSearchOptions =
    {
        SearchDepth = "basic"
        Topic = "general"
        MaxResults = 5
        IncludeAnswer = true
        IncludeRawContent = false
        IncludeImages = false
        IncludeDomains = None
        ExcludeDomains = None
    }

let private jsonString (value: string) : JsonNode =
    JsonValue.Create(value) :> JsonNode

let private jsonInt (value: int) : JsonNode =
    JsonValue.Create(value) :> JsonNode

let private jsonBool (value: bool) : JsonNode =
    JsonValue.Create(value) :> JsonNode

let private cloneNode (node: JsonNode) : JsonNode =
    if isNull node then null else node.DeepClone()

let private makeDomainArray (domains: string list) =
    let array = JsonArray()
    for domain in domains do
        array.Add(jsonString domain)
    array

let search (query: string) (apiKey: string) (options: SearchOptions) : JsonObject =
    if String.IsNullOrEmpty apiKey then
        let result = JsonObject()
        result["error"] <- jsonString "Tavily API key required. Get one at https://tavily.com"
        result["setup_instructions"] <- jsonString "Set TAVILY_API_KEY environment variable or pass --api-key"
        result
    else
        try
            // Build search parameters.
            let parameters = JsonObject()
            parameters["api_key"] <- jsonString apiKey
            parameters["query"] <- jsonString query
            parameters["search_depth"] <- jsonString options.SearchDepth
            parameters["topic"] <- jsonString options.Topic
            parameters["max_results"] <- jsonInt options.MaxResults
            parameters["include_answer"] <- jsonBool options.IncludeAnswer
            parameters["include_raw_content"] <- jsonBool options.IncludeRawContent
            parameters["include_images"] <- jsonBool options.IncludeImages

            match options.IncludeDomains with
            | Some domains when not domains.IsEmpty ->
                parameters["include_domains"] <- makeDomainArray domains
            | _ -> ()

            match options.ExcludeDomains with
            | Some domains when not domains.IsEmpty ->
                parameters["exclude_domains"] <- makeDomainArray domains
            | _ -> ()

            use client = new HttpClient()
            use request = new HttpRequestMessage(HttpMethod.Post, "https://api.tavily.com/search")
            request.Content <- new StringContent(parameters.ToJsonString(), Encoding.UTF8, "application/json")

            use response = client.SendAsync(request).GetAwaiter().GetResult()
            let responseText = response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            response.EnsureSuccessStatusCode()

            let responseObject = JsonNode.Parse(responseText).AsObject()
            let result = JsonObject()
            result["success"] <- jsonBool true
            result["query"] <- jsonString query
            result["answer"] <- cloneNode responseObject["answer"]

            let results =
                match responseObject["results"] with
                | null -> JsonArray()
                | node -> node.DeepClone()

            result["results"] <- results
            result["images"] <-
                match responseObject["images"] with
                | null -> JsonArray()
                | node -> node.DeepClone()
            result["response_time"] <- cloneNode responseObject["response_time"]

            result["usage"] <-
                match responseObject["usage"] with
                | null -> JsonObject()
                | node -> node.DeepClone()

            result
        with ex ->
            let result = JsonObject()
            result["error"] <- jsonString ex.Message
            result["query"] <- jsonString query
            result

type private Arguments =
    {
        Query: string
        ApiKey: string option
        Options: SearchOptions
        JsonOutput: bool
    }

exception private HelpRequested

let private usage =
    """usage: tavily_search.py [-h] [--api-key API_KEY] [--depth {basic,advanced}]
                         [--topic {general,news}] [--max-results MAX_RESULTS]
                         [--no-answer] [--raw-content] [--images]
                         [--include-domains INCLUDE_DOMAINS [INCLUDE_DOMAINS ...]]
                         [--exclude-domains EXCLUDE_DOMAINS [EXCLUDE_DOMAINS ...]]
                         [--json]
                         query

Tavily AI Search - Optimized search for LLMs

Examples:
  # Basic search
  tavily_search.py "What is quantum computing?"

  # Advanced search with more results
  tavily_search.py "Climate change solutions" --depth advanced --max-results 10

  # News-focused search
  tavily_search.py "AI developments" --topic news

  # Domain filtering
  tavily_search.py "Python tutorials" --include-domains python.org --exclude-domains w3schools.com

  # Include images in results
  tavily_search.py "Eiffel Tower" --images

Environment Variables:
  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)"""

let private parseArguments (argv: string array) =
    let mutable query: string option = None
    let mutable apiKey: string option = None
    let mutable depth = "basic"
    let mutable topic = "general"
    let mutable maxResults = 5
    let mutable includeAnswer = true
    let mutable includeRawContent = false
    let mutable includeImages = false
    let mutable includeDomains: string list option = None
    let mutable excludeDomains: string list option = None
    let mutable jsonOutput = false
    let mutable index = 0

    let requireValue optionName =
        if index + 1 >= argv.Length || argv[index + 1].StartsWith("--", StringComparison.Ordinal) then
            raise (ArgumentException(sprintf "argument %s: expected one argument" optionName))
        index <- index + 1
        argv[index]

    let readDomains optionName =
        let values = ResizeArray<string>()
        while index + 1 < argv.Length && not (argv[index + 1].StartsWith("--", StringComparison.Ordinal)) do
            index <- index + 1
            values.Add(argv[index])
        if values.Count = 0 then
            raise (ArgumentException(sprintf "argument %s: expected at least one argument" optionName))
        List.ofSeq values

    while index < argv.Length do
        let argument = argv[index]
        match argument with
        | "-h"
        | "--help" -> raise HelpRequested
        | "--api-key" -> apiKey <- Some(requireValue argument)
        | "--depth" ->
            depth <- requireValue argument
            if depth <> "basic" && depth <> "advanced" then
                raise (ArgumentException(sprintf "argument --depth: invalid choice: '%s' (choose from 'basic', 'advanced')" depth))
        | "--topic" ->
            topic <- requireValue argument
            if topic <> "general" && topic <> "news" then
                raise (ArgumentException(sprintf "argument --topic: invalid choice: '%s' (choose from 'general', 'news')" topic))
        | "--max-results" ->
            let value = requireValue argument
            match Int32.TryParse(value, NumberStyles.Integer, CultureInfo.InvariantCulture) with
            | true, parsed -> maxResults <- parsed
            | _ -> raise (ArgumentException(sprintf "argument --max-results: invalid int value: '%s'" value))
        | "--no-answer" -> includeAnswer <- false
        | "--raw-content" -> includeRawContent <- true
        | "--images" -> includeImages <- true
        | "--include-domains" -> includeDomains <- Some(readDomains argument)
        | "--exclude-domains" -> excludeDomains <- Some(readDomains argument)
        | "--json" -> jsonOutput <- true
        | value when value.StartsWith("-", StringComparison.Ordinal) ->
            raise (ArgumentException(sprintf "unrecognized arguments: %s" value))
        | value ->
            match query with
            | None -> query <- Some value
            | Some _ -> raise (ArgumentException(sprintf "unrecognized arguments: %s" value))
        index <- index + 1

    match query with
    | None -> raise (ArgumentException("the following arguments are required: query"))
    | Some searchQuery ->
        {
            Query = searchQuery
            ApiKey = apiKey
            Options =
                {
                    SearchDepth = depth
                    Topic = topic
                    MaxResults = maxResults
                    IncludeAnswer = includeAnswer
                    IncludeRawContent = includeRawContent
                    IncludeImages = includeImages
                    IncludeDomains = includeDomains
                    ExcludeDomains = excludeDomains
                }
            JsonOutput = jsonOutput
        }

let private pythonString (node: JsonNode) =
    if isNull node then
        "None"
    else
        use document = JsonDocument.Parse(node.ToJsonString())
        let element = document.RootElement
        match element.ValueKind with
        | JsonValueKind.String -> element.GetString()
        | JsonValueKind.Null -> "None"
        | JsonValueKind.True -> "True"
        | JsonValueKind.False -> "False"
        | _ -> element.ToString()

let private isTruthy (node: JsonNode) =
    if isNull node then
        false
    else
        use document = JsonDocument.Parse(node.ToJsonString())
        let element = document.RootElement
        match element.ValueKind with
        | JsonValueKind.Null -> false
        | JsonValueKind.False -> false
        | JsonValueKind.True -> true
        | JsonValueKind.String -> not (String.IsNullOrEmpty(element.GetString()))
        | JsonValueKind.Number -> element.GetDouble() <> 0.0
        | JsonValueKind.Array -> element.GetArrayLength() > 0
        | JsonValueKind.Object -> element.EnumerateObject() |> Seq.isEmpty |> not
        | _ -> false

let private getOrDefault (obj: JsonObject) key defaultValue =
    if obj.ContainsKey(key) then pythonString obj[key] else defaultValue

let private formatHumanOutput (result: JsonObject) =
    if result.ContainsKey("error") then
        eprintfn "Error: %s" (pythonString result["error"])
        if result.ContainsKey("install_command") then
            eprintfn "\nTo install: %s" (pythonString result["install_command"])
        if result.ContainsKey("setup_instructions") then
            eprintfn "\nSetup: %s" (pythonString result["setup_instructions"])
        1
    else
        printfn "Query: %s" (pythonString result["query"])
        printfn "Response time: %ss" (getOrDefault result "response_time" "N/A")

        let usage =
            match result["usage"] with
            | :? JsonObject as usageObject -> usageObject
            | _ -> JsonObject()

        printfn "Credits used: %s\n" (getOrDefault usage "credits" "N/A")

        if isTruthy result["answer"] then
            printfn "=== AI ANSWER ==="
            printfn "%s" (pythonString result["answer"])
            printfn ""

        match result["results"] with
        | :? JsonArray as results when results.Count > 0 ->
            printfn "=== RESULTS ==="
            for index in 0 .. results.Count - 1 do
                match results[index] with
                | :? JsonObject as item ->
                    printfn "\n%d. %s" (index + 1) (getOrDefault item "title" "No title")
                    printfn "   URL: %s" (getOrDefault item "url" "N/A")

                    let scoreText =
                        if not (item.ContainsKey("score")) || isNull item["score"] then
                            "N/A"
                        else
                            try
                                let score = Double.Parse(item["score"].ToJsonString(), CultureInfo.InvariantCulture)
                                score.ToString("F3", CultureInfo.InvariantCulture)
                            with _ -> pythonString item["score"]

                    printfn "   Score: %s" scoreText

                    if isTruthy item["content"] then
                        let content = pythonString item["content"]
                        let content =
                            if content.Length > 200 then content.Substring(0, 200) + "..."
                            else content
                        printfn "   %s" content
                | _ -> ()
        | _ -> ()

        match result["images"] with
        | :? JsonArray as images when images.Count > 0 ->
            printfn "\n=== IMAGES (%d) ===" images.Count
            for index in 0 .. min 4 (images.Count - 1) do
                printfn "   %s" (pythonString images[index])
        | _ -> ()

        0

[<EntryPoint>]
let main argv =
    try
        let arguments = parseArguments argv
        let apiKey =
            match arguments.ApiKey with
            | Some key when not (String.IsNullOrEmpty key) -> key
            | _ -> Environment.GetEnvironmentVariable("TAVILY_API_KEY")

        let result = search arguments.Query apiKey arguments.Options

        if arguments.JsonOutput then
            let jsonOptions = JsonSerializerOptions()
            jsonOptions.WriteIndented <- true
            printfn "%s" (result.ToJsonString(jsonOptions))
            0
        else
            formatHumanOutput result
    with
    | HelpRequested ->
        printfn "%s" usage
        0
    | :? ArgumentException as ex ->
        eprintfn "%s" usage
        eprintfn "tavily_search.py: error: %s" ex.Message
        2
