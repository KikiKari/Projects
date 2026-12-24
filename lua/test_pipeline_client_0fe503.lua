#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "c2a63d1408848f70d55b17b0c6603fb872929a8d19a9c38564064ae4c31e3e45", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "lua"}
-- test_pipeline_client.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local source = debug.getinfo(1, "S").source
local scriptPath = source:sub(1, 1) == "@" and source:sub(2) or source
local directory = scriptPath:match("^(.*[/\\])") or ""
local pipelinePath = directory .. "../browser-extension/pipeline-client.js"

local function shellQuote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local helper = [=[
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { webcrypto } = require('node:crypto');

function client() {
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
  vm.runInContext(fs.readFileSync(process.argv[2], 'utf8'), context);
  return { api: context.TLCPipelines, local, session, received, rows };
}

async function main() {
  const c = client();
  await c.api.start(1, 'doc-a');
  await c.api.start(2, 'doc-b');
  await c.api.publish(1, 'chat', { text: 'first' }, 'pair-secret', 'chat', 'doc-a');
  await c.api.start(1, 'doc-c');
  await c.api.publish(1, 'chat', { text: 'late' }, 'late', 'chat', 'doc-a');
  await c.api.publish(1, 'chat', { text: 'current' }, 'current', 'chat');
  for (let i = 0; i < 30; i++) {
    await new Promise(setImmediate);
    await c.api.flush();
  }

  const chats = c.received.filter(row => row.pipeline === 'chat' && row.availability === 'available');
  const b = c.received.find(row => row.documentId === 'doc-b');
  const uniqueEventIds = new Set(c.received.map(row => row.eventId)).size;

  console.log(`rows=${c.rows.size}`);
  console.log(`chatDocuments=${chats.map(row => row.documentId).join(',')}`);
  console.log(`firstRaw=${chats[0]?.raw}`);
  console.log(`firstCredentialsRedacted=${chats[0]?.credentialsRedacted}`);
  console.log(`differentTabIds=${chats[0]?.tabId !== b?.tabId}`);
  console.log(`sameClientIds=${chats[0]?.clientId === b?.clientId}`);
  console.log(`eventCount=${c.received.length}`);
  console.log(`uniqueEventIds=${uniqueEventIds}`);
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
]=]

local helperPath = os.tmpname()
local helperFile, writeError = io.open(helperPath, "w")
assert(helperFile, writeError)
helperFile:write(helper)
helperFile:close()

local command = "node " .. shellQuote(helperPath) .. " " .. shellQuote(pipelinePath) .. " 2>&1"
local pipe = io.popen(command, "r")
assert(pipe, "Could not start Node.js")
local output = pipe:read("*a")
local succeeded = pipe:close()
os.remove(helperPath)
assert(succeeded, output)

local values = {}
for line in output:gmatch("[^\r\n]+") do
  local key, value = line:match("^([^=]+)=(.*)$")
  if key then
    values[key] = value
  end
end

assert(values.rows == "0", "Expected no rows to remain in storage")
assert(values.chatDocuments == "doc-a,doc-a,doc-c", "Unexpected chat document IDs")
assert(values.firstRaw == "[credential removed]", "Expected credentials to be redacted")
assert(values.firstCredentialsRedacted == "true", "Expected the redaction flag to be set")
assert(values.differentTabIds == "true", "Expected the tabs to have different IDs")
assert(values.sameClientIds == "true", "Expected both tabs to share a client ID")
assert(values.eventCount == values.uniqueEventIds, "Expected every received event ID to be unique")
