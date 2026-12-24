// abstraction-provenance: {"artifact_sha256": "1b550a399f67f8e9ee305d73127d54ee56067076dc16d9897c9bc35935d3626b", "source_sha256": "994fedde2bf4a37dd0a1c17fabe831ffea24f9660e322a06d93e42b0e44a96a7", "target_language": "fsharp"}
// test_scanner_limits.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_scanner_limits.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_scanner_limits.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.Json

let rec ancestors directory =
    seq {
        if not (String.IsNullOrWhiteSpace directory) then
            yield directory
            let parent = Directory.GetParent(directory)
            if not (isNull parent) then
                yield! ancestors parent.FullName
    }

let findRoot () =
    let starts =
        [ Directory.GetCurrentDirectory(); AppContext.BaseDirectory ]
        |> Seq.distinct

    starts
    |> Seq.collect ancestors
    |> Seq.distinct
    |> Seq.tryFind (fun directory ->
        File.Exists(Path.Combine(directory, "browser-extension", "content.js"))
        && File.Exists(Path.Combine(directory, "mobile-shared", "webview-bridge.js")))
    |> Option.defaultWith (fun () -> failwith "Could not locate the source files.")

let worker =
    """
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

(async () => {
  const input = JSON.parse(fs.readFileSync(0, "utf8"));
  const updates = [];
  const cards = Array.from({ length: 301 }, (_, i) => ({
    handle: "creator" + i,
    card: { scrollIntoView() {}, dispatchEvent() {} }
  }));
  const run = {
    limit: input.limit,
    sourceUrl: "https://www.tiktok.com/@creator/live",
    runId: "test",
    cancelled: false
  };

  const context = vm.createContext({
    root: {},
    scrollX: 0,
    scrollY: 0,
    innerHeight: 800,
    location: { href: run.sourceUrl },
    Date,
    MouseEvent: class {},
    setTimeout: fn => { fn(); return 1; },
    window: {
      scrollX: 0,
      scrollY: 0,
      innerHeight: 800,
      scrollTo() {},
      scrollBy() {}
    },
    scrollTo() {},
    scrollBy() {},
    activeRecommendationScan: run,
    RECOMMENDATION_SCAN_MAX_ROUNDS: 12,
    RECOMMENDATION_SCAN_MAX_MS: 45000,
    core: require(path.join(input.root, "browser-extension/content-core.js")),
    recommendationCards: () => cards,
    recommendationItem: (element, position) => ({
      handle: element.handle,
      position,
      title: "x".repeat(300)
    }),
    text: String,
    emit: (type, payload) => updates.push(structuredClone(payload)),
    emitRecommendationProgress: async (scanRun, status, items) =>
      updates.push(structuredClone({ status, items }))
  });

  vm.runInContext(input.code, context);
  await context.scanRecommendations(run);
  const result = updates.at(-1);
  process.stdout.write(JSON.stringify({
    status: result.status,
    items: result.items
  }));
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
"""

[<EntryPoint>]
let main _ =
    try
        let root = findRoot ()

        let sources =
            [ ("browser-extension/content.js", "  function explicitCardSummary", true)
              ("mobile-shared/webview-bridge.js", "  function primaryVideo", false) ]

        let scanStart = "  async function scanRecommendations(run)"
        let limits = [ 1; 50; 51; 299; 300; 301 ]

        for (file, ending, _browser) in sources do
            let source = File.ReadAllText(Path.Combine(root, file))
            let startIndex = source.IndexOf(scanStart, StringComparison.Ordinal)

            if startIndex < 0 then
                failwithf "Could not find the scanner in %s." file

            let endIndex = source.IndexOf(ending, startIndex, StringComparison.Ordinal)

            if endIndex < 0 then
                failwithf "Could not find the scanner end marker in %s." file

            let code = source.Substring(startIndex, endIndex - startIndex)

            if code.Length <= 100 then
                failwithf "Extracted scanner code is too short in %s." file

            for n in limits do
                let expectedCount = min n 300

                let input =
                    JsonSerializer.Serialize(
                        {| code = code
                           limit = expectedCount
                           root = root |}
                    )

                let startInfo = ProcessStartInfo("node")
                startInfo.UseShellExecute <- false
                startInfo.RedirectStandardInput <- true
                startInfo.RedirectStandardOutput <- true
                startInfo.RedirectStandardError <- true
                startInfo.ArgumentList.Add("-e")
                startInfo.ArgumentList.Add(worker)

                use process = new Process()
                process.StartInfo <- startInfo

                if not (process.Start()) then
                    failwith "Could not start Node.js."

                process.StandardInput.Write(input)
                process.StandardInput.Close()

                let output = process.StandardOutput.ReadToEnd()
                let errorOutput = process.StandardError.ReadToEnd()
                process.WaitForExit()

                if process.ExitCode <> 0 then
                    failwithf "Node.js scanner test failed: %s" errorOutput

                use result = JsonDocument.Parse(output)
                let resultRoot = result.RootElement
                let status = resultRoot.GetProperty("status").GetString()
                let items = resultRoot.GetProperty("items")
                let itemCount = items.GetArrayLength()

                if status <> "complete" then
                    failwithf "Expected status 'complete', received %A." status

                if itemCount <> expectedCount then
                    failwithf "Expected %d items, received %d." expectedCount itemCount

                let lastPosition =
                    items.EnumerateArray()
                    |> Seq.last
                    |> fun item -> item.GetProperty("position").GetInt32()

                if lastPosition <> expectedCount then
                    failwithf "Expected final position %d, received %d." expectedCount lastPosition

            printfn "PASS synthetic production scan loop: %s; 1,50,51,299,300,301" file

        0
    with error ->
        Console.Error.WriteLine(error.Message)
        1
