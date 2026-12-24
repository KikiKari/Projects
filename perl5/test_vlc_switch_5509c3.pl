#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "6762a33dfee593c729ea3e4355fdf7c00e92c9acf87f181d624e5d19c08db4d7", "source_sha256": "5509c3f8082855c1156d5b7f40fdad26f36afaf7b98e1cefc8c496907457bc4d", "target_language": "perl5"}
# test_vlc_switch.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use FindBin qw($Bin);
use File::Spec;
use JSON::PP qw(encode_json);

sub read_file {
    my ($path) = @_;
    open my $fh, '<:encoding(UTF-8)', $path
        or die "Cannot read $path: $!";
    local $/;
    my $content = <$fh>;
    close $fh or die "Cannot close $path: $!";
    return $content;
}

sub assert_match {
    my ($text, $pattern, $message) = @_;
    die "Assertion failed: $message\n" unless $text =~ $pattern;
}

sub assert_no_match {
    my ($text, $pattern, $message) = @_;
    die "Assertion failed: $message\n" if $text =~ $pattern;
}

my $content_path = File::Spec->catfile($Bin, '..', 'browser-extension', 'content.js');
my $background_path = File::Spec->catfile($Bin, '..', 'browser-extension', 'background.js');
my $panel_path = File::Spec->catfile($Bin, '..', 'browser-extension', 'sidepanel.js');

my $source = read_file($content_path);
my $background = read_file($background_path);
my $panel = read_file($panel_path);

my $normal_start = index($background, 'async function openNormalLive(');
my $normal_end = index($background, 'chrome.sidePanel.setPanelBehavior');
die "Assertion failed: normal live handler boundaries\n"
    if $normal_start < 0 || $normal_end < 0 || $normal_end < $normal_start;
my $normal = substr($background, $normal_start, $normal_end - $normal_start);

assert_match(
    $normal,
    qr/await\s+chrome\.tabs\.update\(tabId,\s*\{\s*url:\s*normalLiveUrl\(handle\)\s*\}\)/,
    'Normal handler must navigate to the normal live URL'
);
assert_no_match($normal, qr/if\s*\(\s*reloading\s*\)/, 'Normal handler must not skip reloads');
assert_match(
    $source,
    qr/if\s*\(holder\?\.isConnected\)\s*return\s+holder\.querySelector\("video"\)/,
    'Existing fallback video must be reused'
);

my $javascript = <<'JS';
const assert = require('node:assert/strict');
const vm = require('node:vm');
const { source, background, panel } = JSON.parse(require('node:fs').readFileSync(0, 'utf8'));

const listeners = new Map();
const native = {
  muted: false,
  paused: false,
  pause() { this.paused = true; },
  play() { this.paused = false; return Promise.resolve(); }
};
const fallback = { muted: false, paused: false };
const media = [native, fallback];
const unrelatedVideo = { ...native };
const speechAudio = { ...native };
const surface = {
  querySelectorAll: selector => {
    assert.equal(selector, 'video');
    return media;
  }
};
fallback.closest = () => ({ parentElement: surface });
const gain = { value: 0.7 };
let changed;
const context = vm.createContext({
  audioPipeline: { video: native, outputGain: { gain } },
  document: {
    querySelectorAll: () => {
      throw new Error('Must not globally suppress page media');
    },
    documentElement: {},
    addEventListener: (name, fn) => listeners.set(name, fn),
    removeEventListener: name => listeners.delete(name)
  },
  MutationObserver: class {
    constructor(fn) { changed = fn; }
    observe() {}
    disconnect() {}
  }
});

vm.runInContext(
  source.slice(
    source.indexOf('  function suppressNativeAudio('),
    source.indexOf('  async function playMediaFallback(')
  ),
  context
);
const release = context.suppressNativeAudio(fallback);
assert.equal(native.muted, true);
assert.equal(native.paused, true);
assert.equal(gain.value, 0);
assert.equal(fallback.muted, false);
assert.equal(fallback.paused, false);
native.paused = false;
listeners.get('play')();
assert.equal(native.paused, true);

const replacement = { ...native, muted: false, paused: false };
media.push(replacement);
changed();
assert.equal(replacement.muted, true);
assert.equal(replacement.paused, true);

release();
assert.equal(native.muted, false);
assert.equal(native.paused, false);
assert.equal(gain.value, 0.7);
assert.equal(listeners.size, 0);
assert.equal(unrelatedVideo.paused, false);
assert.equal(speechAudio.paused, false);

context.audioPipeline.video = unrelatedVideo;
const releaseUnrelated = context.suppressNativeAudio(fallback);
assert.equal(gain.value, 0.7, 'Unrelated audio pipeline must remain unchanged');
releaseUnrelated();

console.log(
  'PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused'
);

async function exerciseSwitch() {
  const clickStart = panel.indexOf('  elements["player-vlc-frame"].addEventListener("click"');
  const clickEnd = panel.indexOf('  elements["player-volume"].addEventListener', clickStart);
  let click;
  let starts = 0;
  const button = { addEventListener: (event, fn) => { click = fn; } };
  const panelContext = vm.createContext({
    elements: { 'player-vlc-frame': button },
    installVlcIfNeeded: () => {
      throw new Error('Internal replacement must not wait for desktop installation');
    },
    runPlayer: async (action, target) => {
      assert.equal(action, 'play-vlc-source');
      assert.equal(target, button);
      starts++;
    }
  });
  vm.runInContext(panel.slice(clickStart, clickEnd), panelContext);
  await click();
  assert.equal(starts, 1, 'VLC click dispatches internal player immediately');

  const largeNative = {
    closest: () => null,
    getBoundingClientRect: () => ({ width: 1000, height: 1000 })
  };
  const smallReplacement = {
    closest: () => ({}),
    getBoundingClientRect: () => ({ width: 100, height: 100 })
  };
  const selection = vm.createContext({
    activeMediaFallbackItem: {},
    mediaFallbackRunning: false,
    document: {
      querySelector: () => smallReplacement,
      querySelectorAll: () => [largeNative, smallReplacement]
    }
  });
  vm.runInContext(
    source.slice(source.indexOf('  function primaryVideo()'), source.indexOf('  function playerToggleControl()')),
    selection
  );
  assert.equal(selection.primaryVideo(), smallReplacement, 'Active replacement wins regardless of video size');
  selection.activeMediaFallbackItem = null;
  selection.mediaFallbackRunning = true;
  assert.equal(selection.primaryVideo(), smallReplacement, 'Starting replacement owns player controls');
  selection.mediaFallbackRunning = false;
  assert.equal(selection.primaryVideo(), largeNative, 'Inactive replacement excluded from native selection');

  const normalStart = background.indexOf('async function openNormalLive(');
  const normalEnd = background.indexOf('chrome.sidePanel.setPanelBehavior');
  const normalHandler = background.slice(normalStart, normalEnd);
  let navigated = 0;
  const context = vm.createContext({
    chrome: {
      tabs: {
        get: async () => ({ url: 'https://www.tiktok.com/@test/live' }),
        update: async () => { navigated++; }
      }
    },
    getState: async () => ({}),
    pageHandle: () => 'test',
    cancelEmbedSession: async () => {},
    cancelRecoveryForModeChange: async () => {},
    closeEmbedChatSource: async () => {},
    armLiveTab: async () => {},
    normalLiveUrl: () => 'https://www.tiktok.com/@test/live'
  });
  vm.runInContext(normalHandler, context);
  await context.openNormalLive(1);
  assert.equal(navigated, 1, 'Normal must navigate even from the same LIVE URL');

  let released = 0;
  let removed = 0;
  let created = 0;
  const video = { pause() {}, removeAttribute() {}, load() {} };
  const player = vm.createContext({
    mediaFallbackRunning: false,
    mediaFallbackPageUrl: 'live',
    location: { href: 'live' },
    attemptedMediaFallbackUrls: new Set(),
    activeMediaFallbackItem: null,
    releaseNativeAudio: null,
    mediaFallbackCandidates: x => x,
    mediaFallbackKey: x => x.url,
    ensureMediaFallbackVideo: () => { created++; return video; },
    suppressNativeAudio: () => () => { released++; },
    setMediaFallbackStatus() {},
    destroyMediaFallbackPlayer() {},
    tryMediaUrl: async () => ({ ok: false, reason: 'test failure' }),
    getPlayerState: () => ({}),
    document: {
      getElementById: () => ({ remove() { removed++; } })
    }
  });
  vm.runInContext(
    source.slice(source.indexOf('  async function playMediaFallback('), source.indexOf('  async function configureLimiter(')),
    player
  );
  await player.playMediaFallback([]);
  assert.equal(created, 0, 'No sources must not cover the native player');

  const result = await player.playMediaFallback([{ url: 'test', quality: 'test' }]);
  assert.equal(result.activated, false);
  assert.equal(released, 1, 'Failed startup restores native audio');
  assert.equal(removed, 1, 'Failed startup removes replacement');
  assert.equal(player.mediaFallbackRunning, false);

  console.log(
    'PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay'
  );
}

exerciseSwitch().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
JS

open my $node, '|-', 'node', '-e', $javascript
    or die "Cannot start Node.js: $!";
print {$node} encode_json({
    source => $source,
    background => $background,
    panel => $panel
}) or die "Cannot send test input to Node.js: $!";
close $node or die "Node.js test process failed (status $?)\n";
