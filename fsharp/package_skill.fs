// abstraction-provenance: {"artifact_sha256": "d1613eac5b90b5be895489e81e0e5f24cd7487fa295e27b3e6bca654c78d05be", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "fsharp"}
// package_skill.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

module PackageSkill

open System
open System.IO
open System.IO.Compression
open QuickValidate

let private isWithin (path: string) (root: string) =
    try
        let relPath = Path.GetRelativePath(root, path)
        not (relPath.StartsWith "..")
    with
    | _ -> false

let packageSkill (skillPath: string) (outputDir: string option) =
    let skillPath = Path.GetFullPath(skillPath)

    // Validate skill folder exists
    if not (Directory.Exists(skillPath)) then
        printfn "[ERROR] Skill folder not found: %s" skillPath
        None
    elif not (File.Exists(Path.Combine(skillPath, "SKILL.md"))) then
        printfn "[ERROR] SKILL.md not found in %s" skillPath
        None
    else
        // Run validation before packaging
        printfn "Validating skill..."
        match validateSkill skillPath with
        | (false, message) ->
            printfn "[ERROR] Validation failed: %s" message
            printfn "   Please fix the validation errors before packaging."
            None
        | (true, message) ->
            printfn "[OK] %s\n" message
            
            // Determine output location
            let skillName = Path.GetFileName(skillPath)
            let outputPath = 
                match outputDir with
                | Some dir -> 
                    Directory.CreateDirectory(dir) |> ignore
                    Path.GetFullPath(dir)
                | None -> Directory.GetCurrentDirectory()
            
            let skillFilename = Path.Combine(outputPath, sprintf "%s.skill" skillName)
            
            let excludedDirs = set [".git"; ".svn"; ".hg"; "__pycache__"; "node_modules"]
            
            try
                using (new ZipArchive(File.Open(skillFilename, FileMode.Create), ZipArchiveMode.Create)) (fun zip ->
                    let files = Directory.GetFiles(skillPath, "*", SearchOption.AllDirectories)
                    for file in files do
                        let relPath = Path.GetRelativePath(skillPath, file)
                        let relParts = relPath.Split(Path.DirectorySeparatorChar)
                        
                        // Skip if any part is in excluded dirs
                        if not (Array.exists (fun part -> Set.contains part excludedDirs) relParts) then
                            // Security: never follow or package symlinks
                            let fileInfo = FileInfo(file)
                            if fileInfo.Attributes &&& FileAttributes.ReparsePoint = enum 0 then
                                let resolvedFile = Path.GetFullPath(file)
                                if not (isWithin resolvedFile skillPath) then
                                    printfn "[ERROR] File escapes skill root: %s" file
                                    failwith "File escape detected"
                                
                                // If output lives under skill_path, avoid writing archive into itself
                                if resolvedFile <> Path.GetFullPath(skillFilename) then
                                    let entryName = Path.Combine(skillName, relPath)
                                    let entry = zip.CreateEntry(entryName)
                                    use src = File.OpenRead(file)
                                    use dest = entry.Open()
                                    src.CopyTo(dest)
                                    printfn "  Added: %s" entryName
                                else
                                    printfn "[WARN] Skipping output archive: %s" file
                            else
                                printfn "[WARN] Skipping symlink: %s" file
                )
                
                printfn "\n[OK] Successfully packaged skill to: %s" skillFilename
                Some skillFilename
            with
            | ex -> 
                printfn "[ERROR] Error creating .skill file: %s" ex.Message
                None

[<EntryPoint>]
let main argv =
    if Array.length argv < 1 then
        printfn "Usage: package_skill <path/to/skill-folder> [output-directory]"
        printfn "\nExample:"
        printfn "  package_skill skills/public/my-skill"
        printfn "  package_skill skills/public/my-skill ./dist"
        1
    else
        let skillPath = argv.[0]
        let outputDir = if Array.length argv > 1 then Some argv.[1] else None
        
        printfn "Packaging skill: %s" skillPath
        match outputDir with
        | Some dir -> printfn "   Output directory: %s" dir
        | None -> ()
        printfn ""
        
        match packageSkill skillPath outputDir with
        | Some _ -> 0
        | None -> 1
