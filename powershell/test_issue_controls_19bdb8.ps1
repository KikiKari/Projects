#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "857176d458252c5e2c280c789c104a45a989d0ece6d8e49c612fa71f30037aa5", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "powershell"}
# test_issue_controls.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$sourcePath = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../browser-extension/sidepanel.js'))
$corePath = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../browser-extension/content-core.js'))

$bridge = @'
const fs = require('node:fs');
const vm = require('node:vm');
const sourcePath = process.argv[2];
const corePath = process.argv[3];
const testId = process.argv[1];
const source = fs.readFileSync(sourcePath, 'utf8');
const core = require(corePath);

function fragment(start, end) {
  const a = source.indexOf(start);
  const b = source.indexOf(end, a + start.length);
  if (a < 0 || b <= a) throw new Error(`Could not find fragment: ${start}`);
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

async function run() {
  if (testId === 'speech') {
    const spokenCounts = [];
    const queueCounts = [];
    for (const enabled of [false, true]) {
      const spoken = [];
      const s = {
        core,
        filterExternalSpeechTriggers: enabled,
        speechEnabled: true,
        speechQueue: [],
        elements: { 'speech-status': {} },
        pumpSpeech() {},
        speechText: item => `Autor sagt ${item.content}`,
        speechLang: () => 'de',
        serviceSpeech: async text => spoken.push(text),
        browserSpeech: async () => { throw new Error('unexpected fallback'); }
      };
      const ctx = vm.createContext(s);
      vm.runInContext(fragment('  async function speakItem(', '  async function pumpSpeech('), ctx);
      vm.runInContext(fragment('  function enqueueSpeech(', '  function '), ctx);
      for (const content of ['.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer']) {
        await s.speakItem({ content });
        s.enqueueSpeech({ content });
      }
      spokenCounts.push(spoken.length);
      queueCounts.push(s.speechQueue.length);
    }
    return { spokenCounts, queueCounts };
  }

  if (testId === 'speech-switch') {
    const s = {
      ...controls(),
      speechEnabled: false,
      send: async () => {},
      refresh: async () => {},
      activateSpeech() { s.speechEnabled = true; },
      stopSpeech() { s.speechEnabled = false; }
    };
    vm.runInNewContext(fragment(
      '  elements["toggle-speech"].addEventListener',
      '  elements["speech-volume"].addEventListener'
    ), s);
    await s.elements['toggle-speech'].click();
    const afterFirst = s.speechEnabled;
    s.send = async () => { throw Error('failed'); };
    await s.elements['toggle-speech'].click();
    const afterFailure = s.speechEnabled;
    const failureText = s.elements['speech-status'].textContent;
    s.send = async () => {};
    await s.elements['toggle-speech'].click();
    return {
      afterFirst,
      afterFailure,
      failureText,
      afterSuccess: s.speechEnabled
    };
  }

  if (testId === 'connection-switch') {
    const calls = [];
    const s = {
      ...controls(),
      currentState: { hook: { armed: false } },
      send: async cmd => calls.push(cmd),
      refresh: async () => { s.currentState.hook.armed = !s.currentState.hook.armed; }
    };
    vm.runInNewContext(fragment(
      '  elements["toggle-hook"].addEventListener',
      '  elements["reset-tab"].addEventListener'
    ), s);
    await s.elements['toggle-hook'].click();
    await s.elements['toggle-hook'].click();
    const commands = calls.slice();
    s.send = async () => { throw Error('failed'); };
    await s.elements['toggle-hook'].click();
    return {
      commands,
      armedAfterFailure: s.currentState.hook.armed,
      noticeText: s.elements.notice.textContent
    };
  }

  if (testId === 'connection-dialog') {
    const s = controls();
    vm.runInNewContext(fragment(
      '  elements["open-connection-settings"].addEventListener',
      '  elements["open-speech-settings"].addEventListener'
    ), s);
    let key;
    s.document.addEventListener = (name, fn) => { key = fn; };
    vm.runInNewContext(fragment(
      '  document.addEventListener("keydown"',
      '  elements["keep-speech-active"].addEventListener'
    ), s);
    s.elements['open-connection-settings'].click();
    const opened = !s.elements['connection-settings-modal'].hidden;
    const focusedOnOpen = s.document.activeElement === s.elements['close-connection-settings'];

    const first = s.elements['close-connection-settings'];
    const last = s.elements['quick-recover-seconds'];
    s.elements['connection-settings-modal'].querySelectorAll = () => [first, last];

    let prevented = 0;
    key({ key: 'Tab', shiftKey: true, preventDefault() { prevented++; } });
    const shiftTabFocusesLast = s.document.activeElement === last;
    key({ key: 'Tab', shiftKey: false, preventDefault() { prevented++; } });
    const tabFocusesFirst = s.document.activeElement === first;
    const preventedCount = prevented;

    key({ key: 'Escape' });
    return {
      opened,
      focusedOnOpen,
      shiftTabFocusesLast,
      tabFocusesFirst,
      preventedCount,
      closedOnEscape: s.elements['connection-settings-modal'].hidden,
      focusReturned: s.document.activeElement === s.elements['open-connection-settings']
    };
  }

  throw new Error(`Unknown test: ${testId}`);
}

run().then(result => process.stdout.write(JSON.stringify(result))).catch(error => {
  console.error(error && error.stack ? error.stack : String(error));
  process.exitCode = 1;
});
'@

function Invoke-Bridge([string] $TestId) {
    $output = & node -e $bridge $TestId $sourcePath $corePath 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Node bridge failed for '$TestId': $($output -join [Environment]::NewLine)"
    }

    $json = $output -join [Environment]::NewLine
    return ConvertFrom-Json -InputObject $json -AsHashtable
}

function Assert-Equal($Actual, $Expected, [string] $Message) {
    if ($Actual -ne $Expected) {
        throw "$Message (expected '$Expected', got '$Actual')"
    }
}

function Assert-Matches([string] $Actual, [string] $Pattern, [string] $Message) {
    if ($Actual -notmatch $Pattern) {
        throw "$Message (got '$Actual')"
    }
}

$speech = Invoke-Bridge 'speech'
Assert-Equal $speech.spokenCounts[0] 5 'Unfiltered speech count'
Assert-Equal $speech.spokenCounts[1] 2 'Filtered speech count'
Assert-Equal $speech.queueCounts[0] 5 'Unfiltered queue count'
Assert-Equal $speech.queueCounts[1] 2 'Filtered queue count'

$speechSwitch = Invoke-Bridge 'speech-switch'
Assert-Equal $speechSwitch.afterFirst $true 'Speech switch should turn on after success'
Assert-Equal $speechSwitch.afterFailure $true 'Speech switch should retain its state after failure'
Assert-Matches $speechSwitch.failureText 'failed' 'Speech status should report the failure'
Assert-Equal $speechSwitch.afterSuccess $false 'Speech switch should turn off after success'

$connectionSwitch = Invoke-Bridge 'connection-switch'
Assert-Equal ($connectionSwitch.commands -join ',') 'TLC_ENABLE_HOOK,TLC_DISABLE_HOOK' 'Connection switch commands'
Assert-Equal $connectionSwitch.armedAfterFailure $false 'Connection state should remain unchanged after rejection'
Assert-Matches $connectionSwitch.noticeText 'failed' 'Notice should report the connection failure'

$dialog = Invoke-Bridge 'connection-dialog'
Assert-Equal $dialog.opened $true 'Connection dialog should open'
Assert-Equal $dialog.focusedOnOpen $true 'Opening the dialog should focus its close button'
Assert-Equal $dialog.shiftTabFocusesLast $true 'Shift+Tab should wrap focus to the last control'
Assert-Equal $dialog.tabFocusesFirst $true 'Tab should wrap focus to the first control'
Assert-Equal $dialog.preventedCount 2 'Both wrapping Tab presses should be prevented'
Assert-Equal $dialog.closedOnEscape $true 'Escape should close the dialog'
Assert-Equal $dialog.focusReturned $true 'Closing the dialog should restore focus'
