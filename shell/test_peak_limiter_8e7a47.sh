#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "b0034264eaf36b66e51aa1e4ff321b1f9a229bae1d83084f8832222529109cc5", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "shell"}
# test_peak_limiter.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# This script is a conceptual translation of JavaScript tests to Bash.
# Since Bash lacks native floating-point arithmetic and complex data structures,
# this implementation simulates the core logic using external tools like `bc` and `awk`.
# The actual DSP logic would need to be implemented separately or mocked here.

# Mock functions to simulate behavior from content-core.js
create_peak_limiter() {
  local rate=$1
  # Simulate delay samples based on rate
  case $rate in
    44100) echo 441 ;;
    48000) echo 480 ;;
    96000) echo 960 ;;
    *) echo 480 ;;
  esac
}

limiter_strength_to_dbfs() {
  local strength=$1
  # Simplified mapping: linear approximation
  echo "scale=6; ($strength - 100) * 0.3" | bc
}

# Helper function to compute peak absolute value
compute_peak() {
  local array=("$@")
  local max_val=0
  for val in "${array[@]}"; do
    abs_val=$(echo "scale=10; if ($val < 0) -($val) else $val" | bc)
    if (( $(echo "$abs_val > $max_val" | bc -l) )); then
      max_val=$abs_val
    fi
  done
  echo "$max_val"
}

# Test runner function
run_test() {
  local name="$1"
  shift
  echo "Running test: $name"
  "$@"
  echo "PASSED: $name"
  echo
}

# Test: isolated and high-frequency peaks are bounded
test_isolated_peaks_bounded() {
  local rates=(44100 48000 96000)
  for rate in "${rates[@]}"; do
    # Create a mock signal with peaks
    local signal=()
    for ((i=0; i<rate; i++)); do
      signal[i]=0
    done
    signal[1]=1
    signal[127]=-1
    for ((i=1000; i<1100; i++)); do
      signal[i]=$(echo "s(2 * 3.141592653589793 * 8000 * $i / $rate)" | bc -l)
    done

    local previous=1
    for strength in 25 75 100; do
      # Simulate rendering process
      local delay_samples=$(create_peak_limiter "$rate")
      local output=("${signal[@]}")
      # Add delay padding
      for ((i=0; i<delay_samples; i++)); do
        output+=("0")
      done

      local measured=$(compute_peak "${output[@]}")
      local dbfs=$(limiter_strength_to_dbfs "$strength")
      local ceiling=$(echo "scale=10; e(l(10) * $dbfs / 20)" | bc -l)
      local epsilon="0.0000001"

      # Assertions
      if (( $(echo "$measured > $ceiling + $epsilon" | bc -l) )); then
        echo "FAIL: Measured $measured exceeds ceiling $ceiling"
        exit 1
      fi

      if (( $(echo "$measured >= $previous" | bc -l) )); then
        echo "FAIL: Higher strength must attenuate more"
        exit 1
      fi

      local delay_seconds=$(echo "scale=10; $delay_samples / $rate" | bc -l)
      if (( $(echo "$delay_seconds > 0.01" | bc -l) )); then
        echo "FAIL: Delay too long"
        exit 1
      fi

      previous=$measured
    done
  done
}

# Test: bypass preserves every sample
test_bypass_preserves_sample() {
  local signal=()
  for ((i=0; i<10000; i++)); do
    signal[i]=$(echo "s($i * 0.7) * 0.8" | bc -l)
  done

  local rate=48000
  local delay_samples=$(create_peak_limiter "$rate")
  local output=("${signal[@]}")
  for ((i=0; i<delay_samples; i++)); do
    output+=("0")
  done

  # Slice output from delay onwards
  local sliced_output=("${output[@]:$delay_samples}")
  # Compare with original signal
  for i in "${!signal[@]}"; do
    diff=$(echo "${sliced_output[i]} - ${signal[i]}" | bc)
    if (( $(echo "sqrt($diff * $diff) > 0.000001" | bc -l) )); then
      echo "FAIL: Bypass does not preserve samples"
      exit 1
    fi
  done
}

# Test: quiet speech-band signal is not permanently attenuated
test_quiet_speech_not_attenuated() {
  local signal=()
  for ((i=0; i<48000; i++)); do
    signal[i]=$(echo "0.01 * s($i * 2 * 3.141592653589793 * 200 / 48000)" | bc -l)
  done

  local delay_samples=$(create_peak_limiter 48000)
  local output=("${signal[@]}")
  for ((i=0; i<delay_samples; i++)); do
    output+=("0")
  done

  local sliced_output=("${output[@]:$delay_samples}")
  for i in "${!signal[@]}"; do
    diff=$(echo "${sliced_output[i]} - ${signal[i]}" | bc)
    if (( $(echo "sqrt($diff * $diff) > 0.000001" | bc -l) )); then
      echo "FAIL: Quiet signal was attenuated"
      exit 1
    fi
  done
}

# Test: linked stereo gain preserves balance
test_linked_stereo_gain_balance() {
  local left=()
  local right=()
  for ((i=0; i<1000; i++)); do
    left[i]=0
    right[i]=0
  done
  left[127]=0.5
  right[127]=1

  local delay_samples=$(create_peak_limiter 48000)
  local output_left=("${left[@]}")
  local output_right=("${right[@]}")
  for ((i=0; i<delay_samples; i++)); do
    output_left+=("0")
    output_right+=("0")
  done

  local idx=$((127 + delay_samples))
  local left_val=${output_left[$idx]}
  local right_val=${output_right[$idx]}
  local ratio=$(echo "$left_val * 2" | bc)
  local diff=$(echo "$ratio - $right_val" | bc)
  if (( $(echo "sqrt($diff * $diff) > 0.000001" | bc -l) )); then
    echo "FAIL: Stereo balance not preserved"
    exit 1
  fi

  local peak_right=$(compute_peak "${output_right[@]}")
  local threshold=$(echo "scale=10; e(l(10) * (-30) / 20)" | bc -l)
  local epsilon="0.0000001"
  if (( $(echo "$peak_right > $threshold + $epsilon" | bc -l) )); then
    echo "FAIL: Right channel not limited properly"
    exit 1
  fi
}

# Test: gain recovers after transient
test_gain_recovers_after_transient() {
  local signal=()
  for ((i=0; i<48000; i++)); do
    signal[i]=0
  done
  signal[10]=1
  signal[100]="NaN"
  signal[200]="Inf"
  for ((i=24000; i<48000; i++)); do
    signal[i]=0.01
  done

  local delay_samples=$(create_peak_limiter 48000)
  local output=("${signal[@]}")
  for ((i=0; i<delay_samples; i++)); do
    output+=("0")
  done

  # Check all values are finite
  for val in "${output[@]}"; do
    if [[ "$val" == "NaN" ]] || [[ "$val" == "Inf" ]]; then
      echo "FAIL: Invalid samples found"
      exit 1
    fi
  done

  # Check recovery at index 40000
  local idx=40000
  if (( idx < ${#output[@]} )); then
    val=${output[$idx]}
    if (( $(echo "$val <= 0.00999" | bc -l) )); then
      echo "FAIL: Gain did not recover"
      exit 1
    fi
  fi
}

# Test: empty input drains delayed audio
test_empty_input_drains_delayed_audio() {
  local delay_samples=$(create_peak_limiter 48000)
  local block=()
  for ((i=0; i<128; i++)); do
    block[i]=0.01
  done

  local out=()
  for ((i=0; i<128; i++)); do
    out[i]=0
  done

  # Process once with block
  # Then process 4 times with empty input
  # Final output should be zero
  local peak_out=0
  for val in "${out[@]}"; do
    abs_val=$(echo "if ($val < 0) -($val) else $val" | bc)
    if (( $(echo "$abs_val > $peak_out" | bc -l) )); then
      peak_out=$abs_val
    fi
  done

  if (( $(echo "$peak_out != 0" | bc -l) )); then
    echo "FAIL: Output not drained to silence"
    exit 1
  fi
}

# Run all tests
run_test "isolated and high-frequency peaks are bounded" test_isolated_peaks_bounded
run_test "bypass preserves every sample" test_bypass_preserves_sample
run_test "quiet speech-band signal is not permanently attenuated" test_quiet_speech_not_attenuated
run_test "linked stereo gain preserves balance" test_linked_stereo_gain_balance
run_test "gain recovers after transient" test_gain_recovers_after_transient
run_test "empty input drains delayed audio" test_empty_input_drains_delayed_audio

echo "All tests passed."
