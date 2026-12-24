#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "b6b6f28aa00dfec12b51ca2c8c54a2b2d910d48e341beb0c5cc5fefcb9fced21", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "perl6"}
# test_voice_groups.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use JSON::Fast;

sub ensure(Bool:D $condition, Str:D $message --> Nil) {
    die "Assertion failed: $message\n" unless $condition;
}

sub find-group(@children, Str:D $label) {
    @children.first(-> $node { ($node<label> // '') eq $label })
}

my $script-dir = $*PROGRAM.parent;
my $source-path = $script-dir.add('../browser-extension/sidepanel.js').absolute.Str;
my $catalog-path = $script-dir.add('../companion-service/voice-catalog.json').absolute.Str;

my $runner = q:to/JS/;
const fs = require('node:fs');
const vm = require('node:vm');

const source = fs.readFileSync(process.argv[1], 'utf8');
const {voices} = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));

function element(tag) {
  return {
    tag,
    children: [],
    dataset: {},
    value: '',
    append(node) { this.children.push(node); }
  };
}

const select = element('select');
const context = vm.createContext({
  document: {createElement: element},
  elements: {'speech-voice': select},
  speechVoiceName: 'sherpa-de-supertonic-7',
  voiceCatalog: voices,
  clearChildren(node) { node.children = []; }
});

const baseStart = source.indexOf('  const BASE_VOICE_ORDER');
const baseEnd = source.indexOf('  const core =');
const voicesStart = source.indexOf('  function sherpaSpeechVoices');
const voicesEnd = source.indexOf('  async function loadSpeechVoices');

if (baseStart < 0 || baseEnd < 0 || voicesStart < 0 || voicesEnd < 0) {
  throw new Error('Could not locate voice-group code in sidepanel.js');
}

vm.runInContext(source.slice(baseStart, baseEnd), context);
vm.runInContext(source.slice(voicesStart, voicesEnd), context);

function snapshot() {
  return {
    value: select.value,
    children: select.children.map(node => ({
      label: node.label,
      value: node.value,
      children: (node.children || []).map(child => ({
        label: child.label,
        value: child.value
      }))
    }))
  };
}

context.setSpeechVoiceOptions([], voices);
const initial = snapshot();

context.setSpeechVoiceOptions(
  [{id: 'sherpa-de-supertonic-7', name: 'Stil 3', group: ''}],
  voices
);
const explicitSelection = snapshot();

context.speechVoiceName = 'sherpa-ru-irina';
context.setSpeechVoiceOptions(
  [],
  voices.map(({group, ...voice}) => voice)
);
const legacyCatalog = snapshot();

process.stdout.write(JSON.stringify({initial, explicitSelection, legacyCatalog}));
JS

my $proc = run 'node', '-e', $runner, $source-path, $catalog-path, :out, :err;
my $stdout = $proc.out.slurp;
my $stderr = $proc.err.slurp;
die "Node test harness failed: $stderr" unless $proc.exitcode == 0;

my $result = from-json($stdout);
my @initial-children = $result<initial><children>.list;

for <Kyrillisch Asiatisch Abjad Indisch 'Effekt Stimmen'> -> $label {
    my $group = find-group(@initial-children, $label);
    ensure($group.defined, $label);
    ensure($group<children>.elems >= 3, $label);
}

my $effects = find-group(@initial-children, 'Effekt Stimmen');
ensure($effects<children>.elems == 5, 'Effekt Stimmen');

ensure(
    $result<explicitSelection><value> eq 'sherpa-de-supertonic-7',
    'explicit voice selection is retained'
);
my $explicit-effects = find-group(
    $result<explicitSelection><children>.list,
    'Effekt Stimmen'
);
ensure(
    $explicit-effects.defined
        && $explicit-effects<children>.first(
            -> $node { ($node<value> // '') eq 'sherpa-de-supertonic-7' }
        ).defined,
    'selected effect voice is present'
);

ensure(
    $result<legacyCatalog><value> eq 'sherpa-ru-irina',
    'legacy catalog selection is retained'
);
my $legacy-cyrillic = find-group(
    $result<legacyCatalog><children>.list,
    'Kyrillisch'
);
ensure(
    $legacy-cyrillic.defined
        && $legacy-cyrillic<children>.first(
            -> $node { ($node<value> // '') eq 'sherpa-ru-irina' }
        ).defined,
    'legacy Russian voice is present in Kyrillisch'
);

say 'PASS: five groups, all styles selectable, retained selection, legacy catalog fallback';
