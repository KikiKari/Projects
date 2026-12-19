#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "f0e0fd057bfa525a36297b43a95a400841fc078e908b08344c8d9d1058093ca8", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "ruby"}
# test_voice_groups.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

require 'json'
require 'open3'

source = File.read(File.join(__dir__, '../browser-extension/sidepanel.js'))
voices = JSON.parse(File.read(File.join(__dir__, '../companion-service/voice-catalog.json')))['voices']

js_code = <<~JS
  const fs = require('node:fs');
  const vm = require('node:vm');
  const input = JSON.parse(fs.readFileSync(0, 'utf8'));
  const source = input.source;
  const voices = input.voices;
  function element(tag) { return {tag, children: [], dataset: {}, value: '', append(node) { this.children.push(node); }}; }
  const select = element('select');
  const context = vm.createContext({document:{createElement:element},elements:{'speech-voice':select},speechVoiceName:'sherpa-de-supertonic-7',voiceCatalog:voices,clearChildren(node){node.children=[];}});
  vm.runInContext(source.slice(source.indexOf('  const BASE_VOICE_ORDER'), source.indexOf('  const core =')), context);
  vm.runInContext(source.slice(source.indexOf('  function sherpaSpeechVoices'), source.indexOf('  async function loadSpeechVoices')), context);
  context.setSpeechVoiceOptions([], voices);
  const afterInitial = {
    value: select.value,
    groups: select.children.map(child => ({
      label: child.label,
      children: child.children.map(c => ({ value: c.value, label: c.label }))
    }))
  };
  context.setSpeechVoiceOptions([{id:'sherpa-de-supertonic-7',name:'Stil 3',group:''}],voices);
  const afterCustom = {
    value: select.value,
    effektHasValue: !!select.children.find(node=>node.label==='Effekt Stimmen').children.find(node=>node.value===select.value)
  };
  context.speechVoiceName='sherpa-ru-irina';
  context.setSpeechVoiceOptions([], voices.map(({group,...voice})=>voice));
  const afterLegacy = {
    value: select.value,
    kyrillischHasValue: !!select.children.find(node=>node.label==='Kyrillisch').children.find(node=>node.value==='sherpa-ru-irina')
  };
  console.log(JSON.stringify({afterInitial, afterCustom, afterLegacy}));
JS

stdin_data = JSON.generate({source: source, voices: voices})
stdout, stderr, status = Open3.capture3('node', '-e', js_code, stdin_data: stdin_data)
unless status.success?
  abort "Node failed: #{stderr}"
end
result = JSON.parse(stdout)

labels = ['Kyrillisch','Asiatisch','Abjad','Indisch','Effekt Stimmen']
groups = result['afterInitial']['groups']
labels.each do |label|
  group = groups.find { |g| g['label'] == label }
  raise "Missing group: #{label}" unless group
  raise "Group #{label} has fewer than 3 children" unless group['children'].length >= 3
end
eff
