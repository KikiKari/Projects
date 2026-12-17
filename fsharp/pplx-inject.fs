// abstraction-provenance: {"artifact_sha256": "9322bbd71cd3e88fe6d789588f3342dadb9fbcffa236083fad1648784092efab", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "fsharp"}
// pplx-inject.mjs — portiert nach fsharp
// Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text.Json

// Inject a perplexity.ai web session (the __Secure-next-auth.session-token
// cookie exported from a local browser) into the codespace vault, so the
// extension daemon authenticates as Pro without a browser/Cloudflare login.
//
// Usage: PERPLEXITY_VAULT_PASSPHRASE=... PPLX_DIST=<dist> dotnet run pplx-inject.fsx <cookies-file>
// (normally invoked by pplx-refresh.sh, which resolves passphrase + dist)
//
// Input file may be: a bare JWT token, a raw "Cookie:" header string, or a
// JSON array (Cookie-Editor / Playwright export).

let profile = Environment.GetEnvironmentVariable "PERPLEXITY_PROFILE" |> Option.ofObj |> Option.defaultValue "codespace"
let email = Environment.GetEnvironmentVariable "PPLX_EMAIL" |> Option.ofObj |> Option.defaultValue "KarimKiki@gmx.de"

let args = Environment.GetCommandLineArgs()
if args.Length < 3 then
    eprintfn "usage: dotnet run pplx-inject.fsx <cookies-file>"
    exit 1

let file = args.[2]

// --- locate the perplexity-user-mcp dist and its Vault / profile chunks ---
let mutable dist = Environment.GetEnvironmentVariable "PPLX_DIST"

if String.IsNullOrEmpty(dist) || not (Directory.Exists dist) then
    try
        let output = 
            Process.Start(
                ProcessStartInfo(
                    FileName = "bash",
                    Arguments = "-c \"find \\\"$HOME/.npm/_npx\\\" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1\"",
                    RedirectStandardOutput = true,
                    UseShellExecute = false
                )
            )
        output.WaitForExit()
        dist <- output.StandardOutput.ReadToEnd().Trim()
    with _ -> ()

if String.IsNullOrEmpty(dist) || not (Directory.Exists dist) then
    eprintfn "cannot locate perplexity-user-mcp/dist (set PPLX_DIST)"
    exit 1

// Resolve chunks by following the package's own imports in a stable entry file.
// esbuild minifies class/function names, so we trust the runner's import map.
let chunkFor (symbol: string) (entries: string list) =
    let rec loop = function
        | [] -> null
        | entry :: rest ->
            let path = Path.Combine(dist, entry)
            if File.Exists path then
                let src = File.ReadAllText path
                let pattern = @"import\s*\{([^}]*)\}\s*from\s*\""(\.\/chunk-[^\""]+\.mjs)\"""
                let regex = Regex(pattern, RegexOptions.Compiled)
                let mutable m = regex.Match src
                let mutable found = false
                while m.Success && not found do
                    let names = m.Groups.[1].Value.Split ',' 
                                |> Array.map (fun s -> s.Trim().Split([| "as" |], StringSplitOptions.RemoveEmptyEntries) 
                                                    |> Array.map (fun s -> s.Trim()) 
                                                    |> Array.head) 
                                |> Array.filter (fun s -> not (String.IsNullOrEmpty s))
                    if Array.contains symbol names then
                        found <- true
                        Some (Path.Combine(dist, m.Groups.[2].Value.Substring(2)))
                    else
                        m <- m.NextMatch()
                if found then m.Value else loop rest
            else
                loop rest
    loop entries

let vaultChunk = chunkFor "Vault" ["manual-login-runner.mjs"; "login-runner.mjs"; "cli.mjs"]
let profChunk = chunkFor "getProfilePaths" ["manual-login-runner.mjs"; "login-runner.mjs"; "cli.mjs"]

if isNull vaultChunk || isNull profChunk then
    eprintfn "could not locate Vault/profile chunks in dist"
    exit 1

// Dynamically load F# assemblies from the chunks (requires .NET runtime and proper module loading)
// Since F# cannot directly import ES modules, we simulate the behavior by calling Node.js
// via a helper script or by assuming the chunks are compiled into .NET assemblies.
// For this port, we assume the chunks are available as .NET assemblies named like the JS chunks.
// In practice, you'd need to compile the JS chunks to .NET (e.g., via Jering.Javascript.NodeJS)
// or provide equivalent .NET implementations.

// For demonstration, we define stub types to represent the expected API.
// In a real scenario, replace these with actual .NET implementations or interop.

type Vault() =
    member _.Set(profile: string, key: string, value: string) = async {
        // Simulate setting vault data
        let vaultDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "perplexity-user-mcp", "vaults", profile)
        Directory.CreateDirectory vaultDir |> ignore
        let vaultFile = Path.Combine(vaultDir, key + ".json")
        File.WriteAllText(vaultFile, value)
    } |> Async.StartAsTask

type ProfilePaths = {
    dir: string
    modelsCache: string
    reinit: string
}

let getProfilePaths (profile: string) =
    let baseDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "perplexity-user-mcp", "profiles", profile)
    {
        dir = baseDir
        modelsCache = Path.Combine(baseDir, "models-cache.json")
        reinit = Path.Combine(baseDir, "reinit")
    }

let recordLoginSuccess (profile: string) (loginInfo: obj) =
    let loginFile = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
        "perplexity-user-mcp", "profiles", profile, "login-success.json"
    )
    let json = JsonSerializer.Serialize(loginInfo, JsonSerializerOptions(PropertyNamingPolicy = null))
    File.WriteAllText(loginFile, json)

// --- parse the cookie input (token / header / JSON) ---
let text = File.ReadAllText file |> String.Trim
let raw =
    if text.StartsWith("[") || text.StartsWith("{") then
        try
            let json = JsonDocument.Parse text
            let root = json.RootElement
            if root.ValueKind = JsonValueKind.Array then
                root.EnumerateArray()
                |> Seq.map (fun elem ->
                    let name = if elem.TryGetProperty("name", &name) then name.ToString() else null
                    let value = if elem.TryGetProperty("value", &value) then value.ToString() else null
                    { Name = name; Value = value })
                |> Seq.toArray
            else
                if root.TryGetProperty("cookies", &cookiesElem) && cookiesElem.ValueKind = JsonValueKind.Array then
                    cookiesElem.EnumerateArray()
                    |> Seq.map (fun elem ->
                        let name = if elem.TryGetProperty("name", &name) then name.ToString() else null
                        let value = if elem.TryGetProperty("value", &value) then value.ToString() else null
                        { Name = name; Value = value })
                    |> Seq.toArray
                else
                    eprintfn "expected a JSON array of cookies"
                    exit 1
        with ex ->
            eprintfn "JSON parse error: %s" ex.Message
            exit 1
    elif text.StartsWith("eyJ") && not (text.Contains("=")) && not (text.Contains(";")) then
        [| { Name = "__Secure-next-auth.session-token"; Value = text } |]
    else
        text.Split([| "; " |], StringSplitOptions.RemoveEmptyEntries)
        |> Array.choose (fun kv ->
            let i = kv.IndexOf('=')
            if i < 0 then None
            else Some { Name = kv.[0..i-1].Trim(); Value = kv.[i+1..].Trim() })

let normSameSite (s: string) =
    let v = (s |> Option.ofObj |> Option.defaultValue "").ToLowerInvariant()
    if v = "no_restriction" || v = "none" then "None"
    elif v = "strict" then "Strict"
    else "Lax"

type Cookie = {
    Name: string
    Value: string
    Domain: string
    Path: string
    Expires: int64
    HttpOnly: bool
    Secure: bool
    SameSite: string
}

let cookies =
    raw
    |> Array.filter (fun c -> not (String.IsNullOrEmpty c.Name) && not (String.IsNullOrEmpty c.Value))
    |> Array.filter (fun c ->
        match c.Domain with
        | null | "" -> true
        | d -> d.Contains("perplexity.ai"))
    |> Array.map (fun c ->
        let domain =
            match c.Domain with
            | null | "" -> ".perplexity.ai"
            | d when d.Contains("perplexity") -> d
            | _ -> ".perplexity.ai"
        let expires =
            match c.Expires with
            | null -> -1L
            | e -> Convert.ToInt64 e
        {
            Name = c.Name
            Value = c.Value
            Domain = domain
            Path = c.Path |> Option.ofObj |> Option.defaultValue "/"
            Expires = expires
            HttpOnly = c.HttpOnly |> Option.ofObj |> Option.defaultValue false
            Secure = c.Secure |> Option.ofObj |> Option.defaultValue true
            SameSite = normSameSite (c.SameSite |> Option.ofObj |> Option.defaultValue "")
        })

let names = cookies |> Array.map (fun c -> c.Name)
printfn "Parsed %d perplexity.ai cookies: %s" cookies.Length (String.Join(", ", names))
if not (Array.exists (fun n -> n.StartsWith("__Secure-next-auth.session-token")) names) then
    eprintfn "WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate."

let paths = getProfilePaths profile
Directory.CreateDirectory paths.dir |> ignore

let vault = Vault()
vault.Set(profile, "cookies", JsonSerializer.Serialize(cookies, JsonSerializerOptions(PropertyNamingPolicy = null))) |> ignore
vault.Set(profile, "email", email) |> ignore

if not (File.Exists paths.modelsCache) then
    File.WriteAllText(paths.modelsCache, """{"models":{}}""")

recordLoginSuccess profile { tier = "pro"; loginMode = "manual"; lastLogin = DateTime.UtcNow.ToString("o") }
File.WriteAllText(paths.reinit, DateTime.Now.Ticks.ToString())

printfn "OK: injected %d cookie(s) into vault profile '%s'." cookies.Length profile
