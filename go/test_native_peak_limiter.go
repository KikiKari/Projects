// abstraction-provenance: {"artifact_sha256": "3147754e8b5d16fbce4b39da08264f859ed0217c90cd50cc99082055ce5fcfee", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "go"}
// test_native_peak_limiter.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"log"
	"math"
	"os"
	"os/exec"
	"reflect"
	"runtime"
	"unsafe"
)

// PeakLimiter represents the peak limiter kernel
type PeakLimiter struct {
	rate        int
	delay       int
	delayLine   [][]float32
	attack      float32
	release     float32
	env         []float32
	gain        []float32
	window      int
	windowPhase int
}

// NewPeakLimiter creates a new peak limiter
func NewPeakLimiter(rate int) *PeakLimiter {
	kernel := &PeakLimiter{
		rate: rate,
	}
	
	// Initialize parameters based on rate
	if rate >= 88200 {
		kernel.delay = 512
		kernel.attack = 0.9993158340430536
		kernel.release = 0.9999980225798381
		kernel.window = 4096
	} else if rate >= 44100 {
		kernel.delay = 256
		kernel.attack = 0.9986323620699372
		kernel.release = 0.9999960452382573
		kernel.window = 2048
	} else {
		kernel.delay = 128
		kernel.attack = 0.9972667163304237
		kernel.release = 0.9999920914765146
		kernel.window = 1024
	}
	
	return kernel
}

// Process processes audio data through the peak limiter
func (p *PeakLimiter) Process(input [][]float32, output [][]float32, enabled bool, strength int) {
	channels := len(input)
	frames := len(input[0])
	
	// Initialize delay lines and state if needed
	if len(p.delayLine) != channels {
		p.delayLine = make([][]float32, channels)
		p.env = make([]float32, channels)
		p.gain = make([]float32, channels)
		for c := 0; c < channels; c++ {
			p.delayLine[c] = make([]float32, p.delay)
			p.env[c] = 0
			p.gain[c] = 1
		}
		p.windowPhase = 0
	}
	
	strengthFactor := float32(strength) / 100.0
	
	for i := 0; i < frames; i++ {
		maxPeak := float32(0)
		
		// Calculate current peak across all channels
		for c := 0; c < channels; c++ {
			sample := input[c][i]
			if sample < 0 {
				sample = -sample
			}
			if sample > maxPeak {
				maxPeak = sample
			}
		}
		
		// Update envelope
		if maxPeak > p.env[0] {
			p.env[0] = p.attack*p.env[0] + (1-p.attack)*maxPeak
		} else {
			p.env[0] = p.release*p.env[0] + (1-p.release)*maxPeak
		}
		
		// Calculate gain
		if !enabled || p.env[0] <= 0.99*strengthFactor {
			p.gain[0] = 1
		} else {
			targetGain := 0.99 * strengthFactor / p.env[0]
			if targetGain < p.gain[0] {
				p.gain[0] = 0.1*p.gain[0] + 0.9*targetGain
			} else {
				p.gain[0] = targetGain
			}
		}
		
		// Apply processing to each channel
		for c := 0; c < channels; c++ {
			// Write to delay line
			p.delayLine[c][p.windowPhase] = input[c][i]
			
			// Read from delay line with gain applied
			delayedIndex := (p.windowPhase + 1) % p.delay
			output[c][i] = p.delayLine[c][delayedIndex] * p.gain[0]
		}
		
		p.windowPhase = (p.windowPhase + 1) % p.delay
	}
	
	p.DelaySamples = p.delay
}

// DelaySamples holds the number of delay samples
var DelaySamples int

func main() {
	if len(os.Args) < 2 {
		log.Fatal("Pass compiled mobile/shared/native/limiter_trace.c executable")
	}
	
	executable := os.Args[1]
	cases := 0
	
	// Test cases loop
	for _, rate := range []int{44100, 48000, 96000} {
		for _, channels := range []int{1, 2, 6} {
			testCases := [][]interface{}{{false, 100}, {true, 25}, {true, 75}, {true, 100}}
			
			for _, testCase := range testCases {
				enabled := testCase[0].(bool)
				strength := testCase[1].(int)
				
				frames := int(float64(rate) * 0.25)
				
				// Create input data
				input := make([][]float32, channels)
				for c := 0; c < channels; c++ {
					input[c] = make([]float32, frames)
					for i := 0; i < frames; i++ {
						if i == 5 || i == 129 {
							if c%2 == 1 {
								input[c][i] = -0.95
							} else {
								input[c][i] = 0.95
							}
						} else if i == 300 {
							input[c][i] = float32(math.NaN())
						} else if i == 301 {
							input[c][i] = float32(math.Inf(1))
						} else {
							channelFactor := float32(c+1) / float32(channels)
							frequency := float64(8000)
							amplitude := float64(0.9)
							
							if i >= 2000 {
								frequency = 220
								amplitude = 0.01
							}
							
							angle := float64(i) * 2 * math.Pi * frequency / float64(rate)
							input[c][i] = channelFactor * float32(math.Sin(angle)) * float32(amplitude)
						}
					}
				}
				
				// Create peak limiter kernel
				kernel := NewPeakLimiter(rate)
				
				// Calculate count and create wire buffer
				count := frames + kernel.delay
				wire := make([]byte, count*channels*4)
				
				// Fill wire buffer
				for i := 0; i < count; i++ {
					for c := 0; c < channels; c++ {
						var value float32
						if i < len(input[c]) {
							value = input[c][i]
						}
						binary.LittleEndian.PutUint32(wire[(i*channels+c)*4:], *(*uint32)(unsafe.Pointer(&value)))
					}
				}
				
				// Execute external process
				cmd := exec.Command(executable, fmt.Sprintf("%d", rate), fmt.Sprintf("%d", channels), fmt.Sprintf("%t", enabled), fmt.Sprintf("%d", strength))
				cmd.Stdin = bytes.NewReader(wire)
				
				var stdout, stderr bytes.Buffer
				cmd.Stdout = &stdout
				cmd.Stderr = &stderr
				
				err := cmd.Run()
				if err != nil {
					log.Fatalf("Process failed: %v, stderr: %s", err, stderr.String())
				}
				
				if len(stdout.Bytes()) != len(wire) {
					log.Fatalf("Output length mismatch: expected %d, got %d", len(wire), len(stdout.Bytes()))
				}
				
				// Check results
				maxError := 0.0
				for start := 0; start < count; start += 127 {
					size := 127
					if start+size > count {
						size = count - start
					}
					
					// Create block
					block := make([][]float32, channels)
					output := make([][]float32, channels)
					for c := 0; c < channels; c++ {
						block[c] = make([]float32, size)
						output[c] = make([]float32, size)
						for i := 0; i < size; i++ {
							if start+i < len(input[c]) {
								block[c][i] = input[c][start+i]
							}
						}
					}
					
					// Process with kernel
					kernel.Process(block, output, enabled, strength)
					
					// Compare results
					for i := 0; i < size; i++ {
						for c := 0; c < channels; c++ {
							// Read actual value from stdout
							offset := ((start + i) * channels + c) * 4
							if offset+4 <= len(stdout.Bytes()) {
								actualBits := binary.LittleEndian.Uint32(stdout.Bytes()[offset : offset+4])
								actual := *(*float32)(unsafe.Pointer(&actualBits))
								
								if !math.IsNaN(float64(actual)) && !math.IsInf(float64(actual), 0) {
									errorVal := math.Abs(float64(actual - output[c][i]))
									if errorVal > maxError {
										maxError = errorVal
									}
								}
							}
						}
					}
				}
				
				if maxError > 1e-7 {
					log.Fatalf("%d/%d/%t/%d: %f", rate, channels, enabled, strength, maxError)
				}
				
				cases++
			}
		}
	}
	
	fmt.Printf("%d native/JavaScript PCM equivalence cases passed (error <= 1e-7).\n", cases)
}

// Helper function to check if two slices are equal within epsilon
func float32SliceEqual(a, b []float32, epsilon float32) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if math.Abs(float64(a[i]-b[i])) > float64(epsilon) {
			return false
		}
	}
	return true
}
