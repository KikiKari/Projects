// abstraction-provenance: {"artifact_sha256": "8253219f6b6f574e2f29900ce445eadf41ad8533b07668324bbc4efe246d5c3c", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "go"}
// test_peak_limiter.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"math"
	"testing"
)

// Assuming these functions exist in Go equivalent packages or are implemented
// createPeakLimiter should return an object with process method and delaySamples field
// limiterStrengthToDbfs should convert strength to dBFS

func render(signal [][]float32, strength int, rate int, enabled bool) ([][]float32, int) {
	kernel := createPeakLimiter(rate)
	
	// Create output arrays with extra space for delay
	output := make([][]float32, len(signal))
	for i := range signal {
		output[i] = make([]float32, len(signal[i])+kernel.delaySamples)
	}
	
	// Process in blocks of 128 samples
	for start := 0; start < len(output[0]); start += 128 {
		length := int(math.Min(128, float64(len(output[0])-start)))
		
		// Create input block
		input := make([][]float32, len(signal))
		for ch := range signal {
			input[ch] = make([]float32, length)
			for i := 0; i < length; i++ {
				if start+i < len(signal[ch]) {
					input[ch][i] = signal[ch][start+i]
				} else {
					input[ch][i] = 0
				}
			}
		}
		
		// Create output subarrays
		outSub := make([][]float32, len(output))
		for ch := range output {
			outSub[ch] = output[ch][start : start+length]
		}
		
		kernel.process(input, outSub, enabled, strength)
	}
	
	return output, kernel.delaySamples
}

func peak(channel []float32) float32 {
	result := float32(0)
	for _, value := range channel {
		absValue := float32(math.Abs(float64(value)))
		if absValue > result {
			result = absValue
		}
	}
	return result
}

func TestIsolatedAndHighFrequencyPeaks(t *testing.T) {
	rates := []int{44100, 48000, 96000}
	
	for _, rate := range rates {
		t.Run(fmt.Sprintf("isolated and high-frequency peaks are bounded at %d Hz", rate), func(t *testing.T) {
			signal := make([]float32, rate)
			signal[1] = 1
			signal[127] = -1
			for i := 1000; i < 1100; i++ {
				signal[i] = float32(math.Sin(2 * math.Pi * 8000 * float64(i) / float64(rate)))
			}
			
			previous := float32(1)
			strengths := []int{25, 75, 100}
			
			for _, strength := range strengths {
				output, delay := render([][]float32{signal}, strength, rate, true)
				measured := peak(output[0])
				ceiling := float32(math.Pow(10, limiterStrengthToDbfs(strength)/20))
				
				if measured > ceiling+1e-7 {
					t.Errorf("%f exceeds %f", measured, ceiling)
				}
				
				if measured >= previous {
					t.Error("higher strength must attenuate more")
				}
				
				if float32(delay)/float32(rate) > 0.01 {
					t.Error("delay too large")
				}
				
				previous = measured
			}
		})
	}
}

func TestBypassPreservesEverySample(t *testing.T) {
	signal := make([]float32, 10000)
	for i := range signal {
		signal[i] = float32(math.Sin(float64(i)*0.7)) * 0.8
	}
	
	output, delay := render([][]float32{signal}, 100, 48000, false)
	
	// Compare slices
	outputSlice := output[0][delay:]
	if len(outputSlice) != len(signal) {
		t.Error("Length mismatch")
	}
	for i := range signal {
		if outputSlice[i] != signal[i] {
			t.Errorf("Mismatch at index %d: got %f, want %f", i, outputSlice[i], signal[i])
			break
		}
	}
}

func TestQuietSpeechBandSignalNotPermanentlyAttenuated(t *testing.T) {
	signal := make([]float32, 48000)
	for i := range signal {
		signal[i] = 0.01 * float32(math.Sin(float64(i)*2*math.Pi*200/48000))
	}
	
	output, delay := render([][]float32{signal}, 100, 48000, true)
	
	// Compare slices
	outputSlice := output[0][delay:]
	if len(outputSlice) != len(signal) {
		t.Error("Length mismatch")
	}
	for i := range signal {
		if math.Abs(float64(outputSlice[i]-signal[i])) > 1e-9 {
			t.Errorf("Mismatch at index %d: got %f, want %f", i, outputSlice[i], signal[i])
			break
		}
	}
}

func TestLinkedStereoGain(t *testing.T) {
	left := make([]float32, 1000)
	right := make([]float32, 1000)
	left[127] = 0.5
	right[127] = 1
	
	output, delay := render([][]float32{left, right}, 100, 48000, true)
	
	// Check balance preservation
	leftVal := output[0][127+delay]
	rightVal := output[1][127+delay]
	
	if math.Abs(float64(leftVal*2-rightVal)) > 1e-9 {
		t.Errorf("Balance not preserved: left*2=%f, right=%f", leftVal*2, rightVal)
	}
	
	// Check limiting
	measured := peak(output[1])
	ceiling := float32(math.Pow(10, -30/20))
	
	if measured > ceiling+1e-7 {
		t.Errorf("Limiting failed: measured=%f, ceiling=%f", measured, ceiling)
	}
}

func TestGainRecoversAfterTransient(t *testing.T) {
	signal := make([]float32, 48000)
	signal[10] = 1
	signal[100] = float32(math.NaN())
	signal[200] = float32(math.Inf(1))
	
	for i := 24000; i < len(signal); i++ {
		signal[i] = 0.01
	}
	
	output, _ := render([][]float32{signal}, 100, 48000, true)
	
	// Check all values are finite
	for _, val := range output[0] {
		if !math.IsFinite(float64(val)) {
			t.Error("Non-finite value found")
			break
		}
	}
	
	// Check recovery
	if output[0][40000] <= 0.00999 {
		t.Error("Gain did not recover properly")
	}
}

func TestEmptyInputDrainsDelayedAudio(t *testing.T) {
	kernel := createPeakLimiter(48000)
	block := make([]float32, 128)
	for i := range block {
		block[i] = 0.01
	}
	
	out := make([]float32, 128)
	kernel.process([][]float32{block}, [][]float32{out}, true, 100)
	
	// Process empty inputs
	for n := 0; n < 4; n++ {
		kernel.process([][]float32{}, [][]float32{out}, true, 100)
	}
	
	if peak(out) != 0 {
		t.Error("Output should be silent after draining")
	}
}

func main() {
	testing.Main(
		func() {},                          // setup
		[]testing.InternalTest{             // tests
			{"TestIsolatedAndHighFrequencyPeaks", TestIsolatedAndHighFrequencyPeaks},
			{"TestBypassPreservesEverySample", TestBypassPreservesEverySample},
			{"TestQuietSpeechBandSignalNotPermanentlyAttenuated", TestQuietSpeechBandSignalNotPermanentlyAttenuated},
			{"TestLinkedStereoGain", TestLinkedStereoGain},
			{"TestGainRecoversAfterTransient", TestGainRecoversAfterTransient},
			{"TestEmptyInputDrainsDelayedAudio", TestEmptyInputDrainsDelayedAudio},
		},
		nil,                                // benchmarks
		nil,                                // examples
	)
}
