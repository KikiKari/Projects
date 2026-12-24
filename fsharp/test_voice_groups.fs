// abstraction-provenance: {"artifact_sha256": "a89c53e3bdd621120fb147805d7403df7326b71ccf35260b68e5f88aaaefa077", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "fsharp"}
// test_voice_groups.cjs — portiert nach fsharp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.Json

let ensure condition message =
    if not condition then failwith message

let equal expected actual message =
    ensure (expected = actual) message

let getProperty name (element: JsonElement) =
    element.GetProperty(name)

let main _ =
    let sourcePath =
        Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, "../browser-extension/sidepanel.js"))

    let catalogPath =
        Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, "../companion-service/voice-catalog.json"))

    let bridge =
        """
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
vm.runInContext(
  source.slice(source.indexOf('  const BASE_VOICE_ORDER'), source.indexOf('  const core =')),
  context
);
vm.runInContext(
  source.slice(source.indexOf('  function sherpaSpeechVoices'), source.indexOf('  async function loadSpeechVoices')),
  context
);
context.setSpeechVoiceOptions([], voices);
const initialGroups = select.children.map(group => ({
  label: group.label,
  count: group.children.length
}));
const effectGroup = select.children.find(node => node.label === 'Effekt Stimmen');
const initialEffectCount = effectGroup ? effectGroup.children.length : -1;
const initialSelection = select.value;

context.setSpeechVoiceOptions(
  [{id: 'sherpa-de-supertonic-7', name: 'Stil 3', group: ''}],
  voices
);
const styleSelection = select.value;
const styleEffectContainsSelection = Boolean(
  select.children
    .find(node => node.label === 'Effekt Stimmen')
    ?.children.find(node => node.value === select.value)
);

context.speechVoiceName = 'sherpa-ru-irina';
context.setSpeechVoiceOptions([], voices.map(({group, ...voice}) => voice));
const legacySelection = select.value;
const legacyCyrillicContainsSelection = Boolean(
  select.children
    .find(node => node.label === 'Kyrillisch')
    ?.children.find(node => node.value === 'sherpa-ru-irina')
);

process.stdout.write(JSON.stringify({
  initialGroups,
  initialEffectCount,
  initialSelection,
  styleSelection,
  styleEffectContainsSelection,
  legacySelection,
  legacyCyrillicContainsSelection
}));
"""

    let startInfo = ProcessStartInfo("node")
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    startInfo.ArgumentList.Add("-e")
    startInfo.ArgumentList.Add(bridge)
    startInfo.ArgumentList.Add(sourcePath)
    startInfo.ArgumentList.Add(catalogPath)

    use process = new Process(StartInfo = startInfo)
    ensure (process.Start()) "Could not start Node.js."
    let output = process.StandardOutput.ReadToEnd()
    let errorOutput = process.StandardError.ReadToEnd()
    process.WaitForExit()

    ensure
        (process.ExitCode = 0)
        (if String.IsNullOrWhiteSpace(errorOutput) then
             $"Node.js exited with code {process.ExitCode}."
         else
             errorOutput)

    use document = JsonDocument.Parse(output)
    let root = document.RootElement
    let groups = getProperty "initialGroups" root |> fun value -> value.EnumerateArray() |> Seq.toArray

    for label in [| "Kyrillisch"; "Asiatisch"; "Abjad"; "Indisch"; "Effekt Stimmen" |] do
        let group = groups |> Array.tryFind (fun item -> getProperty "label" item |> fun value -> value.GetString() = label)
        match group with
        | Some item ->
            ensure
                (getProperty "count" item |> fun value -> value.GetInt32() >= 3)
                label
        | None ->
            failwith label

    equal 5 (getProperty "initialEffectCount" root).GetInt32() "Effect voice count"
    equal "sherpa-de-supertonic-7" ((getProperty "initialSelection" root).GetString()) "Initial selection"
    equal "sherpa-de-supertonic-7" ((getProperty "styleSelection" root).GetString()) "Style selection"
    ensure
        ((getProperty "styleEffectContainsSelection" root).GetBoolean())
        "Selected style was not found in the effect group."
    equal "sherpa-ru-irina" ((getProperty "legacySelection" root).GetString()) "Legacy selection"
    ensure
        ((getProperty "legacyCyrillicContainsSelection" root).GetBoolean())
        "Legacy voice was not found in the Cyrillic group."

    printfn "PASS: five groups, all styles selectable, retained selection, legacy catalog fallback"
    0

[<EntryPoint>]
let entryPoint argv =
    try
        main argv
    with error ->
        eprintfn "%s" error.Message
        1
