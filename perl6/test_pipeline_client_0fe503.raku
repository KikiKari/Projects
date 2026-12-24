#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "36633dd243ef374c44a1cc206161a53087a04a921eaf01ee98217ec1111ebf9b", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "perl6"}
# test_pipeline_client.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use Test;
use JSON::Fast;

my $pipeline = $*PROGRAM.parent
    .add('../browser-extension/pipeline-client.js')
    .absolute
    .Str;

my $driver = q:to/JS/;
const fs = require('node:fs');
const vm = require('node:vm');
const { webcrypto } = require('node:crypto');

async function main() {
  const local = {
    'tlc-settings': {
      universalCaptionApiKey: 'universal-secret',
      pairingCode: 'pair-secret'
    }
  };
  const session = {};
  const rows = new Map();
  const received = [];

  const storage = data => ({
    get: async keys => Object.fromEntries(
      (Array.isArray(keys) ? keys : [keys]).map(key => [key, data[key]])
    ),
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
        getAll: () => operation(() =>
          [...rows.values()].map(row => structuredClone(row))
        )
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
      if (url.endsWith('/events')) {
        received.push(JSON.parse(options.body));
      }
      return { ok: true, json: async () => ({ cursor: received.length }) };
    }
  });

  vm.runInContext(fs.readFileSync(process.argv[1], 'utf8'), context);

  const api = context.TLCPipelines;
  await api.start(1, 'doc-a');
  await api.start(2, 'doc-b');
  await api.publish(1, 'chat', { text: 'first' }, 'pair-secret', 'chat', 'doc-a');
  await api.start(1, 'doc-c');
  await api.publish(1, 'chat', { text: 'late' }, 'late', 'chat', 'doc-a');
  await api.publish(1, 'chat', { text: 'current' }, 'current', 'chat');

  for (let i = 0; i < 30; i++) {
    await new Promise(setImmediate);
    await api.flush();
  }

  process.stdout.write(JSON.stringify({
    rowCount: rows.size,
    received
  }));
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
JS

my $proc = run 'node', '-e', $driver, $pipeline, :out, :err;
my $output = $proc.out.slurp;
my $error = $proc.err.slurp;

is $proc.exitcode, 0, 'Node.js pipeline client completed successfully';
diag $error if $proc.exitcode != 0;

my $result = from-json($output);
is $result<rowCount>, 0, 'all queued rows were flushed';

my @chats = $result<received>.grep({
    $_<pipeline> eq 'chat' && $_<availability> eq 'available'
});
is-deeply
    @chats.map({ $_<documentId> }).Array,
    ['doc-a', 'doc-a', 'doc-c'],
    'events remain associated with their documents';

is @chats[0]<raw>, '[credential removed]', 'credentials are redacted';
ok @chats[0]<credentialsRedacted>, 'redaction is reported';

my $tab-b = $result<received>.first({ $_<documentId> eq 'doc-b' });
isnt @chats[0]<tabId>, $tab-b<tabId>, 'tabs have distinct identifiers';
is @chats[0]<clientId>, $tab-b<clientId>, 'tabs share the client identifier';

my @event-ids = $result<received>.map({ $_<eventId> });
is @event-ids.unique.elems, @event-ids.elems, 'every received event has a unique identifier';
