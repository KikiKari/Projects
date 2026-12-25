// abstraction-provenance: {"artifact_sha256": "dc9d59772464dc0f6c47463accf0d1105c769a6f1e3fc956d0fb112ff0f1629e", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "fsharp"}
// verify-downloads.py — portiert nach fsharp
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Security.Cryptography
open System.Text
open System.Text.Json
open System.Threading.Tasks
open System.IO.Compression
open Microsoft.Extensions.CommandLineUtils

[<RequireQualifiedAccess>]
module VerifyDownloads =

    let sha256 (data: byte[]) =
        use hasher = SHA256.Create()
        hasher.ComputeHash(data) |> BitConverter.ToString >> fun hex -> hex.Replace("-", "").ToLowerInvariant()

    let readAllText path = File.ReadAllText(path, Encoding.UTF8)
    let readAllBytes path = File.ReadAllBytes(path)
    let writeAllText path (content: string) = File.WriteAllText(path, content, Encoding.UTF8)

    let jsonOptions = JsonSerializerOptions(PropertyNamingPolicy = null, WriteIndented = true)

    let verifyArtifact (httpClient: HttpClient) (baseUrl: string) (root: DirectoryInfo) (expected: string) (name: string) =
        async {
            let url = sprintf "%s/downloads/%s" (baseUrl.TrimEnd('/')) name
            use! response = httpClient.GetAsync(url)
            response.EnsureSuccessStatusCode() |> ignore
            let! data = response.Content.ReadAsByteArrayAsync()
            let actual = sha256 data
            let expectedPath = root.FullName @@ "public" @@ "downloads" @@ name
            let expectedBytes = readAllBytes expectedPath
            if actual <> expected || data <> expectedBytes then
                raise (Exception (sprintf "HTTP artifact mismatch: %s" name))
            
            use archive = new ZipArchive(new MemoryStream(data))
            let corrupt = archive.Entries |> Seq.tryFind (fun e -> e.Length = 0L && e.FullName <> "")
            match corrupt with
            | Some _ -> raise (Exception (sprintf "Corrupt archive: %s" name))
            | None ->
                if archive.Entries |> Seq.exists (fun e -> e.FullName = "manifest.json") then
                    use manifestStream = archive.GetEntry("manifest.json").Open()
                    use reader = new StreamReader(manifestStream, Encoding.UTF8)
                    let manifestJson = reader.ReadToEnd()
                    let manifest = JsonDocument.Parse(manifestJson)
                    let version = manifest.RootElement.GetProperty("version").GetString()
                    if version <> "0.8.2" then
                        raise (Exception "Wrong extension version")
                    
                    let sources = [ "background.js"; "content.js"; "sidepanel.js"; "sidepanel.html" ]
                    for source in sources do
                        let entry = archive.GetEntry(source)
                        if entry = null then
                            raise (Exception (sprintf "Missing source file: %s" source))
                        use sourceStream = entry.Open()
                        use ms = new MemoryStream()
                        sourceStream.CopyTo(ms)
                        let sourceBytes = ms.ToArray()
                        let expectedSourcePath = root.Parent.FullName @@ "plugin-source" @@ "browser-extension" @@ source
                        let expectedSourceBytes = readAllBytes expectedSourcePath
                        if sourceBytes <> expectedSourceBytes then
                            raise (Exception (sprintf "Extension source mismatch: %s" source))
            
            return { Name = name; Sha256 = actual; Bytes = data.Length; Verified = true }
        }

    [<CLI>]
    [<EntryPoint>]
    let main argv =
        let app = new CommandLineApplication(false)
        app.Name <- "verify-downloads"
        let baseUrlArg = app.Option("--base-url <URL>", "Base URL for downloads", CommandOptionType.SingleValue)
        let reportArg = app.Option("--report <PATH>", "Path to write JSON report", CommandOptionType.SingleValue)
        
        app.OnExecute(fun _ ->
            if baseUrlArg.HasValue() && reportArg.HasValue() then
                let baseUrl = baseUrlArg.Value()
                let reportPath = reportArg.Value()
                
                let scriptDir = __SOURCE_DIRECTORY__
                let root = DirectoryInfo(scriptDir).Parent.Parent
                let checksumPath = root.FullName @@ "public" @@ "downloads" @@ "tiktok-live-companion-0.8.2-SHA256.txt"
                
                let lines = readAllText checksumPath |> String.Split('\n') |> Array.filter (fun s -> not (String.IsNullOrWhiteSpace s))
                
                let results = 
                    [ for line in lines do
                        let parts = line.Split([| "  " |], StringSplitOptions.None)
                        if parts.Length <> 2 then
                            raise (Exception (sprintf "Invalid checksum line: %s" line))
                        let expected, name = parts.[0], parts.[1]
                        yield (expected, name) ]
                    |> List.map (fun (expected, name) -> verifyArtifact (new HttpClient()) baseUrl root expected name)
                    |> Async.Sequential
                    |> Async.RunSynchronously
                
                let report = 
                    {| base_url = baseUrl
                       artifacts = results |}
                
                let reportJson = JsonSerializer.Serialize(report, jsonOptions)
                writeAllText reportPath reportJson
                Console.WriteLine(reportJson)
                0
            else
                app.ShowHelp()
                1
        )
        
        app.Execute(argv)
