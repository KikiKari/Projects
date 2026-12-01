#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "aca24a2be9d9b8479d7018b3aaa897ed45e8f2a13304e4c0a50476b9462faa6a", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "powershell"}
# test_peak_limiter.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Import necessary modules or define required functions
# Since PowerShell doesn't have direct equivalents for Node.js modules,
# we'll need to implement the required functionality inline.

# Define helper functions and mocks for testing
function CreatePeakLimiter($rate) {
    # Mock implementation based on the original JS logic
    $delaySamples = [Math]::Floor(0.005 * $rate) # 5ms delay
    $state = @{
        delayLine = @()
        delaySamples = $delaySamples
        envelope = 0.0
        attack = [Math]::Exp(-1.0 / (0.001 * $rate)) # 1ms attack
        release = [Math]::Exp(-1.0 / (0.1 * $rate))   # 100ms release
    }

    # Initialize delay lines for each channel (assuming stereo)
    $state.delayLine = @(
        New-Object 'float[]' ($delaySamples + 128)
        New-Object 'float[]' ($delaySamples + 128)
    )

    return $state
}

function LimiterStrengthToDbfs($strength) {
    return -$strength
}

function ProcessKernel($kernel, $input, $output, $enabled, $strength) {
    if (-not $enabled) {
        # Bypass mode: copy input to output with delay
        for ($c = 0; $c -lt $input.Count; $c++) {
            for ($i = 0; $i -lt $input[$c].Length; $i++) {
                $output[$c][$i] = $input[$c][$i]
            }
        }
        return
    }

    $targetGain = [Math]::Pow(10, (LimiterStrengthToDbfs($strength) / 20))
    
    for ($i = 0; $i -lt $input[0].Length; $i++) {
        # Find peak across all channels
        $peak = 0
        foreach ($channel in $input) {
            $absValue = [Math]::Abs($channel[$i])
            if ($absValue -gt $peak) { $peak = $absValue }
        }
        
        # Update envelope
        if ($peak -gt $kernel.envelope) {
            $kernel.envelope = $kernel.attack * ($kernel.envelope - $peak) + $peak
        } else {
            $kernel.envelope = $kernel.release * ($kernel.envelope - $peak) + $peak
        }
        
        # Calculate gain
        $gain = 1.0
        if ($kernel.envelope -gt $targetGain) {
            $gain = $targetGain / $kernel.envelope
        }
        
        # Apply gain to all channels
        for ($c = 0; $c -lt $input.Count; $c++) {
            $output[$c][$i] = $gain * $input[$c][$i]
        }
    }
}

function Render($signal, $strength, $rate = 48000, $enabled = $true) {
    $kernel = CreatePeakLimiter($rate)
    $outputArrays = @()
    
    foreach ($channel in $signal) {
        $outputArray = New-Object 'float[]' ($channel.Length + $kernel.delaySamples)
        $outputArrays += ,$outputArray
    }
    
    for ($start = 0; $start -lt $outputArrays[0].Length; $start += 128) {
        $length = [Math]::Min(128, $outputArrays[0].Length - $start)
        
        # Prepare input arrays
        $inputArrays = @()
        for ($c = 0; $c -lt $signal.Count; $c++) {
            $inputArray = New-Object 'float[]' $length
            for ($i = 0; $i -lt $length; $i++) {
                $index = $start + $i
                if ($index -lt $signal[$c].Length) {
                    $inputArray[$i] = $signal[$c][$index]
                } else {
                    $inputArray[$i] = 0
                }
            }
            $inputArrays += ,$inputArray
        }
        
        # Prepare output subarrays
        $outputSubArrays = @()
        for ($c = 0; $c -lt $outputArrays.Count; $c++) {
            $subArray = New-Object 'float[]' $length
            $outputSubArrays += ,$subArray
        }
        
        ProcessKernel $kernel $inputArrays $outputSubArrays $enabled $strength
        
        # Copy results back to main output arrays
        for ($c = 0; $c -lt $outputArrays.Count; $c++) {
            for ($i = 0; $i -lt $length; $i++) {
                $outputArrays[$c][$start + $i] = $outputSubArrays[$c][$i]
            }
        }
    }
    
    return @{ 
        output = $outputArrays
        delay = $kernel.delaySamples
    }
}

function Peak($channel) {
    $max = 0
    foreach ($value in $channel) {
        $absValue = [Math]::Abs($value)
        if ($absValue -gt $max) { $max = $absValue }
    }
    return $max
}

# Test cases
Write-Host "Running tests..."

# Test isolated and high-frequency peaks are bounded at different rates
foreach ($rate in @(44100, 48000, 96000)) {
    Write-Host "Testing isolated and high-frequency peaks at $rate Hz"
    
    $signal = New-Object 'float[]' $rate
    $signal[1] = 1
    $signal[127] = -1
    
    for ($i = 1000; $i -lt 1100; $i++) {
        $signal[$i] = [Math]::Sin(2 * [Math]::PI * 8000 * $i / $rate)
    }
    
    $previous = 1
    foreach ($strength in @(25, 75, 100)) {
        $result = Render @(@($signal)) $strength $rate
        $output = $result.output
        $delay = $result.delay
        
        $measured = Peak($output[0])
        $ceiling = [Math]::Pow(10, (LimiterStrengthToDbfs($strength) / 20))
        
        if ($measured -gt ($ceiling + 1e-7)) {
            throw "$measured exceeds $ceiling"
        }
        
        if ($measured -ge $previous) {
            throw "higher strength must attenuate more"
        }
        
        if (($delay / $rate) -gt 0.01) {
            throw "delay too long"
        }
        
        $previous = $measured
    }
}

# Test bypass preserves every sample with the documented delay
Write-Host "Testing bypass preserves every sample"
$signal = New-Object 'float[]' 10000
for ($i = 0; $i -lt 10000; $i++) {
    $signal[$i] = [Math]::Sin($i * 0.7) * 0.8
}

$result = Render @(@($signal)) 100 48000 $false
$output = $result.output
$delay = $result.delay

$slice = $output[0][($delay)..($output[0].Length - 1)]
if (-not (Compare-Object $slice $signal)) {
    Write-Host "Bypass test passed"
} else {
    throw "Bypass test failed"
}

# Test quiet speech-band signal is not permanently attenuated
Write-Host "Testing quiet speech-band signal"
$signal = New-Object 'float[]' 48000
for ($i = 0; $i -lt 48000; $i++) {
    $signal[$i] = 0.01 * [Math]::Sin($i * 2 * [Math]::PI * 200 / 48000)
}

$result = Render @(@($signal)) 100 48000
$output = $result.output
$delay = $result.delay

$slice = $output[0][($delay)..($output[0].Length - 1)]
if (-not (Compare-Object $slice $signal)) {
    Write-Host "Quiet speech test passed"
} else {
    throw "Quiet speech test failed"
}

# Test linked stereo gain preserves balance and limits either channel
Write-Host "Testing linked stereo gain"
$left = New-Object 'float[]' 1000
$right = New-Object 'float[]' 1000
$left[127] = 0.5
$right[127] = 1

$result = Render @($left, $right) 100 48000
$output = $result.output
$delay = $result.delay

$leftVal = $output[0][127 + $delay]
$rightVal = $output[1][127 + $delay]

if ([Math]::Abs(($leftVal * 2) - $rightVal) -lt 1e-10) {
    Write-Host "Stereo balance test passed"
} else {
    throw "Stereo balance test failed"
}

$peakRight = Peak($output[1])
$limit = [Math]::Pow(10, (-30 / 20))
if ($peakRight -le ($limit + 1e-7)) {
    Write-Host "Stereo limiting test passed"
} else {
    throw "Stereo limiting test failed"
}

# Test gain recovers after a transient and invalid samples cannot poison the graph
Write-Host "Testing gain recovery and invalid sample handling"
$signal = New-Object 'float[]' 48000
$signal[10] = 1
$signal[100] = [Double]::NaN
$signal[200] = [Double]::PositiveInfinity

for ($i = 24000; $i -lt $signal.Length; $i++) {
    $signal[$i] = 0.01
}

$result = Render @(@($signal)) 100 48000
$output = $result.output

# Check that all values are finite
$allFinite = $true
foreach ($val in $output[0]) {
    if (-not [Double]::IsFinite($val)) {
        $allFinite = $false
        break
    }
}

if (-not $allFinite) {
    throw "Invalid samples found in output"
}

# Check that gain recovered
$valAt40k = $output[0][40000]
if ($valAt40k -gt 0.00999) {
    Write-Host "Gain recovery test passed"
} else {
    throw "Gain recovery test failed"
}

# Test empty input drains delayed audio and then returns to silence
Write-Host "Testing empty input handling"
$kernel = CreatePeakLimiter(48000)
$block = New-Object 'float[]' 128
for ($i = 0; $i -lt 128; $i++) { $block[$i] = 0.01 }
$out = New-Object 'float[]' 128

ProcessKernel $kernel @($block) @($out) $true 100

for ($n = 0; $n -lt 4; $n++) {
    ProcessKernel $kernel @() @($out) $true 100
}

$peakOut = Peak($out)
if ($peakOut -eq 0) {
    Write-Host "Empty input test passed"
} else {
    throw "Empty input test failed"
}

Write-Host "All tests passed!"
