#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "8c402f19005cef6abd1411685a48c0fa41c881d0f8357d847cf57d18ddb21781", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "ruby"}
# test_android_recovery.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'open3'
require 'minitest/autorun'

ROOT = File.expand_path('../..', __dir__)
RAW = File.join(ENV.fetch('TLC_ANDROID_ROOT', ROOT), 'mobile/android/app/src/main/res/raw')

JS_HARNESS = <<~'JS'
  function setup(ios = false) {
    let now = 10000, plays = 0, seq = 0;
    const timers = new Map(), intervals = [];
    const listeners = {}, events = [];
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
      location: { origin: 'https://www.tiktok.com', pathname: '/@creator/live' },
      crypto: {
        randomUUID: () => `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
      },
      Date: class extends Date { static now() { return now; } },
      document: {
        addEventListener(n, f) { listeners[n] = f; },
        scripts: [],
        body: { innerText: '' },
        querySelectorAll: s => s === 'video' ? [video] : [],
        querySelector: () => null
      },
      tlcBridge: { postMessage: s => events.push(JSON.parse(s)) },
      addEventListener(n, f) { listeners[n] = f; },
      postMessage(m) { events.push(m); },
      setInterval: f => { intervals.push(f); return intervals.length; },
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
    vm.runInNewContext(fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'), root);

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
JS

def run_js(expression)
  source = <<~JS
    const vm = require('node:vm');
    const fs = require('node:fs');
    const path = require('node:path');
    const raw = #{JSON.generate(RAW)};
    #{JS_HARNESS}
    const result = (() => { #{expression} })();
    console.log(JSON.stringify(result));
  JS

  stdout, stderr, status = Open3.capture3('node', '-e', source)
  raise "Node execution failed: #{stderr}" unless status.success?

  JSON.parse(stdout)
end

class TestAndroidRecovery < Minitest::Test
  def test_player_recovery_waits_configured_interval_once_and_never_touches_navigation
    result = run_js(<<~'JS')
      const s = setup();
      s.api.command('set-auto-reconnect', { enabled: true, delaySeconds: 3 });
      s.api.recover('stalled');
      const timer_count = s.timers.size;
      s.tick(2999);
      const plays_before = s.plays;
      s.tick(1);
      [timer_count, plays_before, s.plays, s.root.location.pathname];
    JS

    assert_equal [1, 0, 1, '/@creator/live'], result
  end

  def test_user_pause_and_vlc_cancel_pending_recovery
    result = run_js(<<~'JS')
      const plays = [];
      for (const cmd of ['pause', 'set-vlc-active']) {
        const s = setup();
        s.api.command('set-auto-reconnect', { enabled: true });
        s.api.recover('stalled');
        s.api.command(cmd, { active: true });
        s.tick(4000);
        plays.push(s.plays);
      }
      plays;
    JS

    assert_equal [0, 0], result
  end

  def test_media_progress_cancels_attempt_without_replacing_media
    result = run_js(<<~'JS')
      const s = setup();
      s.api.command('set-auto-reconnect', { enabled: true });
      s.api.recover('waiting');
      s.video.currentTime = 2;
      s.tick(3000);
      s.plays;
    JS

    assert_equal 0, result
  end

  def test_caption_websocket_activity_expires_independently_from_menu
    result = run_js(<<~'JS')
      const s = setup();
      s.dispatch({ type: 'caption', caption: { contents: [{ lang: 'de', text: 'test' }] } });
      const websocket = s.events.filter(x => x.type === 'caption-state').at(-1).payload.websocket;
      s.tick(16000);
      const event = s.events.filter(x => x.type === 'caption-state').at(-1);
      [websocket, event.payload.websocket, event.payload.activityTtlMs];
    JS

    assert_equal [true, false, 15000], result
  end

  def test_android_uses_byte_identical_browser_controller_and_protocol_parser
    pairs = [
      ['hook_recovery.js', 'hook-recovery.js'],
      ['recovery_hook.js', 'hook.js'],
      ['proto_main.js', 'proto-main.js']
    ]
    browser_root = ENV.fetch('TLC_BROWSER_ROOT', ROOT)
    browser = File.join(browser_root, 'plugin-source/browser-extension')

    pairs.each do |mobile, browser_file|
      assert_equal File.binread(File.join(RAW, mobile)),
                   File.binread(File.join(browser, browser_file))
    end
  end

  def test_ios_webkit_bridge_receives_correlated_recovery_observations
    result = run_js(<<~'JS')
      const s = setup(true);
      s.tick(1000);
      const observation = s.events.find(x => x.type === 'player-observation');
      s.dispatch({ type: 'caption', caption: { text: 'ios-caption' } });
      const caption = s.events.filter(x => x.type === 'caption').at(-1);
      [
        !!observation,
        observation && observation.payload.frameKind,
        observation && observation.payload.documentId,
        caption && caption.payload.text
      ];
    JS

    assert_equal true, result[0]
    assert_equal 'top', result[1]
    assert_match(/\A[a-f0-9-]{36}\z/, result[2])
    assert_equal 'ios-caption', result[3]
  end

  def test_ios_and_android_inject_identical_recovery_implementations
    ios_root = File.join(ENV.fetch('TLC_IOS_ROOT', ROOT), 'mobile/ios/Resources')
    pairs = [
      ['android_recovery.js', 'mobile-recovery.js'],
      ['hook_recovery.js', 'hook-recovery.js'],
      ['recovery_hook.js', 'recovery-hook.js'],
      ['export_privacy.js', 'export-privacy.js'],
      ['proto_main.js', 'proto-main.js'],
      ['content_core.js', 'content-core.js']
    ]

    pairs.each do |android_file, ios_file|
      assert_equal File.binread(File.join(RAW, android_file)),
                   File.binread(File.join(ios_root, ios_file))
    end
  end

  def test_connection_off_stops_companion_chat_delivery_and_on_resumes_without_touching_player
    result = run_js(<<~'JS')
      const outcomes = [];
      for (const ios of [false, true]) {
        const s = setup(ios);
        s.api.command('set-connection', { enabled: false });
        s.dispatch({ type: 'chat-message', chatMessage: { content: 'hidden from Companion' } });
        const off_count = s.events.filter(e => e.type === 'chat').length;
        s.api.command('set-connection', { enabled: true });
        s.dispatch({ type: 'chat-message', chatMessage: { content: 'visible' } });
        outcomes.push([off_count, s.events.filter(e => e.type === 'chat').length, s.plays]);
      }
      outcomes;
    JS

    assert_equal [[0, 1, 0], [0, 1, 0]], result
  end
end
