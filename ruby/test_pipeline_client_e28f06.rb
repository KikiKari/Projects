#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "b9b6d40eaadb59f0095b17df0b22206c6ff5c737a9be58a4675ecb1cd3b5cf36", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "ruby"}
# test_pipeline_client.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

require 'minitest/autorun'
require 'open3'
require 'json'

class PipelineClientTest < Minitest::Test
  def test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate
    client_path = File.expand_path('../browser-extension/pipeline-client.js', __dir__)

    script = <<~'JS'
      const fs = require('node:fs');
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
        vm.runInContext(fs.readFileSync(process.env.PIPELINE_CLIENT_PATH, 'utf8'), context);
        return { api: context.TLCPipelines, local, session, received, rows };
      }

      (async () => {
        try {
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
          process.stdout.write(JSON.stringify({ rowsSize: c.rows.size, received: c.received }));
        } catch (error) {
          console.error(error && error.stack || error);
          process.exit(1);
        }
      })();
    JS

    stdout, stderr, status = Open3.capture3(
      { 'PIPELINE_CLIENT_PATH' => client_path },
      'node',
      stdin_data: script
    )

    assert status.success?, stderr
    result = JSON.parse(stdout)

    assert_equal 0, result['rowsSize']

    chats = result['received'].select do |row|
      row['pipeline'] == 'chat' && row['availability'] == 'available'
    end

    assert_equal ['doc-a', 'doc-a', 'doc-c'], chats.map { |row| row['documentId'] }
    assert_equal '[credential removed]', chats[0]['raw']
    assert_equal true, chats[0]['credentialsRedacted']

    b = result['received'].find { |row| row['documentId'] == 'doc-b' }
    refute_nil b
    refute_equal chats[0]['tabId'], b['tabId']
    assert_equal chats[0]['clientId'], b['clientId']
    assert_equal result['received'].map { |row| row['eventId'] }.uniq.size, result['received'].length
  end
end
