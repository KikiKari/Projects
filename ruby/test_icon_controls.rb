#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "dd307f42677404447e3a464752b1fdd218163b288a004a05c53e015a30c511c0", "source_sha256": "48ece16cbd0f836612f20d68807ba5b8f2ba474277b0c45590a6cfe5b8e507e8", "target_language": "ruby"}
# test_icon_controls.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_icon_controls.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

require "json"
require "digest"
require "open3"

ROOT = File.expand_path("../browser-extension", __dir__)
SCRIPT = File.join(ROOT, "icon-controls.js")

NODE_HARNESS = <<~'JS'
  "use strict";
  const fs = require("node:fs");
  const vm = require("node:vm");

  const input = JSON.parse(fs.readFileSync(0, "utf8"));
  const saved = input && input.__undefined__ === true ? undefined : input;
  const script = fs.readFileSync(process.argv[1], "utf8");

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

  const initialStyle = document.documentElement.dataset.iconStyle;
  const picker = elements.get("icon-style");
  const pickerInitiallyExists = Boolean(picker);
  if (picker) {
    picker.value = "glass";
    picker.handlers.change();
  }

  const states = [];
  for (const [playing, muted] of [[false, false], [true, false], [false, true], [true, true]]) {
    element("player-play").textContent = playing ? "Stop" : "Play";
    element("player-mute").textContent = muted ? "Unmute" : "Mute";
    observer();
    states.push({
      play: element("player-play").dataset.controlIcon,
      mute: element("player-mute").dataset.controlIcon
    });
  }

  const result = {
    initialStyle,
    pickerInitiallyExists,
    storedStyle: storage.get("tlc-icon-style"),
    currentStyle: document.documentElement.dataset.iconStyle,
    states
  };

  if (input && input.includeFinalChecks) {
    const refresh = element("refresh-page-info");
    result.refreshAttributes = refresh.attributes;

    const excludedIds = [
      "chat-count",
      "player-volume",
      "speech-volume",
      "limiter-strength",
      "recommendation-limit",
      "auto-chat-refresh-minutes"
    ];
    result.excludedIdsExist = excludedIds.map(id => elements.has(id));

    result.labels = [];
    for (const [id, values] of [
      ["player-play", ["Play", "Stop"]],
      ["player-mute", ["Mute", "Unmute"]],
      ["toggle-speech", ["On", "Off"]],
      ["toggle-hook", ["On", "Off"]]
    ]) {
      for (const value of values) {
        const el = element(id);
        el.textContent = value;
        observer();
        result.labels.push({
          value,
          ariaLabel: el.attributes["aria-label"],
          title: el.attributes.title
        });
      }
    }
  }

  process.stdout.write(JSON.stringify(result));
JS

def assert_equal(expected, actual, message = nil)
  return if expected == actual

  detail = message ? "#{message}: " : ""
  raise "#{detail}expected #{expected.inspect}, got #{actual.inspect}"
end

def assert(condition, message = "assertion failed")
  raise message unless condition
end

def run_harness(saved, include_final_checks: false)
  payload = saved.equal?(:undefined) ? { "__undefined__" => true } : saved
  payload = { "__undefined__" => true, "includeFinalChecks" => true } if saved.equal?(:undefined) && include_final_checks

  if include_final_checks && !saved.equal?(:undefined)
    payload = { "saved" => saved, "includeFinalChecks" => true }
  end

  if include_final_checks
    if saved.equal?(:undefined)
      payload["includeFinalChecks"] = true
    end
  end

  stdout, stderr, status = Open3.capture3(
    "node",
    "-e",
    NODE_HARNESS,
    SCRIPT,
    stdin_data: JSON.generate(payload)
  )

  unless status.success?
    raise "Node harness failed: #{stderr}"
  end

  JSON.parse(stdout)
end

styles = [:undefined, "invalid", "plastisch", "glass", "linear"]

styles.each do |style|
  harness = run_harness(style)
  expected_style = %w[plastisch glass linear].include?(style) ? style : "plastisch"

  assert_equal(expected_style, harness["initialStyle"])
  assert(harness["pickerInitiallyExists"], "icon-style picker must exist")
  assert_equal("glass", harness["storedStyle"])
  assert_equal("glass", harness["currentStyle"])

  expected_states = [
    { "play" => "play", "mute" => "mute" },
    { "play" => "stop", "mute" => "mute" },
    { "play" => "play", "mute" => "unmute" },
    { "play" => "stop", "mute" => "unmute" }
  ]
  assert_equal(expected_states, harness["states"])
end

harness = run_harness("plastisch", include_final_checks: true)

assert_equal("Refresh", harness.fetch("refreshAttributes").fetch("title"))
assert_equal("Refresh", harness.fetch("refreshAttributes").fetch("aria-label"))

%w[
  chat-count
  player-volume
  speech-volume
  limiter-strength
  recommendation-limit
  auto-chat-refresh-minutes
].each do |id|
  index = %w[
    chat-count
    player-volume
    speech-volume
    limiter-strength
    recommendation-limit
    auto-chat-refresh-minutes
  ].index(id)
  assert_equal(false, harness.fetch("excludedIdsExist")[index], "#{id} must not receive a decorative icon")
end

expected_label_values = %w[Play Stop Mute Unmute On Off On Off]
labels = harness.fetch("labels")
assert_equal(expected_label_values, labels.map { |entry| entry.fetch("value") })

labels.each do |entry|
  value = entry.fetch("value")
  assert(entry.fetch("ariaLabel").end_with?(value), "aria-label must end with #{value.inspect}")
  assert(entry.fetch("title").end_with?(value), "title must end with #{value.inspect}")
end

manifest_path = File.join(ROOT, "icons", "manifest.json")
manifest = JSON.parse(File.read(manifest_path, encoding: "UTF-8"))
assert_equal(60, manifest.length)

manifest.each do |asset|
  path = File.join(ROOT, "icons", asset.fetch("style"), "#{asset.fetch("component")}.png")
  actual_hash = Digest::SHA256.file(path).hexdigest
  assert_equal(asset.fetch("sha256"), actual_hash, "SHA-256 mismatch for #{path}")
end

css = File.read(File.join(ROOT, "icon-controls.css"), encoding: "UTF-8")
assert(css.match?(/button\[data-control-icon\] \{[^}]*font-size:0/), "expected control-icon buttons to hide their text")

sidepanel = File.read(File.join(ROOT, "sidepanel.js"), encoding: "UTF-8")
assert(!sidepanel.include?("von bis zu ${requested}"), "sidepanel must not contain the outdated phrase")

puts "PASS: defaults, invalid stored style, three styles, persistence, 20 state combinations and 60 packaged asset hashes"
