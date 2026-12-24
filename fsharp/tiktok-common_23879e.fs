// abstraction-provenance: {"artifact_sha256": "800e46b773a885597c695ed8090882a07995596d6b511ae553b9124d1d7f4236", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "fsharp"}
// tiktok-common.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

module TikTokCommon

open System
open System.Collections.Generic
open System.Globalization
open System.IO
open System.Text.Json
open System.Text.Json.Nodes
open System.Text.RegularExpressions

[<Literal>]
let DEFAULT_MAX_LOAD_PER_CPU = 1.5

let private usernamePattern = Regex("^[A-Za-z0-9._]{1,24}$", RegexOptions.Compiled)
let private allowedHostPattern = Regex("(^|\\.)tiktokcdn(?:-[a-z0-9-]+)?\\.com$", RegexOptions.Compiled)
let private qualityUrlPattern = Regex("_(uhd_60|hd_60|origin|hd|sd|ld|ao)\\.(?:flv|m3u8)", RegexOptions.Compiled)
let private failureStatuses =
    set [ "offline"; "restricted"; "overloaded"; "dependency_missing"; "technical_error" ]

type LoadState =
    { overloaded: bool
      loadPerCpu: float
      maximum: float }

type DirectLiveInput =
    { username: string
      currentPath: string
      title: obj
      bodyText: obj
      successfulStreamResponse: bool }

let private jsonString (value: string) : JsonNode =
    JsonValue.Create(value) :> JsonNode

let private jsonBool (value: bool) : JsonNode =
    JsonValue.Create(value) :> JsonNode

let private jsonNumber (value: float) : JsonNode =
    JsonValue.Create(value) :> JsonNode

let private getProperty (node: JsonNode) (name: string) =
    match node with
    | :? JsonObject as obj ->
        match obj.TryGetPropertyValue(name) with
        | true, value -> value
        | _ -> null
    | _ -> null

let private tryGetString (node: JsonNode) =
    match node with
    | :? JsonValue as value ->
        try
            Some(value.GetValue<string>())
        with _ ->
            None
    | _ -> None

let private tryGetBoolean (node: JsonNode) =
    match node with
    | :? JsonValue as value ->
        try
            Some(value.GetValue<bool>())
        with _ ->
            None
    | _ -> None

let private tryGetNumber (node: JsonNode) =
    match node with
    | :? JsonValue ->
        try
            let parsed =
                Double.Parse(
                    node.ToJsonString(),
                    NumberStyles.Float,
                    CultureInfo.InvariantCulture
                )
            Some parsed
        with _ ->
            None
    | _ -> None

let private rec jsString (value: obj) =
    match value with
    | null -> "null"
    | :? string as text -> text
    | :? bool as boolean -> if boolean then "true" else "false"
    | :? JsonNode as node ->
        match node with
        | null -> "null"
        | :? JsonValue ->
            match tryGetString node with
            | Some text -> text
            | None ->
                match tryGetBoolean node with
                | Some boolean -> if boolean then "true" else "false"
                | None ->
                    match tryGetNumber node with
                    | Some number -> number.ToString("G", CultureInfo.InvariantCulture)
                    | None -> "[object Object]"
        | :? JsonArray as array ->
            array
            |> Seq.map (fun item -> if isNull item then "" else jsString (item :> obj))
            |> String.concat ","
        | _ -> "[object Object]"
    | :? IFormattable as formattable ->
        formattable.ToString(null, CultureInfo.InvariantCulture)
    | _ -> value.ToString()

let private jsTruthy (value: obj) =
    match value with
    | null -> false
    | :? bool as boolean -> boolean
    | :? string as text -> text.Length > 0
    | :? JsonNode as node ->
        if isNull node then false
        else
            match tryGetBoolean node with
            | Some boolean -> boolean
            | None ->
                match tryGetString node with
                | Some text -> text.Length > 0
                | None ->
                    match tryGetNumber node with
                    | Some number -> number <> 0.0 && not (Double.IsNaN number)
                    | None -> true
    | :? double as number -> number <> 0.0 && not (Double.IsNaN number)
    | :? float32 as number -> number <> 0.0f && not (Single.IsNaN number)
    | :? int as number -> number <> 0
    | :? int64 as number -> number <> 0L
    | _ -> true

let private jsNumber (text: string) =
    let trimmed = text.Trim()
    if trimmed = "" then
        0.0
    elif String.Equals(trimmed, "Infinity", StringComparison.Ordinal)
         || String.Equals(trimmed, "+Infinity", StringComparison.Ordinal) then
        Double.PositiveInfinity
    elif String.Equals(trimmed, "-Infinity", StringComparison.Ordinal) then
        Double.NegativeInfinity
    elif trimmed.StartsWith("0x", StringComparison.OrdinalIgnoreCase) then
        try Convert.ToInt64(trimmed.Substring(2), 16) |> float
        with _ -> Double.NaN
    elif trimmed.StartsWith("0b", StringComparison.OrdinalIgnoreCase) then
        try Convert.ToInt64(trimmed.Substring(2), 2) |> float
        with _ -> Double.NaN
    elif trimmed.StartsWith("0o", StringComparison.OrdinalIgnoreCase) then
        try Convert.ToInt64(trimmed.Substring(2), 8) |> float
        with _ -> Double.NaN
    else
        match Double.TryParse(trimmed, NumberStyles.Float, CultureInfo.InvariantCulture) with
        | true, number -> number
        | _ -> Double.NaN

let normalizeUsername (raw: obj) =
    let rawText = if jsTruthy raw then jsString raw else ""
    let username = rawText.Trim().TrimStart([| '@' |])
    if not (usernamePattern.IsMatch(username)) then
        raise (Exception("Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores"))
    username

let private environmentValue (env: IDictionary<string, string>) name =
    if isNull env then
        Environment.GetEnvironmentVariable(name)
    else
        match env.TryGetValue(name) with
        | true, value -> value
        | _ -> null

let private systemLoadAverage () =
    try
        let firstLine = File.ReadAllText("/proc/loadavg").Split([| ' '; '\t'; '\n'; '\r' |], StringSplitOptions.RemoveEmptyEntries)[0]
        Double.Parse(firstLine, NumberStyles.Float, CultureInfo.InvariantCulture)
    with _ ->
        0.0

let loadStateWithEnv (env: IDictionary<string, string>) =
    let cpuCount = max 1 Environment.ProcessorCount
    let observedValue = environmentValue env "TIKTOK_TEST_LOAD_PER_CPU"
    let observed =
        if isNull observedValue then
            systemLoadAverage () / float cpuCount
        else
            jsNumber observedValue
    let maximumValue = environmentValue env "TIKTOK_MAX_LOAD_PER_CPU"
    let maximum =
        if isNull maximumValue then
            DEFAULT_MAX_LOAD_PER_CPU
        else
            jsNumber maximumValue
    if not (Double.IsFinite observed) || not (Double.IsFinite maximum) || maximum <= 0.0 then
        raise (Exception("Invalid TikTok load configuration"))
    { overloaded = observed > maximum
      loadPerCpu = observed
      maximum = maximum }

let loadState () =
    loadStateWithEnv null

let enforceLoadLimit (methodName: string) =
    let state = loadState ()
    if state.overloaded then
        let roundedLoad = Math.Round(state.loadPerCpu, 3, MidpointRounding.AwayFromZero)
        let output = JsonObject()
        output["status"] <- jsonString "overloaded"
        output["method"] <- jsonString methodName
        output["loadPerCpu"] <- jsonNumber roundedLoad
        output["maximum"] <- jsonNumber state.maximum
        output["message"] <- jsonString "Host is overloaded; retry on another node or later"
        Console.Error.WriteLine(output.ToJsonString())
        Environment.Exit(75)
    state

let liveHrefSelectors (username: string) =
    let href = $"/@{username}/live"
    [| $"a[href=\"{href}\"]"; $"a[href^=\"{href}?\"]" |]

let isAllowedStreamUrl (value: string) =
    try
        let uri = Uri(value, UriKind.Absolute)
        let hostname = uri.Host.ToLowerInvariant()
        uri.Scheme.Equals("https", StringComparison.OrdinalIgnoreCase)
        && uri.AbsolutePath.ToLowerInvariant().Contains(".flv", StringComparison.Ordinal)
        && allowedHostPattern.IsMatch(hostname)
    with _ ->
        false

let isSuccessfulStreamResponse (status: float) (value: string) =
    Double.IsFinite(status)
    && status = Math.Truncate(status)
    && status >= 200.0
    && status < 300.0
    && isAllowedStreamUrl value

let qualityKeyFromUrl (value: string) =
    try
        let uri = Uri(value, UriKind.Absolute)
        let matched = qualityUrlPattern.Match(uri.AbsolutePath.ToLowerInvariant())
        if matched.Success then Some matched.Groups[1].Value else None
    with _ ->
        None

let private technicalError (methodName: string) (username: string) =
    let result = JsonObject()
    result["success"] <- jsonBool false
    result["status"] <- jsonString "technical_error"
    result["method"] <- jsonString methodName
    result["username"] <- jsonString username
    result["message"] <- jsonString "invalid extractor result"
    result

let normalizeExtractorResult (value: JsonNode) (methodName: string) (username: string) =
    match value with
    | :? JsonObject as input ->
        match tryGetBoolean (getProperty input "success") with
        | Some true ->
            if tryGetString (getProperty input "status") <> Some "live"
               || not (isAllowedStreamUrl (tryGetString (getProperty input "url") |> Option.defaultValue "")) then
                technicalError methodName username
            else
                let result = JsonObject()
                for KeyValue(key, item) in input do
                    result[key] <- if isNull item then null else item.DeepClone()
                result["success"] <- jsonBool true
                result["status"] <- jsonString "live"
                result
        | Some false ->
            let result = JsonObject()
            for KeyValue(key, item) in input do
                if key <> "url" && key <> "streams" && key <> "allUrls" then
                    result[key] <- if isNull item then null else item.DeepClone()
            result["success"] <- jsonBool false
            let status = tryGetString (getProperty input "status") |> Option.defaultValue ""
            result["status"] <- jsonString (if failureStatuses.Contains(status) then status else "technical_error")
            result["method"] <-
                match tryGetString (getProperty input "method") with
                | Some suppliedMethod -> jsonString suppliedMethod
                | None -> jsonString methodName
            result["username"] <-
                match tryGetString (getProperty input "username") with
                | Some suppliedUsername -> jsonString suppliedUsername
                | None -> jsonString username
            result
        | _ ->
            technicalError methodName username
    | _ ->
        technicalError methodName username

let classifyFinalFailure (results: seq<JsonNode>) =
    let statuses =
        results
        |> Seq.choose (fun result -> tryGetString (getProperty result "status"))
        |> Set.ofSeq
    if statuses.Contains("overloaded") then "overloaded"
    elif statuses.Contains("restricted") then "restricted"
    elif statuses.Contains("technical_error") then "technical_error"
    elif statuses.Contains("offline") then "offline"
    elif statuses.Contains("dependency_missing") then "dependency_missing"
    else "technical_error"

let exitCodeForResult (result: JsonNode) =
    if tryGetBoolean (getProperty result "success") = Some true
       && tryGetString (getProperty result "status") = Some "live" then
        0
    elif tryGetString (getProperty result "status") = Some "overloaded" then
        75
    elif
        let status = tryGetString (getProperty result "status")
        status = Some "offline" || status = Some "restricted"
    then
        1
    else
        2

let private stateResult status reason =
    let result = JsonObject()
    result["status"] <- jsonString status
    result["reason"] <- jsonString reason
    result

let classifyDirectLiveState (input: DirectLiveInput) =
    let expectedPath = $"/@{input.username}/live"
    if input.currentPath <> expectedPath then
        stateResult "offline" "target live page redirected"
    elif input.successfulStreamResponse then
        stateResult "live" "successful TikTok CDN stream response"
    else
        let bodyText = if jsTruthy input.bodyText then jsString input.bodyText else ""
        let normalizedBody =
            Regex.Replace(bodyText, "\\s+", " ").ToLowerInvariant()
        let titleText = if jsTruthy input.title then jsString input.title else ""
        let normalizedTitle = titleText.ToLowerInvariant()
        let accountLiveTitle =
            normalizedTitle.Contains($"(@{input.username.ToLowerInvariant()}) is live", StringComparison.Ordinal)

        let endedMarkers =
            [ "live has ended"
              "das live ist beendet"
              "live wurde beendet"
              "dieses live ist beendet"
              "stream has ended" ]

        if endedMarkers |> List.exists (fun marker -> normalizedBody.Contains(marker, StringComparison.Ordinal)) then
            stateResult "offline" "target live page reports ended stream"
        else
            let restrictionMarkers =
                [ "dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten"
                  "melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen"
                  "bei tiktok anmelden"
                  "melde dich an für das volle live-erlebnis"
                  "melde dich an für das vollständige erlebnis"
                  "this live may contain content that could be uncomfortable"
                  "log in to tiktok"
                  "log in for the full live experience"
                  "mature content"
                  "age-restricted"
                  "viewer discretion" ]

            if accountLiveTitle
               && (restrictionMarkers |> List.exists (fun marker -> normalizedBody.Contains(marker, StringComparison.Ordinal))) then
                stateResult "restricted" "target live page requires authentication"
            elif accountLiveTitle then
                stateResult "restricted" "target is live but no accessible media response was available"
            else
                stateResult "offline" "no account-specific live signal"

let forcedOffline (methodName: string) (username: string) =
    if Environment.GetEnvironmentVariable("TIKTOK_TEST_OFFLINE") <> "1" then
        false
    else
        let output = JsonObject()
        output["success"] <- jsonBool false
        output["status"] <- jsonString "offline"
        output["method"] <- jsonString methodName
        output["username"] <- jsonString username
        output["message"] <- jsonString "forced offline test mode"
        Console.Error.WriteLine(output.ToJsonString())
        true
