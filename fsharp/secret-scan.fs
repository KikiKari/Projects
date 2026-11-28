// abstraction-provenance: {"artifact_sha256": "556f3727b01bb48ee565fc6170f81ea6d9b84136a87d8aff002e658fcc08bfa3", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "fsharp"}
// secret-scan.mjs — portiert nach fsharp
// Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text.RegularExpressions

let root = Path.GetDirectoryName(Path.GetDirectoryName(__SOURCE_DIRECTORY__))
let skipped = set [
    "node_modules"
    ".next"
    ".git"
    ".pytest_cache"
    "__pycache__"
    "media-production/raw"
    "media-production/private"
]
let patterns = [
    Regex(@"sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}")
    Regex(@"(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}")
    Regex(@"ELEVENLABS_API_KEY\s*=\s*[""]?[A-Za-z0-9]{20,}")
    Regex(@"WAVESPEED_API_KEY\s*=\s*[""]?[A-Za-z0-9]{20,}")
]
let findings = ResizeArray<string>()

let rec walk (dirPath: string) (relative: string) =
    async {
        try
            let! entries = Directory.EnumerateFileSystemEntries(dirPath) |> Async.AwaitTask
            for entry in entries do
                let entryName = Path.GetFileName(entry)
                let rel = Path.Combine(relative, entryName)
                
                // Skip .env files except .env.example and directories/files in skipped set
                if not (entryName = ".env" || 
                        (entryName.StartsWith(".env.") && entryName <> ".env.example") ||
                        skipped.Contains(rel) ||
                        (rel.Split(Path.DirectorySeparatorChar) |> Array.exists (fun part -> skipped.Contains(part))))
                then
                    let! isDir = File.GetAttributes(entry).HasFlag(FileAttributes.Directory) |> async.Return
                    if isDir then
                        do! walk entry rel
                    else
                        let fileInfo = FileInfo(entry)
                        if fileInfo.Length < 2_000_000L then
                            try
                                use reader = new StreamReader(entry)
                                let! content = reader.ReadToEndAsync() |> Async.AwaitTask
                                if patterns |> List.exists (fun pattern -> pattern.IsMatch(content)) then
                                    findings.Add(rel)
                            with _ -> ()
        with _ -> ()
    }

[<EntryPoint>]
let main argv =
    Async.RunSynchronously(walk root "")
    
    if findings.Count > 0 then
        let uniqueFindings = findings |> Seq.distinct |> String.concat ", "
        eprintfn $"Secret-Scan fehlgeschlagen: {uniqueFindings}"
        1
    else
        printfn "Secret-Scan bestanden."
        0
