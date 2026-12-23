#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "98d53ed6e7567e86418a1214bb6279dda1fa42a2516a42c43a70b28a5b7f443a", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "powershell"}
# test_android_recovery.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$androidRoot = if ($env:TLC_ANDROID_ROOT) {
    [IO.Path]::GetFullPath($env:TLC_ANDROID_ROOT)
} else {
    [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
}
$raw = Join-Path $androidRoot 'mobile/android/app/src/main/res/raw'

$nodeRunner = @'
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

const inputPath = process.argv[1];
const raw = process.argv[2];
const actions = JSON.parse(fs.readFileSync(inputPath, 'utf8'));

let now = 10000;
let plays = 0;
let seq = 0;
const timers = new Map();
const intervals = [];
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
    addEventListener(n, f) { listeners[n] = f; },
    scripts: [],
    body: { innerText: '' },
    querySelectorAll: s => s === 'video' ? [video] : [],
    querySelector: () => null
  },
  tlcBridge: { postMessage: s => events.push(JSON.parse(s)) },
  addEventListener(n, f) { listeners[n] = f; },
  postMessage(m) { events.push(m); },
  setInterval: f => {
    intervals.push(f);
    return intervals.length;
  },
  clearInterval() {},
  setTimeout: (f, ms) => {
    const id = ++seq;
    timers.set(id, { f, at: now + ms });
    return id;
  },
  clearTimeout: id => timers.delete(id)
};

if (actions.ios) {
  delete root.tlcBridge;
  root.webkit = {
    messageHandlers: {
      tlcBridge: { postMessage: m => events.push(m) }
    }
  };
}

root.top = root;
vm.runInNewContext(fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'), root);

function snapshot() {
  return {
    plays,
    timerCount: timers.size,
    pathname: root.location.pathname,
    events: events.map(event => JSON.parse(JSON.stringify(event))),
    videoTime: video.currentTime
  };
}

const snapshots = [];
for (const action of actions.steps) {
  switch (action.op) {
    case 'command':
      root.TLC_MOBILE_RECOVERY.command(action.name, action.payload);
      break;
    case 'recover':
      root.TLC_MOBILE_RECOVERY.recover(action.reason);
      break;
    case 'tick':
      now += action.ms;
      for (const f of intervals) f();
      for (const [id, timer] of [...timers]) {
        if (timer.at <= now) {
          timers.delete(id);
          timer.f();
        }
      }
      break;
    case 'dispatch':
      listeners.message({
        source: vm.runInNewContext('globalThis', root),
        origin: root.location.origin,
        data: { source: 'tiktok-live-companion', ...action.data }
      });
      break;
    case 'set-video-time':
      video.currentTime = action.time;
      break;
    default:
      throw new Error(`Unknown action: ${action.op}`);
  }
  snapshots.push(snapshot());
}

process.stdout.write(JSON.stringify({ snapshots }));
'@

function Assert-Equal {
    param(
        [Parameter(Mandatory)] $Expected,
        [Parameter(Mandatory)] $Actual,
        [Parameter(Mandatory)] [string] $Message
    )

    if ($Expected -ne $Actual) {
        throw "$Message (erwartet: '$Expected', erhalten: '$Actual')"
    }
}

function Assert-True {
    param(
        [Parameter(Mandatory)] [bool] $Condition,
        [Parameter(Mandatory)] [string] $Message
    )

    if (-not $Condition) {
        throw $Message
    }
}

function Assert-Match {
    param(
        [Parameter(Mandatory)] [string] $Actual,
        [Parameter(Mandatory)] [string] $Pattern,
        [Parameter(Mandatory)] [string] $Message
    )

    if ($Actual -notmatch $Pattern) {
        throw "$Message (Wert: '$Actual')"
    }
}

function Assert-BytesEqual {
    param(
        [Parameter(Mandatory)] [string] $FirstPath,
        [Parameter(Mandatory)] [string] $SecondPath
    )

    $first = [IO.File]::ReadAllBytes($FirstPath)
    $second = [IO.File]::ReadAllBytes($SecondPath)

    if ($first.Length -ne $second.Length) {
        throw "Dateien unterscheiden sich in der Länge: '$FirstPath' und '$SecondPath'"
    }

    for ($i = 0; $i -lt $first.Length; $i++) {
        if ($first[$i] -ne $second[$i]) {
            throw "Dateien unterscheiden sich bei Byte $i`: '$FirstPath' und '$SecondPath'"
        }
    }
}

function Invoke-Scenario {
    param(
        [Parameter(Mandatory)] [object[]] $Steps,
        [bool] $Ios = $false
    )

    $inputPath = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString() + '.json')
    $input = @{ ios = $Ios; steps = @($Steps) } | ConvertTo-Json -Depth 30 -Compress

    try {
        [IO.File]::WriteAllText($inputPath, $input, [Text.UTF8Encoding]::new($false))
        $output = & node -e $nodeRunner $inputPath $raw
        if ($LASTEXITCODE -ne 0) {
            throw "Node.js-Testlauf fehlgeschlagen (Exitcode $LASTEXITCODE)."
        }

        return (($output -join "`n") | ConvertFrom-Json -AsHashtable)
    } finally {
        Remove-Item -LiteralPath $inputPath -Force -ErrorAction SilentlyContinue
    }
}

function New-Command {
    param([string] $Name, [hashtable] $Payload = @{})
    return @{ op = 'command'; name = $Name; payload = $Payload }
}

function New-Tick {
    param([int] $Milliseconds)
    return @{ op = 'tick'; ms = $Milliseconds }
}

function New-Recover {
    param([string] $Reason)
    return @{ op = 'recover'; reason = $Reason }
}

function New-Dispatch {
    param([hashtable] $Data)
    return @{ op = 'dispatch'; data = $Data }
}

$tests = [System.Collections.Generic.List[object]]::new()

$tests.Add(@{
    Name = 'player recovery waits configured interval once and never touches navigation'
    Run = {
        $result = Invoke-Scenario @(
            (New-Command 'set-auto-reconnect' @{ enabled = $true; delaySeconds = 3 }),
            (New-Recover 'stalled'),
            (New-Tick 2999),
            (New-Tick 1)
        )
        Assert-Equal 1 $result.snapshots[1].timerCount 'Es sollte ein Timer ausstehen'
        Assert-Equal 0 $result.snapshots[2].plays 'Vor Ablauf des Intervalls darf nicht abgespielt werden'
        Assert-Equal 1 $result.snapshots[3].plays 'Nach Ablauf des Intervalls sollte abgespielt werden'
        Assert-Equal '/@creator/live' $result.snapshots[3].pathname 'Die Navigation darf nicht verändert werden'
    }
})

$tests.Add(@{
    Name = 'user pause and VLC cancel pending recovery'
    Run = {
        foreach ($command in @('pause', 'set-vlc-active')) {
            $result = Invoke-Scenario @(
                (New-Command 'set-auto-reconnect' @{ enabled = $true }),
                (New-Recover 'stalled'),
                (New-Command $command @{ active = $true }),
                (New-Tick 4000)
            )
            Assert-Equal 0 $result.snapshots[-1].plays "Der Befehl '$command' sollte die Wiederherstellung abbrechen"
        }
    }
})

$tests.Add(@{
    Name = 'media progress cancels attempt without replacing media'
    Run = {
        $result = Invoke-Scenario @(
            (New-Command 'set-auto-reconnect' @{ enabled = $true }),
            (New-Recover 'waiting'),
            @{ op = 'set-video-time'; time = 2 },
            (New-Tick 3000)
        )
        Assert-Equal 0 $result.snapshots[-1].plays 'Medienfortschritt sollte den Wiederherstellungsversuch abbrechen'
    }
})

$tests.Add(@{
    Name = 'caption websocket activity expires independently from menu'
    Run = {
        $result = Invoke-Scenario @(
            (New-Dispatch @{ type = 'caption'; caption = @{ contents = @(@{ lang = 'de'; text = 'test' }) } }),
            (New-Tick 16000)
        )
        $captionStates = @($result.snapshots[-1].events | Where-Object { $_.type -eq 'caption-state' })
        Assert-True ($captionStates.Count -gt 0) 'Es wurde kein caption-state-Ereignis gesendet'
        $event = $captionStates[-1]
        Assert-Equal $false $event.payload.websocket 'Websocket-Aktivität sollte abgelaufen sein'
        Assert-Equal 15000 $event.payload.activityTtlMs 'Unerwartete Aktivitäts-TTL'
        $initialStates = @($result.snapshots[0].events | Where-Object { $_.type -eq 'caption-state' })
        Assert-True ($initialStates.Count -gt 0) 'Es wurde kein initialer caption-state gesendet'
        Assert-Equal $true $initialStates[-1].payload.websocket 'Websocket sollte zunächst aktiv sein'
    }
})

$tests.Add(@{
    Name = 'Android uses byte-identical browser controller and protocol parser'
    Run = {
        $browserRoot = if ($env:TLC_BROWSER_ROOT) {
            [IO.Path]::GetFullPath($env:TLC_BROWSER_ROOT)
        } else {
            $androidRoot
        }
        $browser = Join-Path $browserRoot 'plugin-source/browser-extension'
        foreach ($pair in @(
            @('hook_recovery.js', 'hook-recovery.js'),
            @('recovery_hook.js', 'hook.js'),
            @('proto_main.js', 'proto-main.js')
        )) {
            Assert-BytesEqual (Join-Path $raw $pair[0]) (Join-Path $browser $pair[1])
        }
    }
})

$tests.Add(@{
    Name = 'iOS WebKit bridge receives correlated recovery observations'
    Run = {
        $result = Invoke-Scenario @(
            (New-Tick 1000),
            (New-Dispatch @{ type = 'caption'; caption = @{ text = 'ios-caption' } })
        ) -Ios $true
        $events = $result.snapshots[-1].events
        $observation = @($events | Where-Object { $_.type -eq 'player-observation' }) | Select-Object -First 1
        Assert-True ($null -ne $observation) 'Es wurde keine Player-Beobachtung gesendet'
        Assert-Equal 'top' $observation.payload.frameKind 'Unerwarteter Frame-Typ'
        Assert-Match $observation.payload.documentId '^[a-f0-9-]{36}$' 'Ungültige Dokument-ID'
        $captions = @($events | Where-Object { $_.type -eq 'caption' })
        Assert-True ($captions.Count -gt 0) 'Es wurde kein Caption-Ereignis gesendet'
        Assert-Equal 'ios-caption' $captions[-1].payload.text 'Der Caption-Text ist falsch'
    }
})

$tests.Add(@{
    Name = 'iOS and Android inject identical recovery implementations'
    Run = {
        $iosRoot = if ($env:TLC_IOS_ROOT) {
            [IO.Path]::GetFullPath($env:TLC_IOS_ROOT)
        } else {
            $androidRoot
        }
        $ios = Join-Path $iosRoot 'mobile/ios/Resources'
        foreach ($pair in @(
            @('android_recovery.js', 'mobile-recovery.js'),
            @('hook_recovery.js', 'hook-recovery.js'),
            @('recovery_hook.js', 'recovery-hook.js'),
            @('export_privacy.js', 'export-privacy.js'),
            @('proto_main.js', 'proto-main.js'),
            @('content_core.js', 'content-core.js')
        )) {
            Assert-BytesEqual (Join-Path $raw $pair[0]) (Join-Path $ios $pair[1])
        }
    }
})

$tests.Add(@{
    Name = 'Connection off stops Companion chat delivery, on resumes without touching player'
    Run = {
        foreach ($iosMode in @($false, $true)) {
            $result = Invoke-Scenario @(
                (New-Command 'set-connection' @{ enabled = $false }),
                (New-Dispatch @{ type = 'chat-message'; chatMessage = @{ content = 'hidden from Companion' } }),
                (New-Command 'set-connection' @{ enabled = $true }),
                (New-Dispatch @{ type = 'chat-message'; chatMessage = @{ content = 'visible' } })
            ) -Ios $iosMode

            $events = $result.snapshots[-1].events
            $chatEvents = @($events | Where-Object { $_.type -eq 'chat' })
            Assert-Equal 1 $chatEvents.Count 'Nach erneutem Aktivieren sollte genau eine Chat-Nachricht gesendet werden'
            Assert-Equal 'visible' $chatEvents[0].payload.content 'Die falsche Chat-Nachricht wurde gesendet'
            Assert-Equal 0 $result.snapshots[-1].plays 'Die Verbindungseinstellung darf den Player nicht starten'
        }
    }
})

$passed = 0
foreach ($test in $tests) {
    try {
        & $test.Run
        Write-Output "ok - $($test.Name)"
        $passed++
    } catch {
        throw "not ok - $($test.Name): $($_.Exception.Message)"
    }
}

Write-Output "Alle $passed Tests bestanden."
