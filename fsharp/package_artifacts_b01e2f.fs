// abstraction-provenance: {"artifact_sha256": "85a30091edb25a48fb2ce5b43f1e4a31fd799ccdfac672a0649138266c98be85", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "fsharp"}
// package_artifacts.py — portiert nach fsharp
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.IO.Compression
open System.Text.Json
open System.Security.Cryptography
open System.Collections.Generic

let ROOT = Path.GetFullPath(Path.Combine(__dir__, ".."))
let PROJECT_ROOT = Path.GetFullPath(Path.Combine(ROOT, ".."))
let EXCLUDED_PARTS = set ["__pycache__"; ".gradle"; ".kotlin"; ".cxx"; "build"; "DerivedData"; "xcuserdata"; "Pods"]

let addTree (archive: ZipArchive) (source: string) (prefix: string) =
    let sourceInfo = DirectoryInfo(source)
    let files = 
        sourceInfo.GetFiles("*", SearchOption.AllDirectories)
        |> Array.filter (fun f -> 
            not (EXCLUDED_PARTS |> Set.exists (fun part -> f.FullName.Contains(part))) &&
            not (f.Extension = ".pyc" || f.Extension = ".aar")
        )
        |> Array.sortBy (fun f -> f.FullName)
    
    for file in files do
        let relativePath = file.FullName.Substring(source.Length).TrimStart(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar)
        let archivePath = Path.Combine(prefix, relativePath).Replace("\\", "/")
        
        use entryStream = archive.CreateEntry(archivePath).Open()
        use fileStream = file.OpenRead()
        fileStream.CopyTo(entryStream)

[<EntryPoint>]
let main argv =
    let parser = ArgumentParser.Create()
    parser.AddArgument("--output-dir", typeof<string>, required=true)
    parser.AddArgument("--android-apk", typeof<string>)
    parser.AddArgument("--android-source", typeof<string>, defaultValue=Path.Combine(PROJECT_ROOT, "mobile", "android"))
    parser.AddArgument("--ios-source", typeof<string>, defaultValue=Path.Combine(PROJECT_ROOT, "mobile", "ios"))
    parser.AddArgument("--native-shared-source", typeof<string>, defaultValue=Path.Combine(PROJECT_ROOT, "mobile", "shared"))
    
    let args = parser.Parse(argv)
    
    let outputDir = Path.GetFullPath(args.Get<string>("--output-dir"))
    Directory.CreateDirectory(outputDir) |> ignore
    
    let manifestPath = Path.Combine(ROOT, "browser-extension", "manifest.json")
    let manifestJson = File.ReadAllText(manifestPath)
    let manifest = JsonDocument.Parse(manifestJson)
    let version = manifest.RootElement.GetProperty("version").GetString()
    
    let extensionZip = Path.Combine(outputDir, $"tiktok-live-companion-extension-{version}.zip")
    let pluginZip = Path.Combine(outputDir, $"tiktok-live-companion-plugin-{version}.zip")
    let serviceZip = Path.Combine(outputDir, $"tiktok-live-companion-service-{version}.zip")
    let iosSourceZip = Path.Combine(outputDir, $"tiktok-live-companion-ios-{version}-source.zip")
    let androidSourceZip = Path.Combine(outputDir, $"tiktok-live-companion-android-{version}-source.zip")
    let androidApk = Path.Combine(outputDir, $"tiktok-live-companion-android-{version}.apk")
    let extensionDir = Path.Combine(outputDir, $"tiktok-live-companion-extension-{version}")
    let checksumFile = Path.Combine(outputDir, $"tiktok-live-companion-{version}-SHA256.txt")
    
    let resolvedExtensionDir = Path.GetFullPath(extensionDir)
    if Path.GetDirectoryName(resolvedExtensionDir) <> outputDir then
        failwith "Refusing to package outside the requested output directory"
    if Directory.Exists(extensionDir) then
        Directory.Delete(extensionDir, true)
    
    let copyDir src dst =
        Directory.CreateDirectory(dst) |> ignore
        for file in Directory.GetFiles(src, "*.*", SearchOption.AllDirectories) do
            let relPath = file.Substring(src.Length).TrimStart(Path.DirectorySeparatorChar)
            let destFile = Path.Combine(dst, relPath)
            Directory.CreateDirectory(Path.GetDirectoryName(destFile)) |> ignore
            File.Copy(file, destFile)
    
    copyDir (Path.Combine(ROOT, "browser-extension")) extensionDir
    copyDir (Path.Combine(ROOT, "companion-service")) (Path.Combine(extensionDir, "companion-service"))
    
    File.WriteAllText(
        Path.Combine(extensionDir, "Sprachdienst-reparieren.cmd"),
        "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n"
    )
    
    let packageJson = """{
  "name": "tiktok-live-companion-extension-package",
  "private": true,
  "version": "%s",
  "scripts": {
    "setup": "npm --prefix companion-service run setup --",
    "start": "npm --prefix companion-service start",
    "test": "npm --prefix companion-service test"
  }
}""" % version
    
    File.WriteAllText(Path.Combine(extensionDir, "package.json"), packageJson + "\n")
    
    use extZip = ZipFile.Open(extensionZip, ZipArchiveMode.Create)
    addTree extZip extensionDir ""
    
    use pluginZipArchive = ZipFile.Open(pluginZip, ZipArchiveMode.Create)
    addTree pluginZipArchive ROOT "tiktok-live-companion"
    
    use serviceZipArchive = ZipFile.Open(serviceZip, ZipArchiveMode.Create)
    addTree serviceZipArchive (Path.Combine(ROOT, "companion-service")) ""
    
    let iosSource = Path.GetFullPath(args.Get<string>("--ios-source"))
    let androidSource = Path.GetFullPath(args.Get<string>("--android-source"))
    if not (Directory.Exists(iosSource) && Directory.Exists(androidSource)) then
        failwith "--ios-source and --android-source must point to existing source directories"
    
    let nativeShared = Path.GetFullPath(args.Get<string>("--native-shared-source"))
    let limiterHeader = Path.Combine(nativeShared, "native", "tlc_peak_limiter.h")
    if not (File.Exists(limiterHeader)) then
        failwith "Shared native limiter source is required for both mobile source packages"
    
    use iosSourceZipArchive = ZipFile.Open(iosSourceZip, ZipArchiveMode.Create)
    addTree iosSourceZipArchive iosSource "TikTokLiveCompanion-iOS"
    addTree iosSourceZipArchive nativeShared "shared"
    
    use androidSourceZipArchive = ZipFile.Open(androidSourceZip, ZipArchiveMode.Create)
    addTree androidSourceZipArchive androidSource "TikTokLiveCompanion-Android"
    addTree androidSourceZipArchive nativeShared "shared"
    
    match args.TryGet<string>("--android-apk") with
    | Some(apkPath) ->
        let sourceApk = Path.GetFullPath(apkPath)
        if not (File.Exists(sourceApk) && Path.GetExtension(sourceApk).ToLower() = ".apk") then
            failwith "--android-apk must point to an existing APK"
        if Path.GetFullPath(sourceApk) <> Path.GetFullPath(androidApk) then
            File.Copy(sourceApk, androidApk, true)
    | None -> ()
    
    let artifacts = [
        extensionZip
        pluginZip
        serviceZip
        iosSourceZip
        androidSourceZip
    ] @ (if File.Exists(androidApk) then [androidApk] else [])
    
    let checksums = artifacts |> List.map (fun artifact ->
        use sha256 = SHA256.Create()
        use stream = File.OpenRead(artifact)
        let hash = sha256.ComputeHash(stream)
        let hex = BitConverter.ToString(hash).Replace("-", "").ToLower()
        $"{hex}  {Path.GetFileName(artifact)}"
    )
    
    File.WriteAllLines(checksumFile, checksums)
    
    let result = {| 
        extension_dir = resolvedExtensionDir
        extension_zip = Path.GetFullPath(extensionZip)
        plugin_zip = Path.GetFullPath(pluginZip)
        service_zip = Path.GetFullPath(serviceZip)
        ios_source_zip = Path.GetFullPath(iosSourceZip)
        android_source_zip = Path.GetFullPath(androidSourceZip)
        android_apk = if File.Exists(androidApk) then Path.GetFullPath(androidApk) else null
        checksum_file = Path.GetFullPath(checksumFile)
        version = version
    |}
    
    printfn "%s" (JsonSerializer.Serialize(result, JsonSerializerOptions(WriteIndented=false)))
    0
