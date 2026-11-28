// abstraction-provenance: {"artifact_sha256": "dc72168e44c14e3058e5d3cdfc8d1a558bff8eefc6f07bc7e7de19680e0f1d03", "source_sha256": "3e3cdceba2daa893e260551c8c5f09937f94be1153307185c7fc7c24c0896750", "target_language": "fsharp"}
// quick_validate.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/quick_validate.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text.RegularExpressions
open FSharp.Data

let MAX_SKILL_NAME_LENGTH = 64

// Helper to extract frontmatter from markdown content
let _extract_frontmatter (content: string) : string option =
    let lines = content.Split([| '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries)
    if lines.Length < 3 || lines.[0].Trim() <> "---" then
        None
    else
        let endIndex = Array.findIndex (fun line -> line.Trim() = "---") lines.[1..]
        if endIndex >= 0 then
            Some(String.concat "\n" lines.[1..endIndex])
        else
            None

// Simple YAML-like parser for basic key-value pairs
let _parseSimpleFrontmatter (frontmatterText: string) : Map<string, string> option =
    let mutable result = Map.empty
    let mutable currentKey: string option = None

    for line in frontmatterText.Split([| '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries) do
        let trimmed = line.Trim()
        if not (String.IsNullOrWhiteSpace(trimmed)) && not (trimmed.StartsWith("#")) then
            let isIndented = line.Length > 0 && Char.IsWhiteSpace(line.[0])
            if isIndented then
                match currentKey with
                | Some key ->
                    let currentValue = result.[key]
                    result <- result.Add(key, if String.IsNullOrEmpty(currentValue) then trimmed else currentValue + "\n" + trimmed)
                | None -> ()
            else
                if trimmed.Contains(":") then
                    let parts = trimmed.Split(':', 2)
                    let key = parts.[0].Trim()
                    let mutable value = parts.[1].Trim()
                    if (value.StartsWith("\"") && value.EndsWith("\"")) || 
                       (value.StartsWith("'") && value.EndsWith("'")) then
                        value <- value.Substring(1, value.Length - 2)
                    result <- result.Add(key, value)
                    currentKey <- Some key
                else
                    () // Invalid line
    Some(result)

// Validate the skill directory
let validateSkill (skillPath: string) : bool * string =
    let skillDir = DirectoryInfo(skillPath)
    let skillMdFile = Path.Combine(skillDir.FullName, "SKILL.md")

    if not (File.Exists(skillMdFile)) then
        false, "SKILL.md not found"
    else
        try
            let content = File.ReadAllText(skillMdFile)
            match _extract_frontmatter content with
            | None -> false, "Invalid frontmatter format"
            | Some fmText ->
                let frontmatter =
                    try
                        // Try parsing with YamlDotNet if available
                        YamlParser.Parse(fmText) |> Some
                    with
                    | _ ->
                        // Fallback to simple parser
                        _parseSimpleFrontmatter fmText

                match frontmatter with
                | None -> false, "Invalid YAML in frontmatter: unsupported syntax without PyYAML installed"
                | Some fm ->
                    let allowedProperties = set ["name"; "description"; "license"; "allowed-tools"; "metadata"]
                    let unexpectedKeys = Set.difference (fm.Keys |> Set.ofSeq) allowedProperties
                    if not (Set.isEmpty unexpectedKeys) then
                        let allowedList = String.concat ", " (Set.toList allowedProperties |> List.sort)
                        let unexpectedList = String.concat ", " (Set.toList unexpectedKeys |> List.sort)
                        false, $"Unexpected key(s) in SKILL.md frontmatter: {unexpectedList}. Allowed properties are: {allowedList}"
                    else
                        if not (fm.ContainsKey "name") then
                            false, "Missing 'name' in frontmatter"
                        elif not (fm.ContainsKey "description") then
                            false, "Missing 'description' in frontmatter"
                        else
                            let name = fm.["name"].Trim()
                            if not (Regex.IsMatch(name, @"^[a-z0-9-]+$")) then
                                false, $"Name '{name}' should be hyphen-case (lowercase letters, digits, and hyphens only)"
                            elif name.StartsWith("-") || name.EndsWith("-") || name.Contains("--") then
                                false, $"Name '{name}' cannot start/end with hyphen or contain consecutive hyphens"
                            elif name.Length > MAX_SKILL_NAME_LENGTH then
                                false, $"Name is too long ({name.Length} characters). Maximum is {MAX_SKILL_NAME_LENGTH} characters."
                            else
                                let description = fm.["description"].Trim()
                                if description.Contains("<") || description.Contains(">") then
                                    false, "Description cannot contain angle brackets (< or >)"
                                elif description.Length > 1024 then
                                    false, $"Description is too long ({description.Length} characters). Maximum is 1024 characters."
                                else
                                    true, "Skill is valid!"
        with
        | ex -> false, $"Could not read SKILL.md: {ex.Message}"

[<EntryPoint>]
let main argv =
    if argv.Length <> 1 then
        printfn "Usage: dotnet run --project <skill_directory>"
        1
    else
        let valid, message = validateSkill argv.[0]
        printfn "%s" message
        if valid then 0 else 1
