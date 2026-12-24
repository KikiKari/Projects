// abstraction-provenance: {"artifact_sha256": "e81a4b49ca4c22155799149b358ac1d2b036ea9a964a1f9d9a1a7e63653c9317", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "fsharp"}
// tiktok-common.test.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Reflection
open Microsoft.Playwright
open TikTokCommon

let fail message = raise (InvalidOperationException message)

let equal expected actual message =
    if not (Unchecked.equals expected actual) then
        fail (sprintf "%s. Expected: %A; actual: %A" message expected actual)

let throws action message =
    let mutable didThrow = false
    try
        action ()
    with _ ->
        didThrow <- true

    if not didThrow then
        fail message

let objectOf (properties: (string * obj) list) =
    let result = Dictionary<string, obj>()
    for key, value in properties do
        result.Add(key, value)
    result

let fieldValue (name: string) (value: obj) =
    match value with
    | :? IDictionary<string, obj> as dictionary ->
        match dictionary.TryGetValue(name) with
        | true, field -> field
        | false, _ -> fail (sprintf "Missing field '%s'." name)
    | _ ->
        let property =
            value.GetType().GetProperty(
                name,
                BindingFlags.Instance ||| BindingFlags.Public ||| BindingFlags.IgnoreCase
            )

        if isNull property then
            fail (sprintf "Missing field '%s'." name)
        else
            property.GetValue(value)

let stringField name value =
    fieldValue name value :?> string

let hasNoUrl (value: obj) =
    match fieldValue "url" value with
    | null -> true
    | :? Option<string> as option -> Option.isNone option
    | _ -> false

let main () =
    task {
        equal "example_creator" (normalizeUsername "@example_creator") "Username prefix"
        equal "example_creator" (normalizeUsername " example_creator ") "Username whitespace"
        throws
            (fun () -> normalizeUsername "example_creator;id" |> ignore)
            "Invalid username should throw"

        equal
            [ "a[href=\"/@example_creator/live\"]"
              "a[href^=\"/@example_creator/live?\"]" ]
            (liveHrefSelectors "example_creator")
            "Live link selectors"

        let load =
            loadState (
                objectOf
                    [ "TIKTOK_TEST_LOAD_PER_CPU", box "2"
                      "TIKTOK_MAX_LOAD_PER_CPU", box "1.5" ]
            )

        equal true (fieldValue "overloaded" (box load) :?> bool) "Load state"

        let allowedUrl =
            "https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x"

        equal true (isAllowedStreamUrl allowedUrl) "Allowed stream URL"
        equal
            false
            (isAllowedStreamUrl "https://attacker.example/path/tiktokcdn/video.flv")
            "Untrusted stream URL"
        equal
            false
            (isAllowedStreamUrl "http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv")
            "Non-HTTPS stream URL"

        equal true (isSuccessfulStreamResponse 200 allowedUrl) "HTTP 200 stream response"
        equal true (isSuccessfulStreamResponse 206 allowedUrl) "HTTP 206 stream response"
        equal false (isSuccessfulStreamResponse 404 allowedUrl) "HTTP 404 stream response"

        let invalidSuccess =
            normalizeExtractorResult
                (objectOf
                    [ "success", box "false"
                      "status", box "offline" ])
                "streamlink"
                "example_creator"

        equal "technical_error" (stringField "status" (box invalidSuccess)) "Invalid success value"

        let missingUrl =
            normalizeExtractorResult
                (objectOf
                    [ "success", box true
                      "status", box "live" ])
                "streamlink"
                "example_creator"

        equal "technical_error" (stringField "status" (box missingUrl)) "Live result without URL"

        let offlineResult =
            normalizeExtractorResult
                (objectOf
                    [ "success", box false
                      "status", box "offline"
                      "url", box allowedUrl ])
                "streamlink"
                "example_creator"

        equal "offline" (stringField "status" (box offlineResult)) "Offline extractor result"
        if not (hasNoUrl (box offlineResult)) then
            fail "Offline extractor result should not contain a URL"

        let liveResult =
            normalizeExtractorResult
                (objectOf
                    [ "success", box true
                      "status", box "live"
                      "url", box allowedUrl ])
                "streamlink"
                "example_creator"

        equal "live" (stringField "status" (box liveResult)) "Live extractor result"

        equal
            "offline"
            (classifyFinalFailure
                [ objectOf [ "status", box "offline" ]
                  objectOf [ "status", box "dependency_missing" ] ])
            "Final failure classification"

        equal
            1
            (exitCodeForResult (objectOf [ "success", box false; "status", box "restricted" ]))
            "Restricted exit code"

        equal
            2
            (exitCodeForResult (objectOf [ "success", box false; "status", box "technical_error" ]))
            "Technical error exit code"

        let directState bodyText successfulStreamResponse =
            classifyDirectLiveState (
                objectOf
                    [ "username", box "example_creator"
                      "currentPath", box "/@example_creator/live"
                      "title", box "Example (@example_creator) is LIVE - TikTok LIVE"
                      "bodyText", box bodyText
                      "successfulStreamResponse", box successfulStreamResponse ]
            )

        equal
            "restricted"
            (stringField
                "status"
                (box (directState "Dieses LIVE enthält Themen, die unangenehm sein könnten." false)))
            "Restricted direct live state"

        equal
            "offline"
            (stringField "status" (box (directState "LIVE has ended" false)))
            "Ended direct live state"

        equal
            "live"
            (stringField "status" (box (directState "Suggested LIVE creators" true)))
            "Live direct live state"

        let! playwright = Playwright.CreateAsync()
        try
            let! browser =
                playwright.Chromium.LaunchAsync(
                    BrowserTypeLaunchOptions(Headless = Nullable true)
                )

            try
                let! page = browser.NewPageAsync()
                let! _ =
                    page.SetContentAsync(
                        """
                        <aside><a href="/@other_creator/live"><span>LIVE</span></a></aside>
                        <main><header><h1>example_creator</h1></header></main>
                        """
                    )

                let selector = liveHrefSelectors "example_creator" |> String.concat ", "
                let! ownLiveLink = page.QuerySelectorAsync(selector)

                if not (isNull ownLiveLink) then
                    fail "sidebar LIVE for another account must not match"
            finally
                do! browser.CloseAsync()
        finally
            playwright.Dispose()
    }

try
    main().GetAwaiter().GetResult()
with error ->
    Console.Error.WriteLine(error)
    Environment.Exit(1)
