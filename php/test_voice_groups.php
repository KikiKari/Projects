<?php
// abstraction-provenance: {"artifact_sha256": "93392cfb0a63b0160e63c399efabd8e8960d42bbc8f42c15ed54d16aa0e1b9a3", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "php"}
// test_voice_groups.cjs — portiert nach php
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
$driver = <<<'JS'
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');

const source = fs.readFileSync(process.argv[1], 'utf8');
const {voices} = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));

function element(tag) {
  return {
    tag,
    children: [],
    dataset: {},
    value: '',
    append(node) {
      this.children.push(node);
    }
  };
}

const select = element('select');
const context = vm.createContext({
  document: {createElement: element},
  elements: {'speech-voice': select},
  speechVoiceName: 'sherpa-de-supertonic-7',
  voiceCatalog: voices,
  clearChildren(node) {
    node.children = [];
  }
});

vm.runInContext(
  source.slice(source.indexOf('  const BASE_VOICE_ORDER'), source.indexOf('  const core =')),
  context
);
vm.runInContext(
  source.slice(source.indexOf('  function sherpaSpeechVoices'), source.indexOf('  async function loadSpeechVoices')),
  context
);

context.setSpeechVoiceOptions([], voices);
for (const label of ['Kyrillisch', 'Asiatisch', 'Abjad', 'Indisch', 'Effekt Stimmen']) {
  const group = select.children.find(node => node.label === label);
  assert.ok(group, label);
  assert.ok(group.children.length >= 3, label);
}
assert.equal(select.children.find(node => node.label === 'Effekt Stimmen').children.length, 5);
assert.equal(select.value, 'sherpa-de-supertonic-7');

context.setSpeechVoiceOptions([{id: 'sherpa-de-supertonic-7', name: 'Stil 3', group: ''}], voices);
assert.equal(select.value, 'sherpa-de-supertonic-7');
assert.ok(
  select.children.find(node => node.label === 'Effekt Stimmen').children.find(node => node.value === select.value)
);

context.speechVoiceName = 'sherpa-ru-irina';
context.setSpeechVoiceOptions([], voices.map(({group, ...voice}) => voice));
assert.equal(select.value, 'sherpa-ru-irina');
assert.ok(
  select.children.find(node => node.label === 'Kyrillisch').children.find(node => node.value === 'sherpa-ru-irina')
);

console.log('PASS: five groups, all styles selectable, retained selection, legacy catalog fallback');
JS;

$command = [
    'node',
    '-e',
    $driver,
    __DIR__ . '/../browser-extension/sidepanel.js',
    __DIR__ . '/../companion-service/voice-catalog.json',
];

$process = proc_open(
    $command,
    [
        0 => ['pipe', 'r'],
        1 => ['pipe', 'w'],
        2 => ['pipe', 'w'],
    ],
    $pipes
);

if (!is_resource($process)) {
    fwrite(STDERR, "Unable to start Node.js.\n");
    exit(1);
}

fclose($pipes[0]);
$stdout = stream_get_contents($pipes[1]);
$stderr = stream_get_contents($pipes[2]);
fclose($pipes[1]);
fclose($pipes[2]);

$exitCode = proc_close($process);

if ($stdout !== '') {
    fwrite(STDOUT, $stdout);
}
if ($stderr !== '') {
    fwrite(STDERR, $stderr);
}

exit($exitCode);
