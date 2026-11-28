// abstraction-provenance: {"artifact_sha256": "39758d8846d12a59d1f556be5565c48bf6076ad52ef4a73a0049c69f2d261122", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "fsharp"}
// package_artifacts.py — portiert nach fsharp
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#r "nuget: System.Text.Json"
#r "nuget: System.CommandLine"
#r "nuget: System.IO.Compression.ZipFile"

open System
open System.IO
open System.IO.Compression
open System.Text
open System.Text.Json
open System.Text.Json.Nodes
open System.Security.Cryptography
open System.CommandLine
open System.CommandLine.Invocation

let ROOT = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
let PROJECT_ROOT = Path.GetFullPath(Path.Combine(ROOT, ".."))
let EXCLUDED_PARTS = set ["__pycache__"; ".gradle"; ".kotlin"; ".cxx"; "build"; "DerivedData"; "xcuserdata"; "Pods"]

let addTree (archive: ZipArchive) (source: string) (prefix: string) =
    let sourceInfo = DirectoryInfo(source)
    if sourceInfo.Exists then
        sourceInfo.GetFiles("*", SearchOption.AllDirectories)
        |> Array.filter (fun file ->
            not (EXCLUDED_PARTS |> Set.exists (fun part -> file.FullName.Contains(part))) &&
            not (file.Extension = ".pyc" || file.Extension = ".aar")
        )
        |> Array.iter (fun file ->
            let relativePath = file.FullName.Substring(source.Length + 1)
            let archivePath = 
                if String.IsNullOrEmpty(prefix) then relativePath
                else Path.Combine(prefix, relativePath)
                |> Path.ReplaceDirectorySeparatorChar('/')
            
            use entryStream = archive.CreateEntry(archivePath).Open()
            use fileStream = file.OpenRead()
            fileStream.CopyTo(entryStream)
        )

let createZipWithTree (zipPath: string) (source: string) (prefix: string) =
    use archive = ZipFile.Open(zipPath, ZipArchiveMode.Create)
    addTree archive source prefix

[<EntryPoint>]
let main argv =
    let outputDirOption = Option<DirectoryInfo>("--output-dir", IsRequired = true)
    let androidApkOption = Option<FileInfo>("--android-apk")
    let androidSourceOption = Option<DirectoryInfo>("--android-source", defaultValue = DirectoryInfo(Path.Combine(PROJECT_ROOT, "mobile", "android")))
    let iosSourceOption = Option<DirectoryInfo>("--ios-source", defaultValue = DirectoryInfo(Path.Combine(PROJECT_ROOT, "mobile", "ios")))
    let nativeSharedSourceOption = Option<DirectoryInfo>("--native-shared-source", defaultValue = DirectoryInfo(Path.Combine(PROJECT_ROOT, "mobile", "shared")))
    
    let command = RootCommand()
    command.AddOption(outputDirOption)
    command.AddOption(androidApkOption)
    command.AddOption(androidSourceOption)
    command.AddOption(iosSourceOption)
    command.AddOption(nativeSharedSourceOption)
    
    command.SetHandler(fun outputDir androidApk androidSource iosSource nativeSharedSource ->
        Directory.CreateDirectory(outputDir.FullName) |> ignore
        
        let manifestPath = Path.Combine(ROOT, "browser-extension", "manifest.json")
        let manifestJson = File.ReadAllText(manifestPath)
        let manifest = JsonNode.Parse(manifestJson).AsObject()
        let version = manifest.["version"].ToString()
        
        let extensionZip = Path.Combine(outputDir.FullName, $"tiktok-live-companion-extension-{version}.zip")
        let pluginZip = Path.Combine(outputDir.FullName, $"tiktok-live-companion-plugin-{version}.zip")
        let serviceZip = Path.Combine(outputDir.FullName, $"tiktok-live-companion-service-{version}.zip")
        let iosSourceZip = Path.Combine(outputDir.FullName, $"tiktok-live-companion-ios-{version}-source.zip")
        let androidSourceZip = Path.Combine(outputDir.FullName, $"tiktok-live-companion-android-{version}-source.zip")
        let androidApkPath = Path.Combine(outputDir.FullName, $"tiktok-live-companion-android-{version}.apk")
        let extensionDir = Path.Combine(outputDir.FullName, $"tiktok-live-companion-extension-{version}")
        let checksumFile = Path.Combine(outputDir.FullName, $"tiktok-live-companion-{version}-SHA256.txt")
        
        if Directory.Exists(extensionDir) then
            Directory.Delete(extensionDir, true)
        
        let browserExtensionSource = Path.Combine(ROOT, "browser-extension")
        CopyDirectory(browserExtensionSource, extensionDir, true)
        
        let companionServiceSource = Path.Combine(ROOT, "companion-service")
        let companionServiceDest = Path.Combine(extensionDir, "companion-service")
        CopyDirectory(companionServiceSource, companionServiceDest, true)
        
        let repairScriptPath = Path.Combine(extensionDir, "Sprachdienst-reparieren.cmd")
        File.WriteAllText(repairScriptPath, "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n", Encoding.UTF8)
        
        let packageJson = """{
  "name": "tiktok-live-companion-extension-package",
  "private": true,
  "version": "{version}",
  "scripts": {
    "setup": "npm --prefix companion-service run setup --",
    "start": "npm --prefix companion-service start",
    "test": "npm --prefix companion-service test"
  }
}
""".Replace("{version}", version)
        File.WriteAllText(Path.Combine(extensionDir, "package.json"), packageJson, Encoding.UTF8)
        
        createZipWithTree extensionZip extensionDir ""
        createZipWithTree pluginZip ROOT "tiktok-live-companion"
        createZipWithTree serviceZip (Path.Combine(ROOT, "companion-service")) ""
        
        if not (Directory.Exists(iosSource.FullName)) || not (Directory.Exists(androidSource.FullName)) then
            failwith "--ios-source and --android-source must point to existing source directories"
        
        let nativeLimiterHeader = Path.Combine(nativeSharedSource.FullName, "native", "tlc_peak_limiter.h")
        if not (File.Exists(nativeLimiterHeader)) then
            failwith "Shared native limiter source is required for both mobile source packages"
        
        use iosArchive = ZipFile.Open(iosSourceZip, ZipArchiveMode.Create)
        addTree iosArchive iosSource.FullName "TikTokLiveCompanion-iOS"
        addTree iosArchive nativeSharedSource.FullName "shared"
        
        use androidArchive = ZipFile.Open(androidSourceZip, ZipArchiveMode.Create)
        addTree androidArchive androidSource.FullName "TikTokLiveCompanion-Android"
        addTree androidArchive nativeSharedSource.FullName "shared"
        
        if androidApk <> null then
            if not (File.Exists(androidApk.FullName)) || Path.GetExtension(androidApk.FullName).ToLower() <> ".apk" then
                failwith "--android-apk must point to an existing APK"
            if Path.GetFullPath(androidApk.FullName) <> Path.GetFullPath(androidApkPath) then
                File.Copy(androidApk.FullName, androidApkPath, true)
        
        let artifacts = [
            extensionZip
            pluginZip
            serviceZip
            iosSourceZip
            androidSourceZip
        ] @ (if File.Exists(androidApkPath) then [androidApkPath] else [])
        
        let checksums = 
            artifacts
            |> List.map (fun artifact ->
                use sha256 = SHA256.Create()
                use stream = File.OpenRead(artifact)
                let hash = sha256.ComputeHash(stream)
                let hex = BitConverter.ToString(hash).Replace("-", "").ToLowerInvariant()
                $"{hex}  {Path.GetFileName(artifact)}"
            )
        
        File.WriteAllLines(checksumFile, checksums, Encoding.UTF8)
        
        let result = JsonObject()
        result.Add("extension_dir", JsonValue.Create(extensionDir))
        result.Add("extension_zip", JsonValue.Create(extensionZip))
        result.Add("plugin_zip", JsonValue.Create(pluginZip))
        result.Add("service_zip", JsonValue.Create(serviceZip))
        result.Add("ios_source_zip", JsonValue.Create(iosSourceZip))
        result.Add("android_source_zip", JsonValue.Create(androidSourceZip))
        result.Add("android_apk", JsonValue.Create(if File.Exists(androidApkPath) then androidApkPath else null))
        result.Add("checksum_file", JsonValue.Create(checksumFile))
        result.Add("version", JsonValue.Create(version))
        
        Console.WriteLine(result.ToJsonString())
        0
    , outputDirOption, androidApkOption, androidSourceOption, iosSourceOption, nativeSharedSourceOption)
    
    command.Invoke(argv)

and CopyDirectory(sourceDir: string, destinationDir: string, recursive: bool) =
    let dir = DirectoryInfo(sourceDir)
    if not dir.Exists then
        raise (DirectoryNotFoundException($"Source directory does not exist: {dir.FullName}"))
    
    Directory.CreateDirectory(destinationDir) |> ignore
    
    dir.GetFiles()
    |> Array.iter (fun file -> 
        let targetFilePath = Path.Combine(destinationDir, file.Name)
        file.CopyTo(targetFilePath, true) |> ignore)
    
    if recursive then
        dir.GetDirectories()
        |> Array.iter (fun subDir -> 
            CopyDirectory(subDir.FullName, Path.Combine(destinationDir, subDir.Name), true))

// Extension method to replace directory separator char
type Path with
    static member ReplaceDirectorySeparatorChar(path: string) =
        path.Replace(Path.DirectorySeparatorChar, '/')
