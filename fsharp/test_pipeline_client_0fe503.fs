// abstraction-provenance: {"artifact_sha256": "5f0a763401de31da2f9d203b2479388cdb8e9c784f2c92e02e50256479081701", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "fsharp"}
// test_pipeline_client.cjs — portiert nach fsharp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.Json

let private nodeHarness =
    """
const fs = require('node:fs');
const vm = require('node:vm');
const { webcrypto } = require('node:crypto');

function client(sourcePath) {
  const local = { 'tlc-settings': { universalCaptionApiKey: 'universal-secret', pairingCode: 'pair-secret' } };
  const session = {}, rows = new Map(), received = [];
  const storage = data => ({
    get: async keys => Object.fromEntries((Array.isArray(keys) ? keys : [keys]).map(key => [key, data[key]])),
    set: async values => Object.assign(data, structuredClone(values))
  });
  const database = {
    transaction() {
      const tx = {};
      const operation = fn => {
        const req = {};
        setImmediate(() => {
          req.result = fn();
          req.onsuccess?.();
          setImmediate(() => tx.oncomplete?.());
        });
        return req;
      };
      tx.objectStore = () => ({
        put: row => operation(() => rows.set(row.eventId, structuredClone(row))),
        delete: id => operation(() => rows.delete(id)),
        getAll: () => operation(() => [...rows.values()].map(row => structuredClone(row)))
      });
      return tx;
    }
  };
  const indexedDB = {
    open() {
      const req = {};
      setImmediate(() => {
        req.result = database;
        req.onsuccess();
      });
      return req;
    }
  };
  const context = vm.createContext({
    crypto: webcrypto,
    indexedDB,
    AbortSignal,
    console,
    chrome: {
      storage: { local: storage(local), session: storage(session) },
      runtime: { id: 'self' },
      alarms: { create() {}, onAlarm: { addListener() {} } }
    },
    fetch: async (url, options) => {
      if (url.endsWith('/events')) received.push(JSON.parse(options.body));
      return { ok: true, json: async () => ({ cursor: received.length }) };
    }
  });
  vm.runInContext(fs.readFileSync(sourcePath, 'utf8'), context);
  return { api: context.TLCPipelines, local, session, received, rows };
}

async function main() {
  const chunks = [];
  for await (const chunk of process.stdin) chunks.push(chunk);
  const operations = JSON.parse(Buffer.concat(chunks).toString('utf8'));
  const c = client(process.argv[1]);

  for (const operation of operations) {
    await c.api[operation.method](...operation.args);
  }

  for (let i = 0; i < 30; i++) {
    await new Promise(setImmediate);
    await c.api.flush();
  }

  process.stdout.write(JSON.stringify({ rowsSize: c.rows.size, received: c.received }));
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
"""

let private assertEqual name expected actual =
    if expected <> actual then
        failwithf "%s: expected %A, got %A" name expected actual

let private property name (element: JsonElement) =
    element.GetProperty(name)

let private runTest () =
    let sourcePath =
        Path.GetFullPath(
            Path.Combine(__SOURCE_DIRECTORY__, "../browser-extension/pipeline-client.js")
        )

    let operations =
        """
[
  {"method":"start","args":[1,"doc-a"]},
  {"method":"start","args":[2,"doc-b"]},
  {"method":"publish","args":[1,"chat",{"text":"first"},"pair-secret","chat","doc-a"]},
  {"method":"start","args":[1,"doc-c"]},
  {"method":"publish","args":[1,"chat",{"text":"late"},"late","chat","doc-a"]},
  {"method":"publish","args":[1,"chat",{"text":"current"},"current","chat"]}
]
"""

    let startInfo = ProcessStartInfo("node")
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardInput <- true
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    startInfo.ArgumentList.Add("-e")
    startInfo.ArgumentList.Add(nodeHarness)
    startInfo.ArgumentList.Add(sourcePath)

    use process = new Process()
    process.StartInfo <- startInfo

    if not (process.Start()) then
        failwith "Could not start Node.js."

    let outputTask = process.StandardOutput.ReadToEndAsync()
    let errorTask = process.StandardError.ReadToEndAsync()
    process.StandardInput.Write(operations)
    process.StandardInput.Close()
    process.WaitForExit()

    let output = outputTask.Result
    let errorOutput = errorTask.Result

    if process.ExitCode <> 0 then
        failwithf "Node.js test harness failed: %s" errorOutput

    use result = JsonDocument.Parse(output)
    let root = result.RootElement

    assertEqual "queued rows" 0 (property "rowsSize" root).GetInt32()

    let received =
        (property "received" root).EnumerateArray()
        |> Seq.toArray

    let chats =
        received
        |> Array.filter (fun row ->
            (property "pipeline" row).GetString() = "chat"
            && (property "availability" row).GetString() = "available")

    let documentIds =
        chats
        |> Array.map (fun row -> (property "documentId" row).GetString())

    assertEqual "chat document IDs" [| "doc-a"; "doc-a"; "doc-c" |] documentIds
    assertEqual "redacted raw value" "[credential removed]" (property "raw" chats[0]).GetString()
    assertEqual "credentials redacted" JsonValueKind.True (property "credentialsRedacted" chats[0]).ValueKind

    let documentB =
        received
        |> Array.find (fun row -> (property "documentId" row).GetString() = "doc-b")

    assertEqual "different tab IDs" false (property "tabId" chats[0]).ToString() = (property "tabId" documentB).ToString()
    assertEqual "shared client ID" (property "clientId" chats[0]).ToString() (property "clientId" documentB).ToString()

    let eventIds =
        received
        |> Array.map (fun row -> (property "eventId" row).GetString())

    assertEqual "unique event IDs" eventIds.Length (eventIds |> Array.distinct |> Array.length)

let test name body =
    body ()
    printfn "ok - %s" name

test "one key, two tabs, reload and delayed old-document events stay separate" runTest
