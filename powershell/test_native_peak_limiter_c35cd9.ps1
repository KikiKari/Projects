#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "37bcc4447d654c3db9de6e17a58cc2cef9ec7e6a9a4e0af40952abe16650d785", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "powershell"}
# test_native_peak_limiter.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

$executable = if ($args.Count -gt 0) { [string]$args[0] } else { $null }
if ([string]::IsNullOrWhiteSpace($executable)) {
    throw "Pass compiled mobile/shared/native/limiter_trace.c executable"
}

$processRunnerSource = @'
using System;
using System.Diagnostics;
using System.IO;
using System.Threading.Tasks;

public sealed class PeakLimiterProcessResult
{
    public int ExitCode;
    public byte[] Stdout;
    public string Stderr;
}

public static class PeakLimiterProcessRunner
{
    public static PeakLimiterProcessResult Run(
        string fileName,
        string[] arguments,
        byte[] input,
        string environmentName,
        string environmentValue)
    {
        var startInfo = new ProcessStartInfo();
        startInfo.FileName = fileName;
        startInfo.UseShellExecute = false;
        startInfo.RedirectStandardInput = true;
        startInfo.RedirectStandardOutput = true;
        startInfo.RedirectStandardError = true;

        foreach (string argument in arguments)
            startInfo.ArgumentList.Add(argument);

        if (environmentName != null)
            startInfo.Environment[environmentName] = environmentValue;

        using (var process = new Process())
        {
            process.StartInfo = startInfo;
            if (!process.Start())
                throw new InvalidOperationException("Could not start process: " + fileName);

            Task<byte[]> outputTask = Task.Run(() =>
            {
                using (var output = new MemoryStream())
                {
                    process.StandardOutput.BaseStream.CopyTo(output);
                    return output.ToArray();
                }
            });

            Task<string> errorTask = process.StandardError.ReadToEndAsync();

            Task inputTask = Task.Run(() =>
            {
                if (input != null && input.Length > 0)
                    process.StandardInput.BaseStream.Write(input, 0, input.Length);
                process.StandardInput.Close();
            });

            process.WaitForExit();
            inputTask.GetAwaiter().GetResult();

            var result = new PeakLimiterProcessResult();
            result.ExitCode = process.ExitCode;
            result.Stdout = outputTask.GetAwaiter().GetResult();
            result.Stderr = errorTask.GetAwaiter().GetResult();
            return result;
        }
    }
}
'@

Add-Type -TypeDefinition $processRunnerSource -Language CSharp

$modulePath = [System.IO.Path]::GetFullPath(
    (Join-Path $PSScriptRoot "../browser-extension/content-core.js")
)

$referenceScript = @'
"use strict";
const { createPeakLimiter } = require(process.env.PEAK_LIMITER_MODULE);

const rate = Number(process.argv[1]);
const channels = Number(process.argv[2]);
const enabled = process.argv[3] === "1";
const strength = Number(process.argv[4]);
const frames = Math.round(rate * 0.25);
const input = Array.from({ length: channels }, (_, c) =>
  Float32Array.from({ length: frames }, (_, i) => {
    if (i === 5 || i === 129) return c % 2 ? -0.95 : 0.95;
    if (i === 300) return NaN;
    if (i === 301) return Infinity;
    return (c + 1) / channels *
      Math.sin(i * 2 * Math.PI * (i < 2000 ? 8000 : 220) / rate) *
      (i < 2000 ? 0.9 : 0.01);
  })
);

const kernel = createPeakLimiter(rate);
const count = frames + kernel.delaySamples;
const wire = Buffer.alloc(count * channels * 4);
for (let i = 0; i < count; i++) {
  for (let c = 0; c < channels; c++) {
    wire.writeFloatLE(input[c][i] ?? 0, (i * channels + c) * 4);
  }
}

const expected = Buffer.alloc(wire.length);
for (let start = 0; start < count; start += 127) {
  const size = Math.min(127, count - start);
  const block = input.map(channel =>
    Float32Array.from({ length: size }, (_, i) => channel[start + i] ?? 0)
  );
  const output = input.map(() => new Float32Array(size));
  kernel.process(block, output, enabled, strength);

  for (let i = 0; i < size; i++) {
    for (let c = 0; c < channels; c++) {
      expected.writeFloatLE(output[c][i], ((start + i) * channels + c) * 4);
    }
  }
}

process.stdout.write(Buffer.concat([wire, expected]));
'@

$cases = 0
$configurations = @(
    @{ Enabled = $false; Strength = 100 }
    @{ Enabled = $true;  Strength = 25 }
    @{ Enabled = $true;  Strength = 75 }
    @{ Enabled = $true;  Strength = 100 }
)

foreach ($rate in @(44100, 48000, 96000)) {
    foreach ($channels in @(1, 2, 6)) {
        foreach ($configuration in $configurations) {
            $enabled = [bool]$configuration.Enabled
            $enabledArgument = if ($enabled) { "1" } else { "0" }
            $strength = [int]$configuration.Strength

            $reference = [PeakLimiterProcessRunner]::Run(
                "node",
                [string[]]@(
                    "-e",
                    $referenceScript,
                    [string]$rate,
                    [string]$channels,
                    $enabledArgument,
                    [string]$strength
                ),
                $null,
                "PEAK_LIMITER_MODULE",
                $modulePath
            )

            if ($reference.ExitCode -ne 0) {
                throw "JavaScript reference failed: $($reference.Stderr)"
            }
            if (($reference.Stdout.Length % 2) -ne 0) {
                throw "JavaScript reference returned an invalid byte count."
            }

            $wireLength = [int]($reference.Stdout.Length / 2)
            if (($wireLength % 4) -ne 0) {
                throw "JavaScript reference returned an invalid PCM buffer."
            }

            $wire = [byte[]]::new($wireLength)
            [Array]::Copy($reference.Stdout, 0, $wire, 0, $wireLength)

            $rendered = [PeakLimiterProcessRunner]::Run(
                $executable,
                [string[]]@(
                    [string]$rate,
                    [string]$channels,
                    $enabledArgument,
                    [string]$strength
                ),
                $wire,
                $null,
                $null
            )

            if ($rendered.ExitCode -ne 0) {
                throw "Native limiter failed: $($rendered.Stderr)"
            }
            if ($rendered.Stdout.Length -ne $wire.Length) {
                throw "Native limiter returned $($rendered.Stdout.Length) bytes; expected $($wire.Length)."
            }

            $maxError = 0.0
            for ($offset = 0; $offset -lt $wireLength; $offset += 4) {
                $actual = [BitConverter]::ToSingle($rendered.Stdout, $offset)
                $expected = [BitConverter]::ToSingle($reference.Stdout, $wireLength + $offset)

                if ([float]::IsNaN($actual) -or [float]::IsInfinity($actual)) {
                    throw "Native limiter returned a non-finite value."
                }

                $error = [Math]::Abs([double]$actual - [double]$expected)
                if ($error -gt $maxError) {
                    $maxError = $error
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
