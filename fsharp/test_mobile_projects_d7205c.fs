// abstraction-provenance: {"artifact_sha256": "1b9faf2bb6c6ef70739d4ff528c27922d1efc2f457b7a2a4405da3de581e0da2", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "fsharp"}
// test_mobile_projects.py — portiert nach fsharp
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text
open System.Text.Json
open System.Xml.Linq
open System.Collections.Generic
open System.Linq

exception AssertionError of string

let require condition message =
    if not condition then
        raise (AssertionError message)

let sourceDirectory = Path.GetFullPath(__SOURCE_DIRECTORY__)
let root =
    Directory.GetParent(Directory.GetParent(sourceDirectory).FullName).FullName

let ios = Path.Combine(root, "mobile", "ios")
let android = Path.Combine(root, "mobile", "android")
let shared = Path.Combine(root, "plugin-source", "mobile-shared", "webview-bridge.js")

let readUtf8 path =
    File.ReadAllText(path, UTF8Encoding(false, true))

let filesWithExtension directory extension =
    if Directory.Exists(directory) then
        Directory.EnumerateFiles(directory, extension, SearchOption.AllDirectories)
    else
        Seq.empty

let parseXmlPlistString bytes key =
    let xml = Encoding.UTF8.GetString(bytes)
    let document = XDocument.Parse(xml)
    let rootElement = document.Root
    let plistValue = rootElement.Elements() |> Seq.head

    let rec parseValue (element: XElement) : obj =
        match element.Name.LocalName with
        | "string" -> box element.Value
        | "integer" -> box (Int64.Parse(element.Value, Globalization.CultureInfo.InvariantCulture))
        | "true" -> box true
        | "false" -> box false
        | "array" ->
            element.Elements()
            |> Seq.map parseValue
            |> Seq.toArray
            |> box
        | "dict" ->
            let result = Dictionary<string, obj>(StringComparer.Ordinal)
            let children = element.Elements() |> Seq.toArray
            let mutable index = 0
            while index < children.Length do
                let name = children.[index].Value
                result.[name] <- parseValue children.[index + 1]
                index <- index + 2
            box result
        | _ -> box element.Value

    let dictionary = parseValue plistValue :?> Dictionary<string, obj>
    dictionary.[key] :?> string

let parseBinaryPlistString (data: byte array) key =
    let readUnsigned start count =
        let mutable value = 0UL
        for i in start .. start + count - 1 do
            value <- (value <<< 8) ||| uint64 data.[i]
        value

    let trailerStart = data.Length - 32
    let offsetIntegerSize = int data.[trailerStart + 6]
    let objectReferenceSize = int data.[trailerStart + 7]
    let objectCount = readUnsigned (trailerStart + 8) 8 |> int
    let topObject = readUnsigned (trailerStart + 16) 8 |> int
    let offsetTableOffset = readUnsigned (trailerStart + 24) 8 |> int

    let offsets =
        Array.init objectCount (fun index ->
            readUnsigned (offsetTableOffset + index * offsetIntegerSize) offsetIntegerSize |> int)

    let rec parseObject objectIndex : obj =
        let start = offsets.[objectIndex]
        let marker = int data.[start]
        let markerType = marker &&& 0xF0
        let markerInfo = marker &&& 0x0F

        let getLength initialPosition =
            if markerInfo < 0x0F then
                uint64 markerInfo, initialPosition
            else
                let integerMarker = int data.[initialPosition]
                let byteCount = 1 <<< (integerMarker &&& 0x0F)
                readUnsigned (initialPosition + 1) byteCount, initialPosition + 1 + byteCount

        match markerType with
        | 0x00 ->
            match markerInfo with
            | 0x08 -> box false
            | 0x09 -> box true
            | _ -> box null
        | 0x10 ->
            let byteCount = 1 <<< markerInfo
            box (readUnsigned (start + 1) byteCount)
        | 0x50
        | 0x70 ->
            let length, contentStart = getLength (start + 1)
            let length = int length
            if markerType = 0x70 then
                Encoding.BigEndianUnicode.GetString(data, contentStart, length * 2) |> box
            else
                Encoding.UTF8.GetString(data, contentStart, length) |> box
        | 0x60 ->
            let length, contentStart = getLength (start + 1)
            Encoding.BigEndianUnicode.GetString(data, contentStart, int length * 2) |> box
        | 0xA0 ->
            let length, contentStart = getLength (start + 1)
            Array.init (int length) (fun index ->
                let reference = readUnsigned (contentStart + index * objectReferenceSize) objectReferenceSize |> int
                parseObject reference)
            |> box
        | 0xD0 ->
            let length, contentStart = getLength (start + 1)
            let count = int length
            let result = Dictionary<string, obj>(StringComparer.Ordinal)
            for index in 0 .. count - 1 do
                let keyReference =
                    readUnsigned (contentStart + index * objectReferenceSize) objectReferenceSize |> int
                let valueReference =
                    readUnsigned (contentStart + (count + index) * objectReferenceSize) objectReferenceSize |> int
                let name = parseObject keyReference :?> string
                result.[name] <- parseObject valueReference
            box result
        | _ -> box null

    let dictionary = parseObject topObject :?> Dictionary<string, obj>
    dictionary.[key] :?> string

let readPlistString path key =
    let bytes = File.ReadAllBytes(path)
    let isBinary =
        bytes.Length >= 8
        && Encoding.ASCII.GetString(bytes, 0, 8) = "bplist00"

    if isBinary then
        parseBinaryPlistString bytes key
    else
        parseXmlPlistString bytes key

if Directory.Exists(android) then
    let manifest =
        readUtf8 (Path.Combine(android, "app", "src", "main", "AndroidManifest.xml"))
    let gradle = readUtf8 (Path.Combine(android, "app", "build.gradle.kts"))
    let androidWebview =
        readUtf8 (
            Path.Combine(
                android,
                "app",
                "src",
                "main",
                "java",
                "app",
                "tiktoklivecompanion",
                "CompanionWebView.kt"
            )
        )

    require
        (gradle.Contains("minSdk = 21") && gradle.Contains("versionName = \"0.8.2\""))
        "Android version contract"
    require (manifest.Contains("usesCleartextTraffic=\"false\"")) "Android cleartext must be disabled"
    require
        (not (androidWebview.Contains("addJavascriptInterface")))
        "insecure Android JavaScript interface"
    require
        (androidWebview.Contains("addWebMessageListener") && androidWebview.Contains("ALLOWED_ORIGIN"))
        "origin-restricted Android bridge"

    let androidLibs = Path.Combine(android, "app", "libs")
    require
        (not (Directory.Exists(androidLibs))
         || not (Directory.EnumerateFiles(androidLibs, "*.aar").Any()))
        "ShazamKit AAR must not be committed"

    require
        (File.ReadAllBytes(shared)
         = File.ReadAllBytes(
             Path.Combine(android, "app", "src", "main", "res", "raw", "webview_bridge.js")
           ))
        "Android bridge copy drift"

if Directory.Exists(ios) then
    let iosWebview =
        readUtf8 (Path.Combine(ios, "TikTokLiveCompanion", "CompanionWebView.swift"))
    let pbx =
        readUtf8 (Path.Combine(ios, "TikTokLiveCompanion.xcodeproj", "project.pbxproj"))

    require
        (iosWebview.Contains("forMainFrameOnly: false")
         && iosWebview.Contains("securityOrigin.host == \"www.tiktok.com\""))
        "origin-restricted iOS subframe bridge"
    require
        (pbx.Contains("MARKETING_VERSION = 0.8.2")
         && pbx.Contains("IPHONEOS_DEPLOYMENT_TARGET = 15.0"))
        "iOS version contract"

    let requiredSources =
        [| "StreamNameNormalizer.swift in Sources"
           "StreamNameNormalizerTests.swift in Sources"
           "MobileUIStructureTests.swift in Sources" |]

    require
        (requiredSources |> Array.forall pbx.Contains)
        "iOS source and XCTest membership"

    require
        (File.ReadAllBytes(shared)
         = File.ReadAllBytes(Path.Combine(ios, "Resources", "webview-bridge.js")))
        "iOS bridge copy drift"

    let info =
        readPlistString
            (Path.Combine(ios, "TikTokLiveCompanion", "Info.plist"))
            "CFBundleShortVersionString"
    require (info = "0.8.2") "iOS plist version"

require
    (not (filesWithExtension root "*.p8" |> Seq.any))
    "Apple private key must not be committed"

let schemaPath =
    Path.Combine(root, "plugin-source", "mobile-shared", "recognition-result.schema.json")

use schemaDocument = JsonDocument.Parse(readUtf8 schemaPath)
let sourceEnum =
    schemaDocument.RootElement
        .GetProperty("properties")
        .GetProperty("source")
        .GetProperty("enum")
        .EnumerateArray()
    |> Seq.map (fun value -> value.GetString())
    |> Seq.toArray

require
    (sourceEnum = [| "microphone"; "webview" |])
    "recognition source schema"

printfn "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"
