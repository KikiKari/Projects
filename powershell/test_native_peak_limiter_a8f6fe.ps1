#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "6f5de1a3a2aee908c52973991a6041a5640eff53011644a7cb98ecbd9cdc532d", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "powershell"}
# test_native_peak_limiter.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

$executable = if ($args.Count -gt 0) { [string]$args[0] } else { $null }
if (-not $executable) {
    throw "Pass compiled mobile/shared/native/limiter_trace.c executable"
}

function Invoke-Process {
    param(
        [Parameter(Mandatory = $true)][string]$FileName,
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [byte[]]$InputBytes = [byte[]]@()
    )

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $FileName
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardInput = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true

    foreach ($argument in $Arguments) {
        $startInfo.ArgumentList.Add($argument)
    }

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo

    if (-not $process.Start()) {
        throw "Failed to start process: $FileName"
    }

    $outputStream = [System.IO.MemoryStream]::new()
    $outputTask = $process.StandardOutput.BaseStream.CopyToAsync($outputStream)
    $errorTask = $process.StandardError.ReadToEndAsync()

    if ($InputBytes.Length -gt 0) {
        $process.StandardInput.BaseStream.Write($InputBytes, 0, $InputBytes.Length)
    }
    $process.StandardInput.Close()

    $process.WaitForExit()
    $outputTask.GetAwaiter().GetResult()
    $errorText = $errorTask.GetAwaiter().GetResult()

    $result = [pscustomobject]@{
        Status = $process.ExitCode
        Output = $outputStream.ToArray()
        Error  = $errorText
    }

    $outputStream.Dispose()
    $process.Dispose()
    return $result
}

$contentCorePath = [System.IO.Path]::GetFullPath(
    (Join-Path $PSScriptRoot '..\browser-extension\content-core.js')
)

$delayScript = @'
const core = require(process.argv[1]);
const rate = Number(process.argv[2]);
process.stdout.write(String(core.createPeakLimiter(rate).delaySamples));
'@

$referenceScript = @'
const core = require(process.argv[1]);
const rate = Number(process.argv[2]);
const channels = Number(process.argv[3]);
const enabled = process.argv[4] === "true";
const strength = Number(process.argv[5]);
const chunks = [];
for (;;) {
  const chunk = Buffer.alloc(65536);
  const bytesRead = require("node:fs").readSync(0, chunk, 0, chunk.length, null);
  if (bytesRead === 0) break;
  chunks.push(chunk.subarray(0, bytesRead));
}
const wire = Buffer.concat(chunks);
const count = wire.length / (channels * 4);
const input = Array.from({ length: channels }, (_, channel) => {
  const values = new Float32Array(count);
  for (let i = 0; i < count; i++) {
    values[i] = wire.readFloatLE((i * channels + channel) * 4);
  }
  return values;
});
const kernel = core.createPeakLimiter(rate);
const output = Buffer.alloc(wire.length);
for (let start = 0; start < count; start += 127) {
  const size = Math.min(127, count - start);
  const block = input.map(channel =>
    Float32Array.from({ length: size }, (_, i) => channel[start + i] ?? 0)
  );
  const rendered = input.map(() => new Float32Array(size));
  kernel.process(block, rendered, enabled, strength);
  for (let i = 0; i < size; i++) {
    for (let channel = 0; channel < channels; channel++) {
      output.writeFloatLE(rendered[channel][i], ((start + i) * channels + channel) * 4);
    }
  }
}
process.stdout.write(output);
'@

$cases = 0

foreach ($rate in @(44100, 48000, 96000)) {
    $delayResult = Invoke-Process -FileName 'node' -Arguments @(
        '-e', $delayScript, $contentCorePath, [string]$rate
    )

    if ($delayResult.Status -ne 0) {
        throw "Failed to get limiter delay: $($delayResult.Error)"
    }

    $delaySamples = 0
    $delayText = [System.Text.Encoding]::UTF8.GetString($delayResult.Output)
    if (-not [int]::TryParse($delayText, [ref]$delaySamples)) {
        throw "Invalid limiter delay returned by JavaScript: $delayText"
    }

    foreach ($channels in @(1, 2, 6)) {
        foreach ($settings in @(
            @{ Enabled = $false; Strength = 100 },
            @{ Enabled = $true;  Strength = 25 },
            @{ Enabled = $true;  Strength = 75 },
            @{ Enabled = $true;  Strength = 100 }
        )) {
            $enabled = [bool]$settings.Enabled
            $strength = [int]$settings.Strength
            $frames = [int][Math]::Floor(($rate * 0.25) + 0.5)
            $count = $frames + $delaySamples
            $wire = [byte[]]::new($count * $channels * 4)

            for ($i = 0; $i -lt $frames; $i++) {
                for ($channel = 0; $channel -lt $channels; $channel++) {
                    if ($i -eq 5 -or $i -eq 129) {
                        $sample = if (($channel % 2) -ne 0) { [single]-0.95 } else { [single]0.95 }
                    }
                    elseif ($i -eq 300) {
                        $sample = [single]::NaN
                    }
                    elseif ($i -eq 301) {
                        $sample = [single]::PositiveInfinity
                    }
                    else {
                        $frequency = if ($i -lt 2000) { 8000 } else { 220 }
                        $amplitude = if ($i -lt 2000) { 0.9 } else { 0.01 }
                        $value = (($channel + 1) / [double]$channels) *
                            [Math]::Sin($i * 2.0 * [Math]::PI * $frequency / $rate) *
                            $amplitude
                        $sample = [single]$value
                    }

                    $offset = ($i * $channels + $channel) * 4
                    $sampleBytes = [BitConverter]::GetBytes([single]$sample)
                    [Array]::Copy($sampleBytes, 0, $wire, $offset, 4)
                }
            }

            $nativeResult = Invoke-Process -FileName $executable -Arguments @(
                [string]$rate,
                [string]$channels,
                $(if ($enabled) { '1' } else { '0' }),
                [string]$strength
            ) -InputBytes $wire

            if ($nativeResult.Status -ne 0) {
                throw "Native limiter failed with status $($nativeResult.Status): $($nativeResult.Error)"
            }
            if ($nativeResult.Output.Length -ne $wire.Length) {
                throw "Native limiter returned $($nativeResult.Output.Length) bytes; expected $($wire.Length)."
            }

            $referenceResult = Invoke-Process -FileName 'node' -Arguments @(
                '-e',
                $referenceScript,
                $contentCorePath,
                [string]$rate,
                [string]$channels,
                $(if ($enabled) { 'true' } else { 'false' }),
                [string]$strength
            ) -InputBytes $wire

            if ($referenceResult.Status -ne 0) {
                throw "JavaScript reference limiter failed: $($referenceResult.Error)"
            }
            if ($referenceResult.Output.Length -ne $wire.Length) {
                throw "JavaScript reference returned $($referenceResult.Output.Length) bytes; expected $($wire.Length)."
            }

            $maxError = 0.0
            for ($start = 0; $start -lt $count; $start += 127) {
                $size = [Math]::Min(127, $count - $start)
                for ($i = 0; $i -lt $size; $i++) {
                    for ($channel = 0; $channel -lt $channels; $channel++) {
                        $offset = (($start + $i) * $channels + $channel) * 4
                        $actual = [BitConverter]::ToSingle($nativeResult.Output, $offset)
                        $expected = [BitConverter]::ToSingle($referenceResult.Output, $offset)

                        if ([float]::IsNaN($actual) -or [float]::IsInfinity($actual)) {
                            throw "Native output is not finite at sample $($start + $i), channel $channel."
                        }

                        $error = [Math]::Abs([double]$actual - [double]$expected)
                        if ($error -gt $maxError) {
                            $maxError = $error
                        }
                    }
                }
            }

            if ($maxError -gt 1e-7) {
                throw "$rate/$channels/$enabled/$strength`: $maxError"
            }

            $cases++
        }
    }
}

Write-Output "$cases native/JavaScript PCM equivalence cases passed (error <= 1e-7)."
