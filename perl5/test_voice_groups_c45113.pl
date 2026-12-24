#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "9f1cab19919aa82d689bce1e3d4b753b525572057cdffd3aaa10dabc78e40582", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "perl5"}
# test_voice_groups.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use File::Basename qw(dirname);
use File::Spec;
use JSON::PP qw(decode_json encode_json);

my $script_dir = dirname(abs_path($0));
my $source_path = File::Spec->catfile($script_dir, '..', 'browser-extension', 'sidepanel.js');
my $catalog_path = File::Spec->catfile($script_dir, '..', 'companion-service', 'voice-catalog.json');

my $runner = <<'JS';
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(SOURCE_PATH, 'utf8');
const {voices} = JSON.parse(fs.readFileSync(CATALOG_PATH, 'utf8'));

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

function snapshot() {
  return {
    value: select.value,
    children: select.children.map(node => ({
      label: node.label,
      children: node.children.map(child => child.value)
    }))
  };
}

context.setSpeechVoiceOptions([], voices);
const initial = snapshot();

context.setSpeechVoiceOptions(
  [{id: 'sherpa-de-supertonic-7', name: 'Stil 3', group: ''}],
  voices
);
const retained = snapshot();

context.speechVoiceName = 'sherpa-ru-irina';
context.setSpeechVoiceOptions(
  [],
  voices.map(({group, ...voice}) => voice)
);
const legacy = snapshot();

console.log(JSON.stringify({initial, retained, legacy}));
JS

$runner =~ s/SOURCE_PATH/\Q@{[encode_json($source_path)]}\E/;
$runner =~ s/CATALOG_PATH/\Q@{[encode_json($catalog_path)]}\E/;

open my $node, '-|', 'node', '-e', $runner
  or die "Could not start node: $!\n";
my $output = do {
  local $/;
  <$node>
};
close $node or die "node execution failed (status $?)\n";

my $results = eval { decode_json($output) };
die "Could not decode node output: $@\n" if !$results;

sub assert_ok {
  my ($condition, $message) = @_;
  die "$message\n" unless $condition;
}

sub assert_equal {
  my ($actual, $expected, $message) = @_;
  die "$message\n" unless defined($actual) && $actual eq $expected;
}

sub find_group {
  my ($state, $label) = @_;
  for my $group (@{$state->{children}}) {
    return $group if defined($group->{label}) && $group->{label} eq $label;
  }
  return;
}

for my $label ('Kyrillisch', 'Asiatisch', 'Abjad', 'Indisch', 'Effekt Stimmen') {
  my $group = find_group($results->{initial}, $label);
  assert_ok($group, $label);
  assert_ok(@{$group->{children}} >= 3, $label);
}

my $effect_group = find_group($results->{initial}, 'Effekt Stimmen');
assert_equal(scalar @{$effect_group->{children}}, 5, 'Effekt Stimmen');

assert_equal($results->{initial}->{value}, 'sherpa-de-supertonic-7', 'Initial selection');
assert_equal($results->{retained}->{value}, 'sherpa-de-supertonic-7', 'Retained selection');

$effect_group = find_group($results->{retained}, 'Effekt Stimmen');
assert_ok(
  scalar grep { defined($_) && $_ eq $results->{retained}->{value} } @{$effect_group->{children}},
  'Selected effect voice is available'
);

assert_equal($results->{legacy}->{value}, 'sherpa-ru-irina', 'Legacy selection');
my $cyrillic_group = find_group($results->{legacy}, 'Kyrillisch');
assert_ok($cyrillic_group, 'Kyrillisch');
assert_ok(
  scalar grep { defined($_) && $_ eq 'sherpa-ru-irina' } @{$cyrillic_group->{children}},
  'Legacy voice is available in Kyrillisch'
);

print "PASS: five groups, all styles selectable, retained selection, legacy catalog fallback\n";
