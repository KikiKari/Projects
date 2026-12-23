// abstraction-provenance: {"artifact_sha256": "9b6c5ac4dc9ef003f0182d2197e1a5f5ce09fb029673d1b009be01e9cae6f39a", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "java"}
// test_android_recovery.cjs — portiert nach java
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;

public final class TestAndroidRecovery {
    private static final String NODE_TESTS = """
        const assert = require('node:assert/strict');
        const vm = require('node:vm');
        const fs = require('node:fs');
        const path = require('node:path');

        const raw = path.resolve(
          process.env.TLC_ANDROID_ROOT || path.resolve(process.cwd(), '../..'),
          'mobile/android/app/src/main/res/raw'
        );

        function setup(ios = false) {
          let now = 10000;
          let plays = 0;
          let seq = 0;
          const timers = new Map();
          const intervals = [];
          const listeners = {};
          const events = [];

          const video = {
            clientWidth: 100,
            clientHeight: 100,
            currentTime: 1,
            paused: false,
            ended: false,
            readyState: 4,
            dataset: {},
            addEventListener(n, f) { listeners[n] = f; },
            play: async () => { plays++; },
            textTracks: []
          };

          const root = {
            location: {
              origin: 'https://www.tiktok.com',
              pathname: '/@creator/live'
            },
            crypto: {
              randomUUID: () =>
                `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
            },
            Date: class extends Date {
              static now() { return now; }
            },
            document: {
              addEventListener(n, f) { listeners[n] = f; },
              scripts: [],
              body: { innerText: '' },
              querySelectorAll: s => s === 'video' ? [video] : [],
              querySelector: () => null
            },
            tlcBridge: {
              postMessage: s => events.push(JSON.parse(s))
            },
            addEventListener(n, f) { listeners[n] = f; },
            postMessage(m) { events.push(m); },
            setInterval: f => {
              intervals.push(f);
              return intervals.length;
            },
            clearInterval() {},
            setTimeout: (f, ms) => {
              const id = ++seq;
              timers.set(id, { f, at: now + ms });
              return id;
            },
            clearTimeout: id => timers.delete(id)
          };

          if (ios) {
            delete root.tlcBridge;
            root.webkit = {
              messageHandlers: {
                tlcBridge: { postMessage: m => events.push(m) }
              }
            };
          }

          root.top = root;
          vm.runInNewContext(
            fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'),
            root
          );

          return {
            dispatch(data) {
              listeners.message({
                source: vm.runInNewContext('globalThis', root),
                origin: root.location.origin,
                data: { source: 'tiktok-live-companion', ...data }
              });
            },
            root,
            video,
            events,
            timers,
            get plays() { return plays; },
            tick(ms) {
              now += ms;
              for (const f of intervals) f();
              for (const [id, timer] of [...timers]) {
                if (timer.at <= now) {
                  timers.delete(id);
                  timer.f();
                }
              }
            },
            api: root.TLC_MOBILE_RECOVERY
          };
        }

        function test(name, fn) {
          fn();
          console.log(`PASS ${name}`);
        }

        test('player recovery waits configured interval once and never touches navigation', () => {
          const s = setup();
          s.api.command('set-auto-reconnect', { enabled: true, delaySeconds: 3 });
          s.api.recover('stalled');
          assert.equal(s.timers.size, 1);
          s.tick(2999);
          assert.equal(s.plays, 0);
          s.tick(1);
          assert.equal(s.plays, 1);
          assert.equal(s.root.location.pathname, '/@creator/live');
        });

        test('user pause and VLC cancel pending recovery', () => {
          for (const cmd of ['pause', 'set-vlc-active']) {
            const s = setup();
            s.api.command('set-auto-reconnect', { enabled: true });
            s.api.recover('stalled');
            s.api.command(cmd, { active: true });
            s.tick(4000);
            assert.equal(s.plays, 0);
          }
        });

        test('media progress cancels attempt without replacing media', () => {
          const s = setup();
          s.api.command('set-auto-reconnect', { enabled: true });
          s.api.recover('waiting');
          s.video.currentTime = 2;
          s.tick(3000);
          assert.equal(s.plays, 0);
        });

        test('caption websocket activity expires independently from menu', () => {
          const s = setup();
          s.dispatch({
            type: 'caption',
            caption: { contents: [{ lang: 'de', text: 'test' }] }
          });
          assert.equal(
            s.events.filter(x => x.type === 'caption-state').at(-1).payload.websocket,
            true
          );
          s.tick(16000);
          const event = s.events.filter(x => x.type === 'caption-state').at(-1);
          assert.equal(event.payload.websocket, false);
          assert.equal(event.payload.activityTtlMs, 15000);
        });

        test('iOS WebKit bridge receives correlated recovery observations', () => {
          const s = setup(true);
          s.tick(1000);
          const event = s.events.find(x => x.type === 'player-observation');
          assert.ok(event);
          assert.equal(event.payload.frameKind, 'top');
          assert.match(event.payload.documentId, /^[a-f0-9-]{36}$/);
          s.dispatch({ type: 'caption', caption: { text: 'ios-caption' } });
          assert.equal(
            s.events.filter(x => x.type === 'caption').at(-1).payload.text,
            'ios-caption'
          );
        });

        test('Connection off stops Companion chat delivery, on resumes without touching player', () => {
          for (const ios of [false, true]) {
            const s = setup(ios);
            s.api.command('set-connection', { enabled: false });
            s.dispatch({
              type: 'chat-message',
              chatMessage: { content: 'hidden from Companion' }
            });
            assert.equal(s.events.filter(e => e.type === 'chat').length, 0);
            s.api.command('set-connection', { enabled: true });
            s.dispatch({
              type: 'chat-message',
              chatMessage: { content: 'visible' }
            });
            assert.equal(s.events.filter(e => e.type === 'chat').length, 1);
            assert.equal(s.plays, 0);
          }
        });
        """;

    public static void main(String[] args) throws Exception {
        Path root = repositoryRoot();
        Path raw = root.resolve("mobile/android/app/src/main/res/raw");
        Path browser = Path.of(
            System.getenv().getOrDefault("TLC_BROWSER_ROOT", root.toString()),
            "plugin-source/browser-extension"
        );
        Path ios = Path.of(
            System.getenv().getOrDefault("TLC_IOS_ROOT", root.toString()),
            "mobile/ios/Resources"
        );

        assertFilesEqual(raw.resolve("hook_recovery.js"), browser.resolve("hook-recovery.js"));
        assertFilesEqual(raw.resolve("recovery_hook.js"), browser.resolve("hook.js"));
        assertFilesEqual(raw.resolve("proto_main.js"), browser.resolve("proto-main.js"));

        assertFilesEqual(raw.resolve("android_recovery.js"), ios.resolve("mobile-recovery.js"));
        assertFilesEqual(raw.resolve("hook_recovery.js"), ios.resolve("hook-recovery.js"));
        assertFilesEqual(raw.resolve("recovery_hook.js"), ios.resolve("recovery-hook.js"));
        assertFilesEqual(raw.resolve("export_privacy.js"), ios.resolve("export-privacy.js"));
        assertFilesEqual(raw.resolve("proto_main.js"), ios.resolve("proto-main.js"));
        assertFilesEqual(raw.resolve("content_core.js"), ios.resolve("content-core.js"));

        runNodeTests(root);
    }

    private static Path repositoryRoot() {
        String configuredRoot = System.getenv("TLC_ANDROID_ROOT");
        if (configuredRoot != null && !configuredRoot.isBlank()) {
            return Path.of(configuredRoot).toAbsolutePath().normalize();
        }

        Path current = Path.of("").toAbsolutePath().normalize();
        for (Path candidate = current; candidate != null; candidate = candidate.getParent()) {
            if (Files.isRegularFile(candidate.resolve(
                "mobile/android/app/src/main/res/raw/android_recovery.js"
            ))) {
                return candidate;
            }
        }

        return current.resolve("../..").normalize();
    }

    private static void assertFilesEqual(Path first, Path second) throws IOException {
        byte[] firstBytes = Files.readAllBytes(first);
        byte[] secondBytes = Files.readAllBytes(second);
        if (!java.util.Arrays.equals(firstBytes, secondBytes)) {
            throw new AssertionError("Files differ: " + first + " and " + second);
        }
    }

    private static void runNodeTests(Path root) throws IOException, InterruptedException {
        ProcessBuilder builder = new ProcessBuilder("node", "-e", NODE_TESTS);
        builder.directory(root.toFile());
        builder.environment().put("TLC_ANDROID_ROOT", root.toString());
        builder.redirectErrorStream(true);

        Process process = builder.start();
        ByteArrayOutputStream output = new ByteArrayOutputStream();
        process.getInputStream().transferTo(output);
        int exitCode = process.waitFor();
        String result = output.toString(StandardCharsets.UTF_8);

        if (exitCode != 0) {
            throw new AssertionError("Node-based recovery tests failed:\n" + result);
        }
        System.out.print(result);
    }
}
