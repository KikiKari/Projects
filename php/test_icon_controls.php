<?php
// abstraction-provenance: {"artifact_sha256": "f143472b52dbbaed7fd6980cc12958b859e3c359c5b22d521bd35841327a4450", "source_sha256": "48ece16cbd0f836612f20d68807ba5b8f2ba474277b0c45590a6cfe5b8e507e8", "target_language": "php"}
// test_icon_controls.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_icon_controls.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_icon_controls.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

function check(bool $condition, string $message): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function sameValue(mixed $expected, mixed $actual, string $message): void
{
    if ($expected !== $actual) {
        throw new RuntimeException(
            $message . ': expected ' . var_export($expected, true) .
            ', got ' . var_export($actual, true)
        );
    }
}

function runHarness(string $root, mixed $saved, bool $savedIsUndefined = false): array
{
    $nodeCode = <<<'JS'
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const input = JSON.parse(fs.readFileSync(0, "utf8"));
const root = input.root;
const saved = input.savedIsUndefined ? undefined : input.saved;
const script = fs.readFileSync(path.join(root, "icon-controls.js"), "utf8");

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
picker.value = "glass";
picker.handlers.change();
const persistedStyle = storage.get("tlc-icon-style");
const changedStyle = document.documentElement.dataset.iconStyle;

const states = [];
for (const [playing, muted] of [[false, false], [true, false], [false, true], [true, true]]) {
    elements.get("player-play").textContent = playing ? "Stop" : "Play";
    elements.get("player-mute").textContent = muted ? "Unmute" : "Mute";
    observer();
    states.push({
        play: elements.get("player-play").dataset.controlIcon,
        mute: elements.get("player-mute").dataset.controlIcon
    });
}

const watchedIds = ["refresh-page-info", "player-play", "player-mute", "toggle-speech", "toggle-hook"];
const watched = {};
for (const id of watchedIds) {
    const el = elements.get(id);
    watched[id] = el ? { attributes: el.attributes, textContent: el.textContent } : null;
}

for (const [id, values] of [
    ["player-play", ["Play", "Stop"]],
    ["player-mute", ["Mute", "Unmute"]],
    ["toggle-speech", ["On", "Off"]],
    ["toggle-hook", ["On", "Off"]]
]) {
    for (const value of values) {
        const el = elements.get(id);
        el.textContent = value;
        observer();
    }
}

const labels = {};
for (const id of ["player-play", "player-mute", "toggle-speech", "toggle-hook"]) {
    labels[id] = {
        title: elements.get(id).attributes.title,
        ariaLabel: elements.get(id).attributes["aria-label"]
    };
}

const excludedIds = [
    "chat-count",
    "player-volume",
    "speech-volume",
    "limiter-strength",
    "recommendation-limit",
    "auto-chat-refresh-minutes"
];

process.stdout.write(JSON.stringify({
    initialStyle,
    persistedStyle,
    changedStyle,
    states,
    watched,
    labels,
    excluded: Object.fromEntries(excludedIds.map(id => [id, elements.has(id)]))
}));
JS;

    $input = json_encode([
        'root' => $root,
        'saved' => $saved,
        'savedIsUndefined' => $savedIsUndefined,
    ], JSON_THROW_ON_ERROR);

    $process = proc_open(
        ['node', '-e', $nodeCode],
        [
            0 => ['pipe', 'r'],
            1 => ['pipe', 'w'],
            2 => ['pipe', 'w'],
        ],
        $pipes
    );

    if (!is_resource($process)) {
        throw new RuntimeException('Unable to start Node.js harness');
    }

    fwrite($pipes[0], $input);
    fclose($pipes[0]);

    $output = stream_get_contents($pipes[1]);
    fclose($pipes[1]);

    $error = stream_get_contents($pipes[2]);
    fclose($pipes[2]);

    $status = proc_close($process);
    if ($status !== 0) {
        throw new RuntimeException('Node.js harness failed: ' . $error);
    }

    return json_decode($output, true, 512, JSON_THROW_ON_ERROR);
}

$root = dirname(__DIR__) . '/browser-extension';

$styles = [
    [null, true],
    ['invalid', false],
    ['plastisch', false],
    ['glass', false],
    ['linear', false],
];

foreach ($styles as [$style, $isUndefined]) {
    $harness = runHarness($root, $style, $isUndefined);
    $expectedStyle = in_array($style, ['plastisch', 'glass', 'linear'], true)
        ? $style
        : 'plastisch';

    sameValue($expectedStyle, $harness['initialStyle'], 'Default icon style');
    sameValue('glass', $harness['persistedStyle'], 'Persisted icon style');
    sameValue('glass', $harness['changedStyle'], 'Changed icon style');

    $expectedStates = [
        ['play' => 'play', 'mute' => 'mute'],
        ['play' => 'stop', 'mute' => 'mute'],
        ['play' => 'play', 'mute' => 'unmute'],
        ['play' => 'stop', 'mute' => 'unmute'],
    ];
    sameValue($expectedStates, $harness['states'], 'Control icon states');
}

$manifestPath = $root . '/icons/manifest.json';
$manifest = json_decode(
    file_get_contents($manifestPath),
    true,
    512,
    JSON_THROW_ON_ERROR
);
sameValue(60, count($manifest), 'Manifest entry count');

foreach ($manifest as $entry) {
    $assetPath = $root . '/icons/' . $entry['style'] . '/' . $entry['component'] . '.png';
    $bytes = file_get_contents($assetPath);
    check($bytes !== false, 'Unable to read icon asset: ' . $assetPath);
    sameValue($entry['sha256'], hash('sha256', $bytes), 'Icon asset hash: ' . $assetPath);
}

$harness = runHarness($root, 'plastisch');

sameValue('Refresh', $harness['watched']['refresh-page-info']['attributes']['title'], 'Refresh title');
sameValue(
    'Refresh',
    $harness['watched']['refresh-page-info']['attributes']['aria-label'],
    'Refresh aria-label'
);

foreach ([
    'chat-count',
    'player-volume',
    'speech-volume',
    'limiter-strength',
    'recommendation-limit',
    'auto-chat-refresh-minutes',
] as $id) {
    sameValue(false, $harness['excluded'][$id], $id . ' must not receive a decorative icon');
}

foreach ([
    'player-play' => ['Play', 'Stop'],
    'player-mute' => ['Mute', 'Unmute'],
    'toggle-speech' => ['On', 'Off'],
    'toggle-hook' => ['On', 'Off'],
] as $id => $values) {
    foreach ($values as $value) {
        check(
            str_ends_with($harness['labels'][$id]['ariaLabel'], $value),
            $id . ' aria-label must end with ' . $value
        );
        check(
            str_ends_with($harness['labels'][$id]['title'], $value),
            $id . ' title must end with ' . $value
        );
    }
}

$css = file_get_contents($root . '/icon-controls.css');
check($css !== false, 'Unable to read icon-controls.css');
check(
    preg_match('/button\[data-control-icon\] \{[^}]*font-size:0/', $css) === 1,
    'CSS must hide button text for icon controls'
);

$sidepanel = file_get_contents($root . '/sidepanel.js');
check($sidepanel !== false, 'Unable to read sidepanel.js');
check(
    !str_contains($sidepanel, 'von bis zu ${requested}'),
    'sidepanel.js must not contain the obsolete text'
);

echo "PASS: defaults, invalid stored style, three styles, persistence, 20 state combinations and 60 packaged asset hashes\n";
