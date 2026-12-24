#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "16f0fb613e1a66c734829944f14d17d76f0f61dd08649bfadaf7a1295c8c08a8", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "lua"}
-- test_voice_groups.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local script_path = arg[0] or ""
local script_dir = script_path:match("^(.*)[/\\][^/\\]+$") or "."

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local runner = [=[
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const dir = process.argv[2];
const source = fs.readFileSync(path.join(dir, '../browser-extension/sidepanel.js'), 'utf8');
const {voices} = JSON.parse(fs.readFileSync(path.join(dir, '../companion-service/voice-catalog.json'), 'utf8'));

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

vm.runInContext(
  source.slice(source.indexOf('  const BASE_VOICE_ORDER'), source.indexOf('  const core =')),
  context
);
vm.runInContext(
  source.slice(source.indexOf('  function sherpaSpeechVoices'), source.indexOf('  async function loadSpeechVoices')),
  context
);

function group(label) {
  return select.children.find(node => node.label === label);
}

function emit(name, value) {
  process.stdout.write(name + '=' + String(value) + '\n');
}

context.setSpeechVoiceOptions([], voices);
for (const label of ['Kyrillisch', 'Asiatisch', 'Abjad', 'Indisch', 'Effekt Stimmen']) {
  const node = group(label);
  emit('group_' + label, Boolean(node));
  emit('group_size_' + label, node ? node.children.length : 0);
}
const effects = group('Effekt Stimmen');
emit('initial_effect_count', effects ? effects.children.length : 0);
emit('initial_selection', select.value);

context.setSpeechVoiceOptions([{id: 'sherpa-de-supertonic-7', name: 'Stil 3', group: ''}], voices);
const styledEffects = group('Effekt Stimmen');
emit('styled_selection', select.value);
emit(
  'styled_effect_contains_selection',
  Boolean(styledEffects && styledEffects.children.find(node => node.value === select.value))
);

context.speechVoiceName = 'sherpa-ru-irina';
context.setSpeechVoiceOptions([], voices.map(({group, ...voice}) => voice));
const cyrillic = group('Kyrillisch');
emit('legacy_selection', select.value);
emit(
  'legacy_cyrillic_contains_voice',
  Boolean(cyrillic && cyrillic.children.find(node => node.value === 'sherpa-ru-irina'))
);
]=]

local temp_path = os.tmpname()
local file, open_error = io.open(temp_path, "w")
assert(file, open_error or "Could not create temporary JavaScript runner")
file:write(runner)
file:close()

local command = "node " .. shell_quote(temp_path) .. " " .. shell_quote(script_dir) .. " 2>&1"
local pipe, pipe_error = io.popen(command, "r")
if not pipe then
  os.remove(temp_path)
  error(pipe_error or "Could not run Node.js")
end

local output = pipe:read("*a")
pipe:close()
os.remove(temp_path)

local results = {}
for line in output:gmatch("[^\r\n]+") do
  local key, value = line:match("^([%w_]+)=(.*)$")
  if key then
    results[key] = value
  end
end

local function expect_true(key)
  assert(results[key] == "true", key .. " failed:\n" .. output)
end

local function expect_number(key, expected)
  assert(tonumber(results[key]) == expected, key .. " failed:\n" .. output)
end

for _, label in ipairs({"Kyrillisch", "Asiatisch", "Abjad", "Indisch", "Effekt Stimmen"}) do
  expect_true("group_" .. label)
  expect_number("group_size_" .. label, tonumber(results["group_size_" .. label]) or 0)
  assert((tonumber(results["group_size_" .. label]) or 0) >= 3, label .. " has fewer than three voices:\n" .. output)
end

expect_number("initial_effect_count", 5)
assert(results.initial_selection == "sherpa-de-supertonic-7", "Initial voice selection was not retained:\n" .. output)
assert(results.styled_selection == "sherpa-de-supertonic-7", "Styled voice selection was not retained:\n" .. output)
expect_true("styled_effect_contains_selection")
assert(results.legacy_selection == "sherpa-ru-irina", "Legacy voice selection was not retained:\n" .. output)
expect_true("legacy_cyrillic_contains_voice")

print("PASS: five groups, all styles selectable, retained selection, legacy catalog fallback")
