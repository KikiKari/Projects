#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "a79f1a0205e6ed3ec7f9e586fc2080bc61676c5ad41f8540b30b021c0dc30964", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "powershell"}
# test_peak_limiter.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# PowerShell does not have built-in testing framework like Node.js, so we'll implement basic assertions manually
# We also need to simulate the required functions from content-core.js

# Simulate content-core.js functions
function Create-PeakLimiter($rate) {
    # This is a simplified mock implementation
    $delaySamples = [Math]::Floor(0.005 * $rate) # 5ms delay
    $gain = 1.0
    
    return @{
        delaySamples = $delaySamples
        process = {
            param($input, $output, $enabled, $strength)
            # Simplified processing logic
            for ($i = 0; $i -lt $input[0].Length; $i++) {
                foreach ($channelIndex in 0..($input.Length - 1)) {
                    if ($enabled) {
                        $attenuation = [Math]::Pow(10, (Limitor-StrengthToDbfs -strength) / 20)
                        $output[$channelIndex][$i] = $input[$channelIndex][$i] * $attenuation
                    } else {
                        $output[$channelIndex][$i] = $input[$channelIndex][$i]
                    }
                }
            }
        }
    }
}

function Limitor-StrengthToDbfs($strength) {
    return -$strength / 100 * 60 # Maps 0-100 to 0 to -60 dBFS
}

function Assert-True($condition, $message) {
    if (-not $condition) {
        throw "Assertion failed: $message"
    }
}

function Assert-Equal($actual, $expected, $message) {
    if ($actual -ne $expected) {
        throw "Assertion failed: Expected '$expected' but got '$actual'. $message"
    }
}

function Get-Peak($channel) {
    $max = 0
    foreach ($value in $channel) {
        $absValue = [Math]::Abs($value)
        if ($absValue -gt $max) {
            $max = $absValue
        }
    }
    return $max
}

function Render-Signal($signal, $strength, $rate = 48000, $enabled = $true) {
    $kernel = Create-PeakLimiter $rate
    $output = @()
    
    foreach ($channel in $signal) {
        $newChannel = New-Object float[] ($channel.Length + $kernel.delaySamples)
        for ($i = 0; $i -lt $channel.Length; $i++) {
            $newChannel[$i] = $channel[$i]
        }
        $output += , $newChannel
    }
    
    for ($start = 0; $start -lt $output[0].Length; $start += 128) {
        $length = [Math]::Min(128, $output[0].Length - $start)
        
        $inputChannels = @()
        foreach ($channel in $signal) {
            $inputChannel = New-Object float[] $length
            for ($i = 0; $i -lt $length; $i++) {
                $index = $start + $i
                if ($index -lt $channel.Length) {
                    $inputChannel[$i] = $channel[$index]
                } else {
                    $inputChannel[$i] = 0
                }
            }
            $inputChannels += , $inputChannel
        }
        
        $outputChannels = @()
        foreach ($channel in $output) {
            $outputChannels += , ($channel | Select-Object -Skip $start -First $length)
        }
        
        & $kernel.process $inputChannels $outputChannels $enabled $strength
    }
    
    return @{ 
        output = $output
        delay = $kernel.delaySamples 
    }
}

# Test cases
foreach ($rate in @(44100, 48000, 96000)) {
    Write-Host "Testing isolated and high-frequency peaks at $rate Hz"
    
    $signal = New-Object float[] $rate
    $signal[1] = 1
    $signal[127] = -1
    for ($i = 1000; $i -lt 1100; $i++) {
        $signal[$i] = [Math]::Sin(2 * [Math]::PI * 8000 * $i / $rate)
    }
    
    $previous = 1
    foreach ($strength in @(25, 75, 100)) {
        $result = Render-Signal @($signal) $strength $rate
        $measured = Get-Peak $result.output[0]
        $ceiling = [Math]::Pow(10, (Limitor-StrengthToDbfs $strength) / 20)
        
        Assert-True ($measured -le $ceiling + 1e-7) "$measured exceeds $ceiling"
        Assert-True ($measured -lt $previous) "higher strength must attenuate more"
        Assert-True ($result.delay / $rate -le 0.01)
        $previous = $measured
    }
}

Write-Host "Testing bypass preserves every sample with documented delay"

$signal = New-Object float[] 10000
for ($i = 0; $i -lt 10000; $i++) {
    $signal[$i] = [Math]::Sin($i * 0.7) * 0.8
}
$result = Render-Signal @($signal) 100 48000 $false

$outputSlice = $result.output[0] | Select-Object -Skip $result.delay
Assert-Equal ($outputSlice -join ",") ($signal -join ",") "Bypass should preserve all samples"

Write-Host "Testing quiet speech-band signal is not permanently attenuated"

$signal = New-Object float[] 48000
for ($i = 0; $i -lt 48000; $i++) {
    $signal[$i] = 0.01 * [Math]::Sin($i * 2 * [Math]::PI * 200 / 48000)
}
$result = Render-Signal @($signal) 100

$outputSlice = $result.output[0] | Select-Object -Skip $result.delay
Assert-Equal ($outputSlice -join ",") ($signal -join ",") "Quiet speech-band signal should not be attenuated"

Write-Host "Testing linked stereo gain preserves balance and limits either channel"

$left = New-Object float[] 1000
$left[127] = 0.5
$right = New-Object float[] 1000
$right[127] = 1
$result = Render-Signal @($left, $right) 100

$ratio = $result.output[0][127 + $result.delay] * 2
Assert-Equal $ratio $result.output[1][127 + $result.delay] "Stereo balance should be preserved"
Assert-True ((Get-Peak $result.output[1]) -le ([Math]::Pow(10, (-30 / 20)) + 1e-7)) "Right channel should be limited"

Write-Host "Testing gain recovery after transient and invalid samples handling"

$signal = New-Object float[] 48000
$signal[10] = 1
$signal[100] = [Double]::NaN
$signal[200] = [Double]::PositiveInfinity
for ($i = 24000; $i -lt $signal.Length; $i++) {
    $signal[$i] = 0.01
}
$result = Render-Signal @($signal) 100

foreach ($value in $result.output[0]) {
    Assert-True ([Double]::IsFinite($value)) "All output values should be finite"
}
Assert-True ($result.output[0][40000] -gt 0.00999) "Gain should recover after transient"

Write-Host "Testing empty input drains delayed audio and returns to silence"

$kernel = Create-PeakLimiter 48000
$block = @(0.01) * 128
$out = New-Object float[] 128

& $kernel.process @($block) @($out) $true 100
for ($n = 0; $n -lt 4; $n++) {
    & $kernel.process @() @($out) $true 100
}
Assert-Equal (Get-Peak $out) 0 "Output should return to silence"

Write-Host "All tests passed!"
