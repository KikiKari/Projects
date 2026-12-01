// abstraction-provenance: {"artifact_sha256": "35b2f8da1315717ef4a4813f6787f8bb52cf2c4a07d45debbf173ff449cf51f5", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "go"}
// test_peak_limiter.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"math"
	"testing"
)

// Assuming these functions are available from content-core.go
// func createPeakLimiter(rate int) *PeakLimiter
// func limiterStrengthToDbfs(strength int) float64

func render(signal [][]float32, strength int, rate int, enabled bool) ([][]float32, int) {
	kernel := createPeakLimiter(rate)
	
	// Create output arrays with extra space for delay
	output := make([][]float32, len(signal))
	for i, channel := range signal {
		output[i] = make([]float32, len(channel)+kernel.delaySamples)
	}
	
	// Process in blocks of 128 samples
	for start := 0; start < len(output[0]); start += 128 {
		length := int(math.Min(128, float64(len(output[0])-start)))
		
		// Prepare input block
		input := make([][]float32, len(signal))
		for chIdx, channel := range signal {
			input[chIdx] = make([]float32, length)
			for i := 0; i < length; i++ {
				if start+i < len(channel) {
					input[chIdx][i] = channel[start+i]
				} else {
					input[chIdx][i] = 0
				}
			}
		}
		
		// Prepare output subarrays
		outSub := make([][]float32, len(output))
		for i, channel := range output {
			outSub[i] = channel[start : start+length]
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
				
				if float64(delay)/float64(rate) > 0.01 {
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
	
	// Compare output[delay:] with signal
	outputSlice := output[0][delay:]
	if len(outputSlice) != len(signal) {
		t.Error("Length mismatch")
	}
	
	for i := range signal {
		if outputSlice[i] != signal[i] {
			t.Errorf("Mismatch at index %d: got %f, want %f", i, outputSlice[i], signal[i])
		}
	}
}

func TestQuietSpeechBandSignal(t *testing.T) {
	signal := make([]float32, 48000)
	for i := range signal {
		signal[i] = 0.01 * float32(math.Sin(float64(i)*2*math.Pi*200/48000))
	}
	
	output, delay := render([][]float32{signal}, 100, 48000, true)
	
	// Compare output[delay:] with signal
	outputSlice := output[0][delay:]
	if len(outputSlice) != len(signal) {
		t.Error("Length mismatch")
	}
	
	for i := range signal {
		if outputSlice[i] != signal[i] {
			t.Errorf("Mismatch at index %d: got %f, want %f", i, outputSlice[i], signal[i])
		}
	}
}

func TestLinkedStereoGain(t *testing.T) {
	left := make([]float32, 1000)
	left[127] = 0.5
	
	right := make([]float32, 1000)
	right[127] = 1
	
	output, delay := render([][]float32{left, right}, 100, 48000, true)
	
	leftVal := output[0][127+delay]
	rightVal := output[1][127+delay]
	
	if leftVal*2 != rightVal {
		t.Errorf("Stereo balance not preserved: left*2=%f, right=%f", leftVal*2, rightVal)
	}
	
	measured := peak(output[1])
	ceiling := float32(math.Pow(10, -30.0/20))
	
	if measured > ceiling+1e-7 {
		t.Errorf("Right channel peak %f exceeds ceiling %f", measured, ceiling)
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
		if !math.IsInf(float64(val), 0) && !math.IsNaN(float64(val)) {
			continue
		} else {
			t.Error("Found non-finite value in output")
		}
	}
	
	// Check recovery at position 40000
	if output[0][40000] <= 0.00999 {
		t.Errorf("Not recovering properly: got %f", output[0][40000])
	}
}

func TestEmptyInputDrainsDelayedAudio(t *testing.T) {
	kernel := createPeakLimiter(48000)
	block := make([]float32, 128)
	for i := range block {
		block[i] = 0.01
	}
	out := make([]float32, 128)
	
	// Process initial block
	kernel.process([][]float32{block}, [][]float32{out}, true, 100)
	
	// Process empty inputs
	for n := 0; n < 4; n++ {
		kernel.process([][]float32{}, [][]float32{out}, true, 100)
	}
	
	if peak(out) != 0 {
		t.Errorf("Expected silence after draining, got peak=%f", peak(out))
	}
}

func main() {
	testing.Main(func(pat, str string) (bool, error) { return true, nil },
		[]testing.InternalTest{
			{"TestIsolatedAndHighFrequencyPeaks", TestIsolatedAndHighFrequencyPeaks},
			{"TestBypassPreservesEverySample", TestBypassPreservesEverySample},
			{"TestQuietSpeechBandSignal", TestQuietSpeechBandSignal},
			{"TestLinkedStereoGain", TestLinkedStereoGain},
			{"TestGainRecoversAfterTransient", TestGainRecoversAfterTransient},
			{"TestEmptyInputDrainsDelayedAudio", TestEmptyInputDrainsDelayedAudio},
		},
		nil,
		nil)
}
