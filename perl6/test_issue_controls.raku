#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "f6024ab4b168646d44bc0ae1c0e4018a3dc3151153c7191503cce1b4a3eddbd5", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "perl6"}
# test_issue_controls.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use Test;

my $source-path = $?FILE.IO.parent.add('../browser-extension/sidepanel.js').Str;

my $harness = q:to/JS/;
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

const sourcePath = process.argv[1];
const source = fs.readFileSync(sourcePath, 'utf8');
const core = require(path.join(path.dirname(sourcePath), 'content-core.js'));

function fragment(start, end) {
  const a = source.indexOf(start);
  const b = source.indexOf(end, a + start.length);
  assert(a >= 0 && b > a);
  return source.slice(a, b);
}

function controls() {
  const document = { activeElement: null };
  const elements = new Proxy({}, {
    get(target, id) {
      return target[id] ||= {
        hidden: true,
        disabled: false,
        textContent: 'Off',
        handlers: {},
        addEventListener(name, fn) { this.handlers[name] = fn; },
        focus() { document.activeElement = this; },
        click() { return this.handlers.click?.({ target: this }); }
      };
    }
  });
  return { elements, document };
}

async function main() {
  const completed = [];

  for (const enabled of [false, true]) {
    const spoken = [];
    const s = {
      core,
      filterExternalSpeechTriggers: enabled,
      externalSpeechTriggerCharacters: '.',
      speechEnabled: true,
      speechQueue: [],
      elements: { 'speech-status': {} },
      pumpSpeech() {},
      speechText: item => `Autor sagt ${item.content}`,
      speechLang: () => 'de',
      serviceSpeech: async text => spoken.push(text),
      browserSpeech: async () => assert.fail('unexpected fallback')
    };
    const ctx = vm.createContext(s);
    vm.runInContext(fragment('  async function speakItem(', '  async function pumpSpeech('), ctx);
    vm.runInContext(fragment('  function enqueueSpeech(', '  function '), ctx);
    for (const content of ['.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer']) {
      await s.speakItem({ content });
      s.enqueueSpeech({ content });
    }
    assert.equal(spoken.length, enabled ? 2 : 5);
    assert.equal(s.speechQueue.length, enabled ? 2 : 5);
  }
  completed.push('175 manual and automatic speech reject raw point triggers before author prefixes');

  {
    const calls = [];
    const s = {
      ...controls(),
      core,
      filterExternalSpeechTriggers: false,
      externalSpeechTriggerCharacters: '.',
      send: async (type, payload) => calls.push({ type, ...payload })
    };
    vm.runInNewContext(
      fragment('  elements["filter-external-speech-triggers"].addEventListener', '  elements["game-mode"].addEventListener'),
      s
    );
    const input = s.elements['external-speech-trigger-characters'];
    input.value = '.,-;:!';
    await input.handlers.input();
    assert.equal(input.value, '.,-;:');
    assert.equal(calls.at(-1).externalSpeechTriggerCharacters, '.,-;:');

    const toggle = s.elements['filter-external-speech-triggers'];
    toggle.checked = true;
    await toggle.handlers.change();
    toggle.checked = false;
    await toggle.handlers.change();
    assert.equal(input.value, '.,-;:');
    assert.equal(input.disabled, false);
    assert.equal(calls.at(-1).filterExternalSpeechTriggers, false);

    input.value = '😀😁😂😃😄😅';
    await input.handlers.input();
    assert.equal(input.value, '😀😁😂😃😄');
    input.value = '';
    await input.handlers.input();
    assert.equal(calls.at(-1).externalSpeechTriggerCharacters, '');
  }
  completed.push('187 input truncates pasted values and checkbox preserves selection');

  for (const enabled of [false, true]) {
    const spoken = [];
    const s = {
      core,
      filterExternalSpeechTriggers: enabled,
      externalSpeechTriggerCharacters: '.,-',
      speechEnabled: true,
      speechQueue: [],
      elements: { 'speech-status': {} },
      pumpSpeech() {},
      speechText: item => `Autor sagt ${item.content}`,
      speechLang: () => 'de',
      serviceSpeech: async text => spoken.push(text),
      browserSpeech: async () => assert.fail('unexpected fallback')
    };
    const ctx = vm.createContext(s);
    vm.runInContext(fragment('  async function speakItem(', '  async function pumpSpeech('), ctx);
    vm.runInContext(fragment('  function enqueueSpeech(', '  function '), ctx);
    for (const content of ['.Hallo', ',Hallo', '- Hallo', 'Hallo, zusammen.']) {
      await s.speakItem({ content });
      s.enqueueSpeech({ content });
    }
    assert.equal(spoken.length, enabled ? 1 : 4);
    assert.equal(s.speechQueue.length, enabled ? 1 : 4);
  }
  completed.push('187 custom prefixes apply to manual and automatic speech before author prefixes');

  {
    const s = {
      ...controls(),
      speechEnabled: false,
      send: async () => {},
      refresh: async () => {},
      activateSpeech() { s.speechEnabled = true; },
      stopSpeech() { s.speechEnabled = false; }
    };
    vm.runInNewContext(
      fragment('  elements["toggle-speech"].addEventListener', '  elements["speech-volume"].addEventListener'),
      s
    );
    await s.elements['toggle-speech'].click();
    assert.equal(s.speechEnabled, true);

    s.send = async () => { throw Error('failed'); };
    await s.elements['toggle-speech'].click();
    assert.equal(s.speechEnabled, true);
    assert.match(s.elements['speech-status'].textContent, /failed/);

    s.send = async () => {};
    await s.elements['toggle-speech'].click();
    assert.equal(s.speechEnabled, false);
  }
  completed.push('176 speech switch commits On/Off only after a successful request');

  {
    const calls = [];
    const s = {
      ...controls(),
      currentState: { hook: { armed: false } },
      send: async cmd => calls.push(cmd),
      refresh: async () => { s.currentState.hook.armed = !s.currentState.hook.armed; }
    };
    vm.runInNewContext(
      fragment('  elements["toggle-hook"].addEventListener', '  elements["reset-tab"].addEventListener'),
      s
    );
    await s.elements['toggle-hook'].click();
    await s.elements['toggle-hook'].click();
    assert.deepEqual(calls, ['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK']);

    s.send = async () => { throw Error('failed'); };
    await s.elements['toggle-hook'].click();
    assert.equal(s.currentState.hook.armed, false);
    assert.match(s.elements.notice.textContent, /failed/);
  }
  completed.push('176 Connection selects both commands and preserves state on rejection');

  {
    const s = controls();
    vm.runInNewContext(
      fragment('  elements["open-connection-settings"].addEventListener', '  elements["open-speech-settings"].addEventListener'),
      s
    );
    let key;
    s.document.addEventListener = (name, fn) => { key = fn; };
    vm.runInNewContext(
      fragment('  document.addEventListener("keydown"', '  elements["keep-speech-active"].addEventListener'),
      s
    );

    s.elements['open-connection-settings'].click();
    assert.equal(s.elements['connection-settings-modal'].hidden, false);
    assert.equal(s.document.activeElement, s.elements['close-connection-settings']);

    const first = s.elements['close-connection-settings'];
    const last = s.elements['quick-recover-seconds'];
    s.elements['connection-settings-modal'].querySelectorAll = () => [first, last];

    let prevented = 0;
    key({ key: 'Tab', shiftKey: true, preventDefault() { prevented++; } });
    assert.equal(s.document.activeElement, last);
    key({ key: 'Tab', shiftKey: false, preventDefault() { prevented++; } });
    assert.equal(s.document.activeElement, first);
    assert.equal(prevented, 2);

    key({ key: 'Escape' });
    assert.equal(s.elements['connection-settings-modal'].hidden, true);
    assert.equal(s.document.activeElement, s.elements['open-connection-settings']);
  }
  completed.push('176 Connection dialog returns focus and traps Tab in both directions');

  for (const name of completed) console.log(name);
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
JS

my $process = run 'node', '-e', $harness, $source-path, :out, :err;
my $stdout = $process.out.slurp;
my $stderr = $process.err.slurp;

is $process.exitcode, 0, 'JavaScript behavior tests pass';
diag $stderr if $process.exitcode != 0;

my @expected = (
    '175 manual and automatic speech reject raw point triggers before author prefixes',
    '187 input truncates pasted values and checkbox preserves selection',
    '187 custom prefixes apply to manual and automatic speech before author prefixes',
    '176 speech switch commits On/Off only after a successful request',
    '176 Connection selects both commands and preserves state on rejection',
    '176 Connection dialog returns focus and traps Tab in both directions',
);

is-deeply $stdout.lines.Array, @expected, 'all behavior test cases ran';

done-testing;
