// abstraction-provenance: {"artifact_sha256": "c2ab2e70a6e4f3cf3c70445e051494d779a465ade3bfc7312434f493d8400db7", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "fsharp"}
// test_mobile_projects.py — portiert nach fsharp
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text.Json

let ROOT = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, "..", ".."))
let IOS = Path.Combine(ROOT, "mobile", "ios")
let ANDROID = Path.Combine(ROOT, "mobile", "android")
let SHARED = Path.Combine(ROOT, "plugin-source", "mobile-shared", "webview-bridge.js")

let require (condition: bool) (message: string) =
    if not condition then
        failwith message

let readAllText path = File.ReadAllText(path, Text.Encoding.UTF8)

let readAllBytes path = File.ReadAllBytes(path)

let inline (=~) (input: string) (pattern: string) = input.Contains(pattern)

let inline containsAll (input: string) (patterns: string list) = 
    patterns |> List.forall (fun pattern -> input =~ pattern)

// Android checks
if Directory.Exists(ANDROID) then
    let manifestPath = Path.Combine(ANDROID, "app", "src", "main", "AndroidManifest.xml")
    let gradlePath = Path.Combine(ANDROID, "app", "build.gradle.kts")
    let webViewPath = Path.Combine(ANDROID, "app", "src", "main", "java", "app", "tiktoklivecompanion", "CompanionWebView.kt")
    let manifest = readAllText manifestPath
    let gradle = readAllText gradlePath
    let androidWebView = readAllText webViewPath
    
    require ("minSdk = 21" =~ gradle && "versionName = \"0.8.2\"" =~ gradle) "Android version contract"
    require ("usesCleartextTraffic=\"false\"" =~ manifest) "Android cleartext must be disabled"
    require (not ("addJavascriptInterface" =~ androidWebView)) "insecure Android JavaScript interface"
    require ("addWebMessageListener" =~ androidWebView && "ALLOWED_ORIGIN" =~ androidWebView) "origin-restricted Android bridge"
    
    let aarFiles = Directory.GetFiles(Path.Combine(ANDROID, "app", "libs"), "*.aar")
    require (Array.isEmpty aarFiles) "ShazamKit AAR must not be committed"
    
    let androidBridgePath = Path.Combine(ANDROID, "app", "src", "main", "res", "raw", "webview-bridge.js")
    require ((readAllBytes SHARED) = (readAllBytes androidBridgePath)) "Android bridge copy drift"

// iOS checks
if Directory.Exists(IOS) then
    let iosWebViewPath = Path.Combine(IOS, "TikTokLiveCompanion", "CompanionWebView.swift")
    let pbxPath = Path.Combine(IOS, "TikTokLiveCompanion.xcodeproj", "project.pbxproj")
    let iosWebView = readAllText iosWebViewPath
    let pbx = readAllText pbxPath
    
    require ("forMainFrameOnly: false" =~ iosWebView && "securityOrigin.host == \"www.tiktok.com\"" =~ iosWebView) "origin-restricted iOS subframe bridge"
    require ("MARKETING_VERSION = 0.8.2" =~ pbx && "IPHONEOS_DEPLOYMENT_TARGET = 15.0" =~ pbx) "iOS version contract"
    
    let requiredMembers = [
        "StreamNameNormalizer.swift in Sources"
        "StreamNameNormalizerTests.swift in Sources"
        "MobileUIStructureTests.swift in Sources"
    ]
    require (containsAll pbx requiredMembers) "iOS source and XCTest membership"
    
    let iosBridgePath = Path.Combine(IOS, "Resources", "webview-bridge.js")
    require ((readAllBytes SHARED) = (readAllBytes iosBridgePath)) "iOS bridge copy drift"
    
    let infoPlistPath = Path.Combine(IOS, "TikTokLiveCompanion", "Info.plist")
    use stream = File.OpenRead(infoPlistPath)
    let info = System.Xml.XmlDocument()
    info.Load(stream)
    let versionNode = info.SelectSingleNode("//key[text()='CFBundleShortVersionString']/following-sibling::string")
    require (versionNode.InnerText = "0.8.2") "iOS plist version"

// Check for Apple private keys
let p8Files = Directory.GetFiles(ROOT, "*.p8", SearchOption.AllDirectories)
require (Array.isEmpty p8Files) "Apple private key must not be committed"

// Schema check
let schemaPath = Path.Combine(ROOT, "plugin-source", "mobile-shared", "recognition-result.schema.json")
let schemaContent = readAllText schemaPath
let schema = JsonDocument.Parse(schemaContent).RootElement
let sourceEnum = schema.GetProperty("properties").GetProperty("source").GetProperty("enum")
let enumValues = [ for v in sourceEnum.EnumerateArray() -> v.GetString() ]

require (enumValues = ["microphone"; "webview"]) "recognition source schema"

printfn "PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions"
