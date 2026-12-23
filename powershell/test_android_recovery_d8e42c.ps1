#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "b9cd922ff4589b04b8f3e244a5fc6418bb67f818a5e4ad219655f89a1ccf693a", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "powershell"}
# test_android_recovery.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$raw = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../mobile/android/app/src/main/res/raw'))

$nodeDriver = @'
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const raw = process.argv[1];
const ios = process.argv[2] === 'true';
const actions = JSON.parse(process.argv[3]);

function setup(useIos = false) {
  let now = 10000, plays = 0, seq = 0;
  const timers = new Map(), intervals = [];
  const listeners = {};
  const events = [];
  const video = {
    clientWidth: 100,
    clientHeight: 100,
    currentTime: 1,
    paused: false,
    ended: false,
    readyState: 4,
    dataset: {},
    addEventListener(n, f) { listeners[n] = f; },
    play: async () => { plays++; },
    textTracks: []
  };
  const root = {
    location: { origin: 'https://www.tiktok.com', pathname: '/@creator/live' },
    crypto: {
      randomUUID: () => `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
    },
    Date: class extends Date {
      static now() { return now; }
    },
    document: {
      scripts: [],
      body: { innerText: '' },
      querySelectorAll: s => s === 'video' ? [video] : [],
      querySelector: () => null
    },
    tlcBridge: { postMessage: s => events.push(JSON.parse(s)) },
    addEventListener(n, f) { listeners[n] = f; },
    postMessage(m) { events.push(m); },
    setInterval: f => { intervals.push(f); return intervals.length; },
    clearInterval() {},
    setTimeout: (f, ms) => {
      const id = ++seq;
      timers.set(id, { f, at: now + ms });
      return id;
    },
    clearTimeout: id => timers.delete(id)
  };

  if (useIos) {
    delete root.tlcBridge;
    root.webkit = {
      messageHandlers: {
        tlcBridge: { postMessage: m => events.push(m) }
      }
    };
  }

  root.top = root;
  vm.runInNewContext(
    fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'),
    root
  );

  return {
    dispatch(data) {
      listeners.message({
        source: vm.runInNewContext('globalThis', root),
        origin: root.location.origin,
        data: { source: 'tiktok-live-companion', ...data }
      });
    },
    root,
    video,
    events,
    timers,
    get plays() { return plays; },
    tick(ms) {
      now += ms;
      for (const f of intervals) f();
      for (const [id, timer] of [...timers]) {
        if (timer.at <= now) {
          timers.delete(id);
          timer.f();
        }
      }
    },
    api: root.TLC_MOBILE_RECOVERY
  };
}

const s = setup(ios);
const snapshots = [];

function snapshot() {
  return {
    plays: s.plays,
    timers: s.timers.size,
    pathname: s.root.location.pathname,
    currentTime: s.video.currentTime,
    events: s.events
  };
}

for (const action of actions) {
  switch (action.op) {
    case 'command':
      s.api.command(action.name, action.data);
      break;
    case 'recover':
      s.api.recover(action.reason);
      break;
    case 'dispatch':
      s.dispatch(action.data);
      break;
    case 'set-video-time':
      s.video.currentTime = action.value;
      break;
    case 'tick':
      s.tick(action.ms);
      break;
    default:
      throw new Error(`Unknown action: ${action.op}`);
  }
  snapshots.push(snapshot());
}

process.stdout.write(JSON.stringify({ ...snapshot(), snapshots }));
'@

function Invoke-Scenario {
    param(
        [Parameter(Mandatory)]
        [object[]] $Actions,
        [bool] $Ios = $false
    )

    $json = ConvertTo-Json -InputObject @($Actions) -Depth 100 -Compress
    $output = & node -e $nodeDriver $raw ([string]$Ios).ToLowerInvariant() $json 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Node scenario failed: $($output -join [Environment]::NewLine)"
    }

    try {
        return (($output -join [Environment]::NewLine) | ConvertFrom-Json -AsHashtable)
    }
    catch {
        throw "Could not read Node scenario output: $($output -join [Environment]::NewLine)"
    }
}

function Assert-Equal {
    param($Expected, $Actual, [string] $Message = 'Values differ')

    if ($Expected -cne $Actual) {
        throw "$Message. Expected: '$Expected'; actual: '$Actual'."
    }
}

function Assert-True {
    param([bool] $Condition, [string] $Message = 'Assertion failed')

    if (-not $Condition) {
        throw $Message
    }
}

function Assert-BytesEqual {
    param(
        [byte[]] $Expected,
        [byte[]] $Actual,
        [string] $Message
    )

    if ($Expected.Length -ne $Actual.Length) {
        throw "$Message. Byte lengths differ: $($Expected.Length) and $($Actual.Length)."
    }

    for ($i = 0; $i -lt $Expected.Length; $i++) {
        if ($Expected[$i] -ne $Actual[$i]) {
            throw "$Message. Bytes differ at offset $i."
        }
    }
}

function Get-EventsOfType {
    param($Result, [string] $Type)

    return @($Result.events | Where-Object { $_.type -ceq $Type })
}

$tests = [System.Collections.Generic.List[object]]::new()

$tests.Add(@{
    Name = 'player recovery waits configured interval once and never touches navigation'
    Run = {
        $r = Invoke-Scenario @(
            @{ op = 'command'; name = 'set-auto-reconnect'; data = @{ enabled = $true; delaySeconds = 3 } },
            @{ op = 'recover'; reason = 'stalled' },
            @{ op = 'tick'; ms = 2999 },
            @{ op = 'tick'; ms = 1 }
        )
        Assert-Equal 1 $r.snapshots[1].timers
        Assert-Equal 0 $r.snapshots[2].plays
        Assert-Equal 1 $r.snapshots[3].plays
        Assert-Equal '/@creator/live' $r.pathname
    }
})

$tests.Add(@{
    Name = 'user pause and VLC cancel pending recovery'
    Run = {
        foreach ($cmd in @('pause', 'set-vlc-active')) {
            $r = Invoke-Scenario @(
                @{ op = 'command'; name = 'set-auto-reconnect'; data = @{ enabled = $true } },
                @{ op = 'recover'; reason = 'stalled' },
                @{ op = 'command'; name = $cmd; data = @{ active = $true } },
                @{ op = 'tick'; ms = 4000 }
            )
            Assert-Equal 0 $r.plays "Recovery was not cancelled by '$cmd'"
        }
    }
})

$tests.Add(@{
    Name = 'media progress cancels attempt without replacing media'
    Run = {
        $r = Invoke-Scenario @(
            @{ op = 'command'; name = 'set-auto-reconnect'; data = @{ enabled = $true } },
            @{ op = 'recover'; reason = 'waiting' },
            @{ op = 'set-video-time'; value = 2 },
            @{ op = 'tick'; ms = 3000 }
        )
        Assert-Equal 0 $r.plays
        Assert-Equal 2 $r.currentTime
    }
})

$tests.Add(@{
    Name = 'caption websocket activity expires independently from menu'
    Run = {
        $r = Invoke-Scenario @(
            @{ op = 'dispatch'; data = @{ type = 'caption'; caption = @{ contents = @(@{ lang = 'de'; text = 'test' }) } } },
            @{ op = 'tick'; ms = 16000 }
        )
        $captionStates = @(Get-EventsOfType $r 'caption-state')
        Assert-True ($captionStates.Count -ge 2) 'Expected caption state events.'
        Assert-Equal $true $captionStates[0].payload.websocket
        Assert-Equal $false $captionStates[-1].payload.websocket
        Assert-Equal 15000 $captionStates[-1].payload.activityTtlMs
    }
})

$tests.Add(@{
    Name = 'Android uses byte-identical browser controller and protocol parser'
    Run = {
        $pairs = @(
            @('hook_recovery.js', 'hook-recovery.js'),
            @('recovery_hook.js', 'hook.js'),
            @('proto_main.js', 'proto-main.js')
        )
        foreach ($pair in $pairs) {
            $mobile = [System.IO.File]::ReadAllBytes((Join-Path $raw $pair[0]))
            $browserPath = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "../browser-extension/$($pair[1])"))
            $browser = [System.IO.File]::ReadAllBytes($browserPath)
            Assert-BytesEqual $mobile $browser "$($pair[0]) and $($pair[1]) differ"
        }
    }
})

$tests.Add(@{
    Name = 'iOS WebKit bridge receives correlated recovery observations'
    Run = {
        $r = Invoke-Scenario @(
            @{ op = 'tick'; ms = 1000 },
            @{ op = 'dispatch'; data = @{ type = 'caption'; caption = @{ text = 'ios-caption' } } }
        ) -Ios $true
        $observation = @(Get-EventsOfType $r 'player-observation') | Select-Object -First 1
        Assert-True ($null -ne $observation) 'Expected a player observation.'
        Assert-Equal 'top' $observation.payload.frameKind
        Assert-True ([string]$observation.payload.documentId -match '^[a-f0-9-]{36}$') 'Document ID did not match the expected format.'
        $captions = @(Get-EventsOfType $r 'caption')
        Assert-Equal 'ios-caption' $captions[-1].payload.text
    }
})

$tests.Add(@{
    Name = 'iOS and Android inject identical recovery implementations'
    Run = {
        $ios = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../mobile/ios/Resources'))
        $pairs = @(
            @('android_recovery.js', 'mobile-recovery.js'),
            @('hook_recovery.js', 'hook-recovery.js'),
            @('recovery_hook.js', 'recovery-hook.js'),
            @('export_privacy.js', 'export-privacy.js'),
            @('proto_main.js', 'proto-main.js'),
            @('content_core.js', 'content-core.js')
        )
        foreach ($pair in $pairs) {
            $androidBytes = [System.IO.File]::ReadAllBytes((Join-Path $raw $pair[0]))
            $iosBytes = [System.IO.File]::ReadAllBytes((Join-Path $ios $pair[1]))
            Assert-BytesEqual $androidBytes $iosBytes "$($pair[0]) and $($pair[1]) differ"
        }
    }
})

$tests.Add(@{
    Name = 'Connection off stops Companion chat delivery, on resumes without touching player'
    Run = {
        foreach ($useIos in @($false, $true)) {
            $actions = @(
                @{ op = 'command'; name = 'set-connection'; data = @{ enabled = $false } },
                @{ op = 'dispatch'; data = @{ type = 'chat-message'; chatMessage = @{ content = 'hidden from Companion' } } },
                @{ op = 'command'; name = 'set-connection'; data = @{ enabled = $true } },
                @{ op = 'dispatch'; data = @{ type = 'chat-message'; chatMessage = @{ content = 'visible' } } }
            )
            $r = Invoke-Scenario $actions -Ios $useIos
            Assert-Equal 1 (@(Get-EventsOfType $r 'chat')).Count
            Assert-Equal 0 $r.plays
        }
    }
})

$failed = 0
foreach ($test in $tests) {
    try {
        & $test.Run
        Write-Output "ok - $($test.Name)"
    }
    catch {
        $failed++
        [Console]::Error.WriteLine("not ok - $($test.Name)")
        [Console]::Error.WriteLine($_.Exception.Message)
    }
}

if ($failed -gt 0) {
    [Console]::Error.WriteLine("$failed of $($tests.Count) tests failed.")
    exit 1
}

Write-Output "All $($tests.Count) tests passed."
