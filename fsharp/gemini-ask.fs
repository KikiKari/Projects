// abstraction-provenance: {"artifact_sha256": "476dccf54feeddb1d61d06f2b86d5245468ac46c8b5a4ee68306d287370e4649", "source_sha256": "9411ee01f75190a7b3bf9f276fc6bb624d2c943629885c1ddfc9f71a0039070e", "target_language": "fsharp"}
// gemini-ask.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway1:scripts/gemini-ask.js
// auch in: OpenClaw@gateway2:scripts/gemini-ask.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Net.Http
open System.Text
open System.Text.Json
open System.Threading.Tasks

[<EntryPoint>]
let main argv =
    // Check API key
    let apiKey = Environment.GetEnvironmentVariable "GEMINI_API_KEY"
    if String.IsNullOrEmpty apiKey then
        fprintfn stderr "Error: GEMINI_API_KEY environment variable is required"
        1
    else
        // Parse arguments
        let args = argv |> Array.toList
        let mutable prompt = ""
        let mutable modelName = Environment.GetEnvironmentVariable "GEMINI_MODEL" |> Option.defaultValue "gemini-pro"
        let mutable systemPrompt = ""

        // Check for --model flag
        let rec findModelIndex list index =
            match list with
            | "--model" :: value :: _ -> Some (index, value)
            | "-m" :: value :: _ -> Some (index, value)
            | _ :: tail -> findModelIndex tail (index + 1)
            | [] -> None

        match findModelIndex args 0 with
        | Some (index, value) ->
            modelName <- value
            args <- List.removeAt (index + 1) (List.removeAt index args)
        | None -> ()

        // Check for --system flag
        let rec findSystemIndex list index =
            match list with
            | "--system" :: value :: _ -> Some (index, value)
            | "-s" :: value :: _ -> Some (index, value)
            | _ :: tail -> findSystemIndex tail (index + 1)
            | [] -> None

        match findSystemIndex args 0 with
        | Some (index, value) ->
            systemPrompt <- value
            args <- List.removeAt (index + 1) (List.removeAt index args)
        | None -> ()

        // Check for --file flag
        let rec findFileIndex list index =
            match list with
            | "--file" :: value :: _ -> Some (index, value)
            | "-f" :: value :: _ -> Some (index, value)
            | _ :: tail -> findFileIndex tail (index + 1)
            | [] -> None

        match findFileIndex args 0 with
        | Some (index, filePath) ->
            if String.IsNullOrEmpty filePath then
                fprintfn stderr "Error: No file specified"
                1
            else
                try
                    prompt <- File.ReadAllText filePath
                    args <- List.removeAt (index + 1) (List.removeAt index args)
                with ex ->
                    fprintfn stderr "Error reading file '%s': %s" filePath ex.Message
                    1
        | None ->
            if args.Length > 0 then
                prompt <- String.Join(" ", args)
            elif not System.Console.IsInputRedirected then
                fprintfn stderr "Error: No prompt provided"
                fprintfn stderr "Usage: gemini-ask \"your question\""
                fprintfn stderr "       gemini-ask --model gemini-pro \"your question\""
                fprintfn stderr "       echo \"your question\" | gemini-ask"
                1
            else
                // Read from stdin
                let stdinReader = new StreamReader(System.Console.OpenStandardInput(), Encoding.UTF8)
                prompt <- stdinReader.ReadToEndAsync().Result
                stdinReader.Dispose()

        if String.IsNullOrWhiteSpace prompt then
            fprintfn stderr "Error: No prompt provided"
            fprintfn stderr "Usage: gemini-ask \"your question\""
            fprintfn stderr "       gemini-ask --model gemini-pro \"your question\""
            fprintfn stderr "       echo \"your question\" | gemini-ask"
            1
        else
            async {
                let! result =
                    async {
                        let client = new HttpClient()
                        let url = $"https://generativelanguage.googleapis.com/v1beta/models/{modelName}:generateContent?key={apiKey}"
                        
                        let mutable contents = [
                            {| role = "user"
                               parts = [ {| text = prompt |} ] |}
                        ]

                        if not (String.IsNullOrEmpty systemPrompt) then
                            contents <- [
                                {| role = "user"
                                   parts = [ {| text = systemPrompt |} ] |}
                                {| role = "model"
                                   parts = [ {| text = "Understood. I will follow that instruction." |} ] |}
                            ] @ contents

                        let generationConfig = 
                            {| maxOutputTokens = 8192
                               temperature = 0.7
                               topP = 0.95 |}

                        let requestBody = 
                            {| contents = contents
                               generationConfig = generationConfig |}

                        let json = JsonSerializer.Serialize(requestBody, 
                            JsonSerializerOptions(WriteIndented = false, PropertyNamingPolicy = JsonNamingPolicy.CamelCase))
                        let content = new StringContent(json, Encoding.UTF8, "application/json")

                        try
                            let! response = client.PostAsync(url, content) |> Async.AwaitTask
                            let! responseContent = response.Content.ReadAsStringAsync() |> Async.AwaitTask

                            if response.IsSuccessStatusCode then
                                let options = JsonSerializerOptions(PropertyNamingPolicy = JsonNamingPolicy.CamelCase)
                                let! resultObj = 
                                    JsonSerializer.DeserializeAsync<obj>(responseContent, options) 
                                    |> Async.AwaitTask
                                // Extract text from response
                                // Gemini API response structure: candidates[0].content.parts[0].text
                                try
                                    let jsonDoc = JsonDocument.Parse responseContent
                                    let root = jsonDoc.RootElement
                                    let candidates = root.GetProperty("candidates")
                                    if candidates.GetArrayLength() > 0 then
                                        let firstCandidate = candidates[0]
                                        let content = firstCandidate.GetProperty("content")
                                        let parts = content.GetProperty("parts")
                                        if parts.GetArrayLength() > 0 then
                                            let text = parts[0].GetProperty("text").ToString()
                                            printfn "%s" text
                                            return 0
                                        else
                                            fprintfn stderr "Error: No parts in response"
                                            return 1
                                    else
                                        fprintfn stderr "Error: No candidates in response"
                                        return 1
                                with ex ->
                                    fprintfn stderr "Error parsing response: %s" ex.Message
                                    fprintfn stderr "Raw response: %s" responseContent
                                    return 1
                            else
                                fprintfn stderr "API Error: %s" responseContent
                                if responseContent.Contains("API key") then
                                    fprintfn stderr "Make sure GEMINI_API_KEY is set correctly"
                                return 1
                        with ex ->
                            fprintfn stderr "Error: %s" ex.Message
                            if ex.Message.Contains("API key") then
                                fprintfn stderr "Make sure GEMINI_API_KEY is set correctly"
                            return 1
                    }
                return result
            } |> Async.RunSynchronously
