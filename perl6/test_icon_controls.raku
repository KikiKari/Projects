#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "6420d9d28ddb881033499c680926d4cc594910948ce9ac74407489b1fe87786a", "source_sha256": "48ece16cbd0f836612f20d68807ba5b8f2ba474277b0c45590a6cfe5b8e507e8", "target_language": "perl6"}
# test_icon_controls.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_icon_controls.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

sub assert-true($condition, $message) {
    die "Assertion failed: $message\n" unless $condition;
}

sub assert-equal($actual, $expected, $message) {
    die "Assertion failed: $message (expected {$expected.raku}, got {$actual.raku})\n"
        unless $actual eq $expected;
}

my $root = $*PROGRAM.parent.add('../browser-extension').resolve;

my $probe = q:to/JS/;
"use strict";
const fs = require("node:fs");
const vm = require("node:vm");
const root = process.argv[1];

function harness(saved) {
  const elements = new Map();
  function element(id) {
    if (!elements.has(id)) {
      elements.set(id, {
        dataset: {},
        value: "",
        textContent: id === "player-play" ? "Play" : id === "player-mute" ? "Mute" : "On",
        handlers: {},
        attributes: {},
        classList: { add() {} },
        setAttribute(k, v) { this.attributes[k] = v; },
        getAttribute(k) { return this.attributes[k]; },
        addEventListener(n, f) { this.handlers[n] = f; },
        before() { throw new Error("Unexpected decorative control image"); }
      });
    }
    return elements.get(id);
  }

  let observer;
  const storage = new Map([["tlc-icon-style", saved]]);
  const document = {
    documentElement: { dataset: {} },
    body: {},
    getElementById: element,
    createElement: () => element(Symbol()),
    querySelectorAll: () => [...elements.values()]
  };
  const script = fs.readFileSync(root + "/icon-controls.js", "utf8");
  vm.runInNewContext(script, {
    document,
    localStorage: {
      getItem: k => storage.get(k),
      setItem: (k, v) => storage.set(k, v)
    },
    MutationObserver: class {
      constructor(f) { observer = f; }
      observe() {}
    }
  });
  return { elements, document, storage, get observer() { return observer; } };
}

const scenarios = [];
for (const style of [undefined, "invalid", "plastisch", "glass", "linear"]) {
  const h = harness(style);
  const initial = h.document.documentElement.dataset.iconStyle;
  const picker = h.elements.get("icon-style");
  picker.value = "glass";
  picker.handlers.change();
  const selected = h.document.documentElement.dataset.iconStyle;
  const stored = h.storage.get("tlc-icon-style");
  const states = [];
  for (const [playing, muted] of [[false, false], [true, false], [false, true], [true, true]]) {
    h.elements.get("player-play").textContent = playing ? "Stop" : "Play";
    h.elements.get("player-mute").textContent = muted ? "Unmute" : "Mute";
    h.observer();
    states.push({
      play: h.elements.get("player-play").dataset.controlIcon,
      mute: h.elements.get("player-mute").dataset.controlIcon
    });
  }
  scenarios.push({ initial, selected, stored, states });
}

const h = harness("plastisch");
const refresh = h.elements.get("refresh-page-info");
const labels = {};
for (const [id, values] of [
  ["player-play", ["Play", "Stop"]],
  ["player-mute", ["Mute", "Unmute"]],
  ["toggle-speech", ["On", "Off"]],
  ["toggle-hook", ["On", "Off"]]
]) {
  const el = h.elements.get(id);
  labels[id] = [];
  for (const value of values) {
    el.textContent = value;
    h.observer();
    labels[id].push({
      value,
      aria: el.attributes["aria-label"],
      title: el.attributes.title
    });
  }
}
const excludedIds = [
  "chat-count", "player-volume", "speech-volume", "limiter-strength",
  "recommendation-limit", "auto-chat-refresh-minutes"
];
const excluded = Object.fromEntries(excludedIds.map(id => [id, h.elements.has(id)]));

console.log(JSON.stringify({
  scenarios,
  refresh: refresh.attributes,
  labels,
  excluded
}));
JS

my $process = run 'node', '-e', $probe, $root.Str, :out, :err;
my $probe-output = $process.out.slurp;
my $probe-error = $process.err.slurp;
assert-true($process.exitcode == 0, "Node harness runs successfully: $probe-error");
my %result = from-json($probe-output);

my @styles = ['plastisch', 'glass', 'linear'];
my @expected-initial = ['plastisch', 'plastisch', 'plastisch', 'glass', 'linear'];
for %result<scenarios>.kv -> $index, $scenario {
    my $expected = @expected-initial[$index];
    assert-equal($scenario<initial>, $expected, "default or stored icon style at case {$index}");
    assert-equal($scenario<selected>, 'glass', "picker updates icon style at case {$index}");
    assert-equal($scenario<stored>, 'glass', "picker persists icon style at case {$index}");

    my @expected-states = [
        { play => 'play', mute => 'mute' },
        { play => 'stop', mute => 'mute' },
        { play => 'play', mute => 'unmute' },
        { play => 'stop', mute => 'unmute' }
    ];
    for $scenario<states>.kv -> $state-index, $state {
        assert-equal($state<play>, @expected-states[$state-index]<play>, "play icon state {$state-index}");
        assert-equal($state<mute>, @expected-states[$state-index]<mute>, "mute icon state {$state-index}");
    }
}

my $manifest-text = $root.add('icons/manifest.json').slurp;
my @manifest = from-json($manifest-text);
assert-true(@manifest.elems == 60, "manifest contains 60 icon assets");

for @manifest -> $entry {
    my $asset = $root.add('icons').add($entry<style>).add($entry<component> ~ '.png');
    assert-true($asset.f, "icon asset exists: {$asset.Str}");
    my $hash-process = run 'sha256sum', $asset.Str, :out, :err;
    my $hash-output = $hash-process.out.slurp;
    my $hash-error = $hash-process.err.slurp;
    assert-true($hash-process.exitcode == 0, "sha256sum succeeds for {$asset.Str}: $hash-error");
    my $actual-hash = $hash-output.split(/\s+/)[0];
    assert-equal($actual-hash, $entry<sha256>, "SHA-256 matches for {$asset.Str}");
}

assert-equal(%result<refresh><title>, 'Refresh', "refresh control title");
assert-equal(%result<refresh><aria-label>, 'Refresh', "refresh control aria-label");

for <chat-count player-volume speech-volume limiter-strength recommendation-limit auto-chat-refresh-minutes> -> $id {
    assert-true(!%result<excluded>{$id}, "$id must not receive a decorative icon");
}

for %result<labels>.kv -> $id, $values {
    for $values -> $entry {
        assert-true($entry<aria>.ends-with($entry<value>), "$id aria-label ends with {$entry<value>}");
        assert-true($entry<title>.ends-with($entry<value>), "$id title ends with {$entry<value>}");
    }
}

my $css = $root.add('icon-controls.css').slurp;
assert-true(
    so($css ~~ / 'button[data-control-icon]' \s* '{' <-[}]>* 'font-size:0' /),
    "icon control buttons hide their text with font-size:0"
);

my $sidepanel = $root.add('sidepanel.js').slurp;
assert-true(!$sidepanel.contains('von bis zu ${requested}'), "sidepanel excludes the stale phrase");

say 'PASS: defaults, invalid stored style, three styles, persistence, 20 state combinations and 60 packaged asset hashes';
