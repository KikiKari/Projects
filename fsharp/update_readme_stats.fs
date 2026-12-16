// abstraction-provenance: {"artifact_sha256": "5d17cfd18d6260be01278ade6a1064adf856bc7ad652e821f596a096d9095cab", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "fsharp"}
// update_readme_stats.py — portiert nach fsharp
// Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Text.Json
open System.Text.RegularExpressions

[<Literal>]
let API_BASE = "https://clawhub.ai/api/v1"

type SkillInfo = {
    Downloads: int
    Version: string
    Security: string
}

type SkillData = {
    Skill: JsonElement
    LatestVersion: JsonElement
    Moderation: JsonElement option
}

let SKILLS = 
    [ ("Cluster Gateway", "cluster-gateway")
      ("MCP Tool Utils", "mcp-tool-utils")
      ("Reports Creator", "reports-creator")
      ("Relay Node", "relay-node")
      ("JSON Utils", "json-utils")
      ("Log Collector", "log-collector")
      ("TikTok Live Monitor", "tiktok-live-monitor")
      ("Doc Scraper", "doc-scraper")
      ("Workspace Database Manager", "workspace-database-manager")
      ("Scripting Utils", "scripting-utils") ]

let getToken () =
    Environment.GetEnvironmentVariable("CLAWHUB_TOKEN") |> Option.ofObj |> Option.defaultValue ""

let fetchSkill (slug: string) (token: string) =
    async {
        use client = new HttpClient()
        let url = $"{API_BASE}/skills/{slug}"
        let request = HttpRequestMessage(HttpMethod.Get, url)
        if not (String.IsNullOrEmpty token) then
            request.Headers.Add("Authorization", $"Bearer {token}")
        request.Headers.Accept.ParseAdd("application/json")
        
        try
            use! response = client.SendAsync(request) |> Async.AwaitTask
            response.EnsureSuccessStatusCode() |> ignore
            let! content = response.Content.ReadAsStringAsync() |> Async.AwaitTask
            let options = JsonSerializerOptions(PropertyNamingPolicy = JsonNamingPolicy.CamelCase)
            let doc = JsonDocument.Parse(content, options)
            let root = doc.RootElement
            
            let skill = root.GetProperty("skill")
            let latestVersion = root.GetProperty("latestVersion")
            let moderation = 
                if root.TryGetProperty("moderation", &moderationElement) then
                    Some moderationElement
                else
                    None
            
            return { Skill = skill; LatestVersion = latestVersion; Moderation = moderation }
        with ex ->
            raise (Exception($"Failed to fetch skill '{slug}': {ex.Message}"))
    }

let parseSkill (data: SkillData) =
    let skill = data.Skill
    let stats = 
        if skill.TryGetProperty("stats", &statsElement) then statsElement
        else JsonElement.ParseValue("{}")
    
    let version = 
        if data.LatestVersion.TryGetProperty("version", &versionElement) then
            versionElement.GetString()
        else "1.0.0"
    
    let downloads = 
        if stats.TryGetProperty("downloads", &downloadsElement) then
            downloadsElement.GetInt32()
        else 0
    
    let security =
        match data.Moderation with
        | None -> "✅ Pass"
        | Some modElement ->
            if modElement.TryGetProperty("isMalwareBlocked", &blockedElement) && blockedElement.GetBoolean() then
                "🚫 Blocked"
            else
                "🔍 Review"
    
    {
        Downloads = downloads
        Version = if not (version.StartsWith "v") then $"v{version}" else version
        Security = security
    }

[<EntryPoint>]
let main _ =
    let token = getToken ()
    let mutable errors = 0
    let stats = System.Collections.Generic.Dictionary<string, SkillInfo>()
    
    for (name, slug) in SKILLS do
        async {
            try
                let! data = fetchSkill slug token
                let s = parseSkill data
                stats.[slug] <- s
                printfn $"  OK  {slug}: {s.Downloads} downloads, {s.Version}, {s.Security}"
            with ex ->
                fprintfn stderr $"  ERR {slug}: {ex.Message}"
                errors <- errors + 1
        } |> Async.RunSynchronously
    
    if stats.Count = 0 then
        fprintfn stderr "No data fetched — aborting."
        exit 1
    
    let readmePath = "README.md"
    let content = File.ReadAllText readmePath
    
    let mutable newContent = content
    for (name, slug) in SKILLS do
        if stats.ContainsKey slug then
            let dl = stats.[slug].Downloads
            let pattern = $@"(\|\s*\[?{Regex.Escape name}\]?[^|]*\|[^|]*\|)\s*\d+\s*(\|)"
            let replacement = @"\g<1> " + dl.ToString() + " \g<2>"
            let newContentTemp = Regex.Replace(newContent, pattern, replacement, RegexOptions.IgnoreCase)
            if newContentTemp <> newContent then
                newContent <- newContentTemp
                printfn $"  Updated: {name} -> {dl}"
    
    File.WriteAllText(readmePath, newContent)
    printfn $"Done: {stats.Count} skills, {errors} errors."
    0
