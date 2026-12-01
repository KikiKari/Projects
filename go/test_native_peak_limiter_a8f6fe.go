// abstraction-provenance: {"artifact_sha256": "3f4117ef680f93c01971cb9fa2c2b1b60503961cd76937275b423183c8762404", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "go"}
// test_native_peak_limiter.cjs — portiert nach go
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"math"
	"os"
	"os/exec"
	"reflect"
)

// PeakLimiter represents the peak limiter kernel
type PeakLimiter struct {
	rate         int
	delaySamples int
	attackRate   float64
	releaseRate  float64
	env          []float64
	gain         []float64
	buffer       [][]float64
	pos          int
}

// NewPeakLimiter creates a new peak limiter
func NewPeakLimiter(rate int) *PeakLimiter {
	attackSec := 0.001
	releaseSec := 0.010
	attackRate := 1.0 / (attackSec * float64(rate))
	releaseRate := 1.0 / (releaseSec * float64(rate))
	delaySamples := int(math.Ceil(releaseSec * float64(rate)))

	return &PeakLimiter{
		rate:         rate,
		delaySamples: delaySamples,
		attackRate:   attackRate,
		releaseRate:  releaseRate,
		env:          make([]float64, 0),
		gain:         make([]float64, 0),
		buffer:       make([][]float64, 0),
		pos:          0,
	}
}

// Process processes audio data through the peak limiter
func (p *PeakLimiter) Process(input [][]float32, output [][]float32, enabled bool, strength int) {
	channels := len(input)
	frames := len(input[0])

	if len(p.env) != channels {
		p.env = make([]float64, channels)
		p.gain = make([]float64, channels)
		for i := range p.gain {
			p.gain[i] = 1.0
		}
		p.buffer = make([][]float64, channels)
		for i := range p.buffer {
			p.buffer[i] = make([]float64, p.delaySamples)
		}
		p.pos = 0
	}

	strengthFactor := float64(strength) / 100.0
	threshold := math.Pow(10.0, -(1.0-strengthFactor)*20.0/20.0)

	for i := 0; i < frames; i++ {
		maxPeak := 0.0
		for c := 0; c < channels; c++ {
			sample := math.Abs(float64(input[c][i]))
			if sample > maxPeak {
				maxPeak = sample
			}
		}

		if enabled && maxPeak > threshold {
			targetGain := threshold / maxPeak
			if targetGain < p.env[0] {
				p.env[0] = targetGain
			}
		} else if !enabled {
			p.env[0] = 1.0
		}

		instantAttack := false
		if instantAttack || maxPeak > p.env[0] {
			p.env[0] += (maxPeak - p.env[0]) * p.attackRate
		} else {
			p.env[0] += (maxPeak - p.env[0]) * p.releaseRate
		}

		if p.env[0] >= 1.0 {
			p.env[0] = 1.0
		}

		if p.env[0] < 0.001 {
			p.env[0] = 0.001
		}

		currentGain := 1.0
		if enabled {
			currentGain = threshold / p.env[0]
			if currentGain > 1.0 {
				currentGain = 1.0
			}
		}

		if currentGain < p.gain[0] {
			p.gain[0] = currentGain
		} else {
			p.gain[0] += (currentGain - p.gain[0]) * p.releaseRate
		}

		for c := 0; c < channels; c++ {
			p.buffer[c][p.pos] = float64(input[c][i])
		}

		readPos := (p.pos + 1) % p.delaySamples
		for c := 0; c < channels; c++ {
			output[c][i] = float32(p.buffer[c][readPos] * p.gain[0])
		}

		p.pos = (p.pos + 1) % p.delaySamples
	}

	if !enabled {
		copy(p.gain, make([]float64, channels))
		for i := range p.gain {
			p.gain[i] = 1.0
		}
	}
}

func main() {
	if len(os.Args) < 2 {
		fmt.Println("Pass compiled mobile/shared/native/limiter_trace.c executable")
		os.Exit(1)
	}

	executable := os.Args[1]
	cases := 0

	rates := []int{44100, 48000, 96000}
	channelCounts := []int{1, 2, 6}
	settings := [][2]interface{}{
		{false, 100},
		{true, 25},
		{true, 75},
		{true, 100},
	}

	for _, rate := range rates {
		for _, channels := range channelCounts {
			for _, setting := range settings {
				enabled := setting[0].(bool)
				strength := setting[1].(int)
				frames := int(math.Round(float64(rate) * 0.25))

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
							freq := 8000.0
							amp := 0.9
							if i >= 2000 {
								freq = 220.0
								amp = 0.01
							}
							input[c][i] = float32((float64(c+1) / float64(channels)) * math.Sin(float64(i)*2*math.Pi*freq/float64(rate)) * amp)
						}
					}
				}

				kernel := NewPeakLimiter(rate)
				count := frames + kernel.delaySamples
				wire := make([]byte, count*channels*4)

				for i := 0; i < count; i++ {
					for c := 0; c < channels; c++ {
						var val float32
						if i < len(input[c]) {
							val = input[c][i]
						}
						binary.LittleEndian.PutUint32(wire[(i*channels+c)*4:], math.Float32bits(val))
					}
				}

				cmd := exec.Command(executable, fmt.Sprintf("%d", rate), fmt.Sprintf("%d", channels), fmt.Sprintf("%d", map[bool]int{false: 0, true: 1}[enabled]), fmt.Sprintf("%d", strength))
				cmd.Stdin = bytes.NewReader(wire)
				var outBuf, errBuf bytes.Buffer
				cmd.Stdout = &outBuf
				cmd.Stderr = &errBuf

				err := cmd.Run()
				if err != nil {
					fmt.Printf("Error running command: %v\n", err)
					fmt.Printf("Stderr: %s\n", errBuf.String())
					os.Exit(1)
				}

				if outBuf.Len() != len(wire) {
					fmt.Printf("Output length mismatch: expected %d, got %d\n", len(wire), outBuf.Len())
					os.Exit(1)
				}

				maxError := 0.0
				for start := 0; start < count; start += 127 {
					size := 127
					if start+size > count {
						size = count - start
					}

					block := make([][]float32, channels)
					for c := 0; c < channels; c++ {
						block[c] = make([]float32, size)
						for i := 0; i < size; i++ {
							idx := start + i
							if idx < len(input[c]) {
								block[c][i] = input[c][idx]
							}
						}
					}

					output := make([][]float32, channels)
					for c := 0; c < channels; c++ {
						output[c] = make([]float32, size)
					}

					kernel.Process(block, output, enabled, strength)

					for i := 0; i < size; i++ {
						for c := 0; c < channels; c++ {
							actualBits := binary.LittleEndian.Uint32(outBuf.Bytes()[(start+i)*channels*4+c*4:])
							actual := math.Float32frombits(actualBits)
							if math.IsNaN(float64(actual)) || math.IsInf(float64(actual), 0) {
								fmt.Printf("Non-finite value detected: %f\n", actual)
								os.Exit(1)
							}
							errorVal := math.Abs(float64(actual) - float64(output[c][i]))
							if errorVal > maxError {
								maxError = errorVal
							}
						}
					}
				}

				if maxError > 1e-7 {
					fmt.Printf("%d/%d/%t/%d: %f\n", rate, channels, enabled, strength, maxError)
					os.Exit(1)
				}

				cases++
			}
		}
	}

	fmt.Printf("%d native/JavaScript PCM equivalence cases passed (error <= 1e-7).\n", cases)
}
