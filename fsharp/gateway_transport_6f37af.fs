// abstraction-provenance: {"artifact_sha256": "264f5d2783753a35146675a95a5e33845f6d8b303cf60f457c291565690ab0ab", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "fsharp"}
// gateway_transport.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Net
open System.Net.Http
open System.Text
open System.Text.Json
open System.Text.RegularExpressions
open System.Threading

exception TransportUnresolved of string

module GatewayTransportHelpers =
    let failureReasons =
        set [
            "provider_billing"; "provider_authentication"; "provider_permission"
            "provider_rate_limit"; "provider_invalid_request"; "provider_model_unavailable"
            "provider_server_error"; "provider_timeout"; "provider_transport"
            "provider_invalid_response"; "provider_http_error"; "provider_response_too_large"
            "provider_invalid_json"; "provider_missing_fields"; "provider_incomplete_finish"
            "provider_empty_content"; "provider_usage_limit"; "worker_failed"
            "worker_input_or_system"; "worker_invalid_job"; "worker_node_mismatch"
            "worker_credential_missing"; "worker_invalid_settings"; "worker_response_too_large"
            "worker_exit_nonzero"; "worker_unavailable"; "worker_job_already_admitted"
            "worker_capacity"; "node_process_restarted"; "worker_invalid_response"
            "source_correction_unsupported"; "source_correction_source_hash_mismatch"
            "source_correction_corrected_hash_mismatch"; "source_correction_rejected"
        ]

    let private get (value: IDictionary<string, obj>) key =
        match value.TryGetValue(key) with
        | true, item -> item
        | _ -> null

    let private asDictionary (value: obj) =
        match value with
        | :? IDictionary<string, obj> as dictionary -> Some dictionary
        | _ -> None

    let failureReason (status: obj) =
        match asDictionary status with
        | Some dictionary ->
            match get dictionary "reason" with
            | :? string as reason when failureReasons.Contains(reason) -> reason
            | _ -> "unspecified"
        | None -> "unspecified"

    let safeDiagnostics (status: obj) =
        let raw =
            match asDictionary status with
            | Some dictionary -> get dictionary "diagnostics"
            | None -> null

        match raw with
        | :? (obj list) as items ->
            items
            |> List.truncate 48
            |> List.choose (fun item ->
                match asDictionary item with
                | None -> None
                | Some dictionary ->
                    match get dictionary "model", get dictionary "provider", get dictionary "reason" with
                    | (:? string as model), (:? string as provider), (:? string as reason)
                        when Regex.IsMatch(model, @"\A[A-Za-z0-9_.:/-]{1,160}\z")
                             && Set.contains provider (set [ "openai"; "openrouter"; "ollama"; "docker" ])
                             && failureReasons.Contains(reason) ->
                        let detail = Dictionary<string, obj>()
                        detail["model"] <- box model
                        detail["provider"] <- box provider
                        detail["reason"] <- box reason
                        match get dictionary "http_status" with
                        | :? int as code when code >= 100 && code <= 599 ->
                            detail["http_status"] <- box code
                        | _ -> ()
                        Some (detail :> obj)
                    | _ -> None)
        | :? ResizeArray<obj> as items ->
            items
            |> Seq.truncate 48
            |> Seq.choose (fun item ->
                match asDictionary item with
                | None -> None
                | Some dictionary ->
                    match get dictionary "model", get dictionary "provider", get dictionary "reason" with
                    | (:? string as model), (:? string as provider), (:? string as reason)
                        when Regex.IsMatch(model, @"\A[A-Za-z0-9_.:/-]{1,160}\z")
                             && Set.contains provider (set [ "openai"; "openrouter"; "ollama"; "docker" ])
                             && failureReasons.Contains(reason) ->
                        let detail = Dictionary<string, obj>()
                        detail["model"] <- box model
                        detail["provider"] <- box provider
                        detail["reason"] <- box reason
                        match get dictionary "http_status" with
                        | :? int as code when code >= 100 && code <= 599 ->
                            detail["http_status"] <- box code
                        | _ -> ()
                        Some (detail :> obj)
                    | _ -> None)
            |> Seq.toList
        | _ -> []

    let logDiagnostics (node: string) (status: obj) =
        if Set.contains node (set [ "node1"; "node2"; "node3"; "node4"; "node5"; "node6" ]) then
            for item in safeDiagnostics status do
                match asDictionary item with
                | Some detail ->
                    let httpStatus =
                        match get detail "http_status" with
                        | :? int as code -> code
                        | _ -> 0
                    Trace.TraceWarning(
                        "provider_detail node={0} model={1} provider={2} reason={3} http={4}",
                        node,
                        get detail "model",
                        get detail "provider",
                        get detail "reason",
                        httpStatus)
                | None -> ()

    let private fromJsonElement (element: JsonElement) : obj =
        match element.ValueKind with
        | JsonValueKind.Object ->
            let dictionary = Dictionary<string, obj>()
            for property in element.EnumerateObject() do
                dictionary[property.Name] <- fromJsonElement property.Value
            dictionary :> obj
        | JsonValueKind.Array ->
            element.EnumerateArray()
            |> Seq.map fromJsonElement
            |> ResizeArray
            |> box
        | JsonValueKind.String -> box (element.GetString())
        | JsonValueKind.Number ->
            match element.TryGetInt64() with
            | true, number -> box number
            | _ -> box (element.GetDouble())
        | JsonValueKind.True -> box true
        | JsonValueKind.False -> box false
        | _ -> null

    let private dictionary (items: (string * obj) list) =
        let result = Dictionary<string, obj>()
        for key, value in items do
            result[key] <- value
        result

    let private required (value: IDictionary<string, obj>) key =
        match value.TryGetValue(key) with
        | true, item -> item
        | _ -> raise (KeyNotFoundException(key))

    let private optionalDictionary (value: obj) =
        match asDictionary value with
        | Some dictionary -> dictionary
        | None -> Dictionary<string, obj>() :> IDictionary<string, obj>

    let private listItems (value: obj) =
        match value with
        | :? (obj list) as items -> items
        | :? ResizeArray<obj> as items -> List.ofSeq items
        | :? (obj array) as items -> Array.toList items
        | _ -> []

    let private defaultOpener (url: string) (payload: byte[]) (timeoutSeconds: int) =
        use client = new HttpClient()
        use cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(float timeoutSeconds))
        use request = new HttpRequestMessage(HttpMethod.Post, url)
        request.Headers.Authorization <-
            System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", "")
        request.Content <- new ByteArrayContent(payload)
        request.Content.Headers.ContentType <-
            System.Net.Http.Headers.MediaTypeHeaderValue("application/json")
        use response = client.Send(request, cancellation.Token)
        response.EnsureSuccessStatusCode() |> ignore
        response.Content.ReadAsByteArrayAsync(cancellation.Token).GetAwaiter().GetResult()

    let gatewayToken () =
        let environmentToken =
            match Environment.GetEnvironmentVariable("OPENCLAW_GATEWAY_TOKEN") with
            | null -> ""
            | value -> value.Trim()

        if environmentToken <> "" then
            environmentToken
        else
            let configuredPath = Environment.GetEnvironmentVariable("OPENCLAW_CONFIG_PATH")
            let path =
                if String.IsNullOrEmpty(configuredPath) then
                    Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".openclaw", "openclaw.json")
                else
                    configuredPath

            try
                let json = File.ReadAllText(path, Encoding.UTF8)
                use document = JsonDocument.Parse(json)
                let root = document.RootElement
                let mutable gateway = Unchecked.defaultof<JsonElement>
                let mutable auth = Unchecked.defaultof<JsonElement>
                let mutable token = Unchecked.defaultof<JsonElement>

                if root.ValueKind = JsonValueKind.Object
                   && root.TryGetProperty("gateway", &gateway)
                   && gateway.ValueKind = JsonValueKind.Object
                   && gateway.TryGetProperty("auth", &auth)
                   && auth.ValueKind = JsonValueKind.Object
                   && auth.TryGetProperty("token", &token)
                   && token.ValueKind = JsonValueKind.String then
                    let value = token.GetString()
                    if not (isNull value) && not (value.StartsWith("${", StringComparison.Ordinal)) then
                        value.Trim()
                    else
                        ""
                else
                    ""
            with
            | :? IOException
            | :? UnauthorizedAccessException
            | :? JsonException
            | :? InvalidOperationException
            | :? ArgumentException -> ""

type GatewayTransport(
    state: IDictionary<string, obj>,
    save: IDictionary<string, obj> -> unit,
    url: string,
    token: string,
    ?timeout: float,
    ?interval: float,
    ?opener: (string -> byte[] -> int -> byte[]),
    ?clock: (unit -> float),
    ?sleep: (float -> unit),
    ?canRetryFailed: (IDictionary<string, obj> option -> obj option -> bool)
) =
    let timeout = defaultArg timeout 3900.0
    let interval = defaultArg interval 3.0
    let opener = defaultArg opener GatewayTransportHelpers.defaultOpener
    let clock = defaultArg clock (fun () -> float (System.Diagnostics.Stopwatch.GetTimestamp()) / float System.Diagnostics.Stopwatch.Frequency)
    let sleep = defaultArg sleep (fun seconds -> Thread.Sleep(TimeSpan.FromSeconds(seconds)))
    let canRetryFailed = defaultArg canRetryFailed (fun _ _ -> false)
    let normalizedToken = if isNull token then "" else token.Trim()

    do
        let parsed = Uri(url, UriKind.Absolute)
        if (parsed.Scheme <> Uri.UriSchemeHttp && parsed.Scheme <> Uri.UriSchemeHttps) || String.IsNullOrEmpty(parsed.Host) then
            invalidArg "url" "invalid Gateway URL"
        if parsed.Scheme = Uri.UriSchemeHttp
           && not (Set.contains parsed.Host (set [ "127.0.0.1"; "localhost"; "::1" ])) then
            invalidArg "url" "unencrypted Gateway must use loopback"
        if normalizedToken = "" || timeout <= 0.0 || interval <= 0.0 then
            invalidArg "token" "Gateway token and positive timeouts required"

    let request (node: string) (requestBody: IDictionary<string, obj>) (deviceId: obj option) =
        let payload =
            GatewayTransportHelpers.dictionary [
                "node", box node
                "device_id", (match deviceId with Some value -> value | None -> null)
                "request", box requestBody
            ]
            |> fun value -> JsonSerializer.SerializeToUtf8Bytes(value)

        try
            let raw = opener url payload (if node = "node4" then 150 else 40)
            if raw.Length > 4_000_000 then
                raise (InvalidDataException("response too large"))

            use document = JsonDocument.Parse(raw)
            if document.RootElement.ValueKind <> JsonValueKind.Object then
                raise (InvalidDataException("invalid gateway response"))

            let mutable resultElement = Unchecked.defaultof<JsonElement>
            if not (document.RootElement.TryGetProperty("result", &resultElement)) then
                raise (InvalidDataException("invalid gateway response"))

            match deviceId with
            | Some expected ->
                let mutable actual = Unchecked.defaultof<JsonElement>
                let matches =
                    document.RootElement.TryGetProperty("device_id", &actual)
                    && JsonSerializer.SerializeToUtf8Bytes(actual).AsSpan().SequenceEqual(JsonSerializer.SerializeToUtf8Bytes(expected).AsSpan())
                if not matches then
                    raise (InvalidDataException("gateway device identity mismatch"))
            | None -> ()

            GatewayTransportHelpers.fromJsonElement resultElement
        with
        | TransportUnresolved _ as error -> raise error
        | _ -> raise (TransportUnresolved "Gateway request failed")

    let release (original: IDictionary<string, obj>) (entry: IDictionary<string, obj>) =
        match entry.TryGetValue("released") with
        | true, (:? bool as released) when released -> ()
        | _ ->
            let selectedNode = string (GatewayTransportHelpers.required original "selected_node")
            let jobId = GatewayTransportHelpers.required original "job_id"
            let attemptId = GatewayTransportHelpers.required original "attempt_id"
            let deviceId = GatewayTransportHelpers.required original "selected_device_id"
            let body =
                GatewayTransportHelpers.dictionary [
                    "operation", box "release"
                    "job_id", jobId
                    "attempt_id", attemptId
                ]

            let result =
                try
                    Some (request selectedNode body (Some deviceId))
                with
                | TransportUnresolved _ -> None

            match result with
            | Some (:? IDictionary<string, obj> as response)
                when GatewayTransportHelpers.get response "status" = box "released"
                     && [ "job_id"; "attempt_id"; "selected_node"; "target_language" ]
                        |> List.forall (fun key ->
                            GatewayTransportHelpers.get response key = GatewayTransportHelpers.get original key) ->
                entry["released"] <- box true
                save state
            | _ -> ()

    member _.available() =
        let result = request "node1" (GatewayTransportHelpers.dictionary [ "operation", box "availability" ]) None
        match result with
        | :? IDictionary<string, obj> as dictionary -> dictionary
        | _ -> raise (TransportUnresolved "invalid node availability")

    member _.release_pending() =
        match state.TryGetValue("auftraege") with
        | true, (:? IDictionary<string, obj> as entries) ->
            for entryValue in entries.Values do
                match entryValue with
                | :? IDictionary<string, obj> as entry ->
                    let status = GatewayTransportHelpers.get entry "status"
                    let hasJob =
                        match GatewayTransportHelpers.get entry "job" with
                        | :? IDictionary<string, obj> -> true
                        | _ -> false
                    if hasJob && Set.contains (string status) (set [ "completed"; "rejected"; "failed" ]) then
                        let job = GatewayTransportHelpers.optionalDictionary (GatewayTransportHelpers.get entry "job")
                        release job entry
                | _ -> ()
        | _ -> ()

    member _.reject(job: IDictionary<string, obj>, reason: obj) =
        let key =
            string (GatewayTransportHelpers.required job "source_sha256")
            + ":"
            + string (GatewayTransportHelpers.required job "target_language")

        match state.TryGetValue("auftraege") with
        | true, (:? IDictionary<string, obj> as entries) ->
            match entries.TryGetValue(key) with
            | true, (:? IDictionary<string, obj> as entry)
                when GatewayTransportHelpers.get entry "status" = box "completed" ->
                let savedJob = GatewayTransportHelpers.optionalDictionary (GatewayTransportHelpers.get entry "job")
                if GatewayTransportHelpers.get savedJob "attempt_id" <> GatewayTransportHelpers.get job "attempt_id" then
                    raise (TransportUnresolved "rejected attempt identity mismatch")
                entry["status"] <- box "rejected"
                let text = if isNull reason then "None" else string reason
                entry["validation_error"] <- box (if text.Length > 500 then text.Substring(0, 500) else text)
                save state
            | _ -> ()
        | _ -> ()

    member _.Invoke(job: IDictionary<string, obj>) =
        let sourceHash = GatewayTransportHelpers.get job "source_sha256"
        let targetLanguage = GatewayTransportHelpers.get job "target_language"
        let deviceId = GatewayTransportHelpers.get job "selected_device_id"
        if isNull sourceHash || isNull targetLanguage || isNull deviceId
           || string sourceHash = "" || string targetLanguage = "" || string deviceId = "" then
            invalidArg "job" "missing source identity"

        let key = string sourceHash + ":" + string targetLanguage
        let entries =
            match state.TryGetValue("auftraege") with
            | true, (:? IDictionary<string, obj> as existing) -> existing
            | _ ->
                let created = Dictionary<string, obj>()
                state["auftraege"] <- created
                created :> IDictionary<string, obj>

        let previousEntry =
            match entries.TryGetValue(key) with
            | true, (:? IDictionary<string, obj> as existing) -> Some existing
            | _ -> None

        let phase =
            match job.TryGetValue("model_phase") with
            | true, value -> Some value
            | _ -> None

        let nextPhase = canRetryFailed previousEntry phase

        let mutable entry: IDictionary<string, obj> option = previousEntry
        let mutable fresh = false

        match previousEntry with
        | Some previous when GatewayTransportHelpers.get previous "status" = box "rejected" || nextPhase ->
            let previousJob = GatewayTransportHelpers.optionalDictionary (GatewayTransportHelpers.get previous "job")
            release previousJob previous
            match previous.TryGetValue("released") with
            | true, (:? bool as released) when released -> ()
            | _ -> raise (TransportUnresolved "previous attempt release is unresolved")

            let original = Dictionary<string, obj>()
            for KeyValue(field, value) in job do
                original[field] <- value
            original["attempt_id"] <- box (Guid.NewGuid().ToString())

            let oldAttempts =
                match previous.TryGetValue("previous_attempts") with
                | true, value -> GatewayTransportHelpers.listItems value
                | _ -> []

            let previousAttempt =
                GatewayTransportHelpers.dictionary [
                    "job_id", GatewayTransportHelpers.get previousJob "job_id"
                    "attempt_id", GatewayTransportHelpers.get previousJob "attempt_id"
                    "selected_node", GatewayTransportHelpers.get previousJob "selected_node"
                    "status", GatewayTransportHelpers.get previous "status"
                    "model_phase", GatewayTransportHelpers.get previousJob "model_phase"
                    "validation_error", GatewayTransportHelpers.get previous "validation_error"
                ]

            let newEntry = Dictionary<string, obj>()
            newEntry["job"] <- box original
            newEntry["status"] <- box "submitted"
            newEntry["previous_attempts"] <- box (ResizeArray<obj>(oldAttempts @ [ box previousAttempt ]))
            entries[key] <- newEntry
            save state
            entry <- Some (newEntry :> IDictionary<string, obj>)
            fresh <- true
        | None ->
            let original = Dictionary<string, obj>()
            for KeyValue(field, value) in job do
                original[field] <- value
            original["attempt_id"] <- box (Guid.NewGuid().ToString())

            let newEntry = Dictionary<string, obj>()
            newEntry["job"] <- box original
            newEntry["status"] <- box "submitted"
            entries[key] <- newEntry
            save state
            entry <- Some (newEntry :> IDictionary<string, obj>)
            fresh <- true
        | _ -> ()

        let entry = entry.Value
        let original = GatewayTransportHelpers.optionalDictionary (GatewayTransportHelpers.get entry "job")

        for KeyValue(field, value) in original do
            job[field] <- value

        match entry.TryGetValue("response") with
        | true, response when not (isNull response) ->
            release original entry
            response
        | _ ->
            if GatewayTransportHelpers.get entry "status" = box "failed" then
                raise (TransportUnresolved "attempt requires reconciliation")

            let mutable status: obj option = None
            if fresh then
                let executeBody =
                    GatewayTransportHelpers.dictionary [
                        "operation", box "execute"
                        "job", box original
                    ]
                try
                    status <- Some (request (string (GatewayTransportHelpers.required original "selected_node")) executeBody (Some (GatewayTransportHelpers.required original "selected_device_id")))
                with
                | TransportUnresolved _ -> ()

            let deadline = clock() + timeout
            let mutable finished = false
            let mutable responseResult: obj = null
            let mutable failure: string option = None

            while not finished do
                let currentStatus =
                    match status with
                    | Some value -> value
                    | None ->
                        request
                            (string (GatewayTransportHelpers.required original "selected_node"))
                            (GatewayTransportHelpers.dictionary [
                                "operation", box "status"
                                "job_id", GatewayTransportHelpers.required original "job_id"
                                "attempt_id", GatewayTransportHelpers.required original "attempt_id"
                            ])
                            (Some (GatewayTransportHelpers.required original "selected_device_id"))

                match currentStatus with
                | :? IDictionary<string, obj> as statusDictionary ->
                    let identityMatches =
                        [ "job_id"; "attempt_id"; "selected_node"; "target_language" ]
                        |> List.forall (fun field ->
                            GatewayTransportHelpers.get statusDictionary field = GatewayTransportHelpers.get original field)

                    if not identityMatches then
                        raise (TransportUnresolved "status identity mismatch")

                    match GatewayTransportHelpers.get statusDictionary "status" with
                    | statusValue when statusValue = box "completed" ->
                        match GatewayTransportHelpers.get statusDictionary "response" with
                        | :? IDictionary<string, obj> as response ->
                            let valid =
                                GatewayTransportHelpers.get response "status" = box "ok"
                                && [ "job_id"; "selected_node"; "target_language" ]
                                   |> List.forall (fun field ->
                                       GatewayTransportHelpers.get response field = GatewayTransportHelpers.get original field)
                            match GatewayTransportHelpers.get response "code" with
                            | :? string as code when valid && not (String.IsNullOrWhiteSpace(code)) ->
                                entry["response"] <- box response
                                entry["status"] <- box "completed"
                                save state
                                GatewayTransportHelpers.logDiagnostics
                                    (string (GatewayTransportHelpers.required original "selected_node"))
                                    (box response)
                                release original entry
                                responseResult <- box response
                                finished <- true
                            | _ -> raise (TransportUnresolved "invalid translation result")
                        | _ -> raise (TransportUnresolved "invalid translation result")
                    | statusValue when statusValue = box "failed" || statusValue = box "unknown" ->
                        let stateName = string statusValue
                        entry["status"] <- box stateName
                        let reason = GatewayTransportHelpers.failureReason (box statusDictionary)
                        entry["failure_reason"] <- box reason
                        entry["diagnostics"] <- box (ResizeArray<obj>(GatewayTransportHelpers.safeDiagnostics (box statusDictionary)))
                        if stateName = "failed" then
                            entry["failed_at"] <- box (DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() / 1000.0)
                        save state
                        GatewayTransportHelpers.logDiagnostics
                            (string (GatewayTransportHelpers.required original "selected_node"))
                            (box statusDictionary)
                        if stateName = "failed" then
                            release original entry
                        failure <- Some ("worker_" + stateName + ":" + reason)
                        finished <- true
                    | statusValue ->
                        if statusValue <> box "running" || clock() >= deadline then
                            raise (TransportUnresolved "attempt is unresolved")
                        sleep interval
                        status <- None
                | _ -> raise (TransportUnresolved "attempt is not known by the node")

            match failure with
            | Some message -> raise (TransportUnresolved message)
            | None -> responseResult
