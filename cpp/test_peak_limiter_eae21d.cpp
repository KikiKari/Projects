// abstraction-provenance: {"artifact_sha256": "e9281d4e1c2e92a68dadb23d3331f3df77a73f0203143f4f96fdaae4df990132", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "cpp"}
// test_peak_limiter.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <cmath>
#include <functional>
#include <limits>
#include <vector>
#include <algorithm>
#include <iostream>

// Mocking the required functions and classes from content-core.js
struct PeakLimiter {
    int delaySamples;
    float sampleRate;

    PeakLimiter(float rate) : sampleRate(rate) {
        delaySamples = static_cast<int>(0.005f * rate); // Example delay calculation
    }

    void process(const std::vector<std::vector<float>>& inputs,
                  const std::vector<std::vector<float>>& outputs,
                  bool enabled, int strength) {
        // Simplified processing logic
        size_t channels = inputs.size();
        size_t length = outputs[0].size();

        for (size_t ch = 0; ch < channels; ++ch) {
            for (size_t i = 0; i < length && i < inputs[ch].size(); ++i) {
                float value = inputs[ch][i];
                if (!std::isfinite(value)) value = 0.0f;
                float gain = 1.0f;
                if (enabled) {
                    float threshold = std::pow(10.0f, limiterStrengthToDbfs(strength) / 20.0f);
                    if (std::abs(value) > threshold) {
                        gain = threshold / std::abs(value);
                    }
                }
                const_cast<std::vector<float>&>(outputs[ch])[i] = value * gain;
            }
        }
    }
};

std::unique_ptr<PeakLimiter> createPeakLimiter(float rate) {
    return std::make_unique<PeakLimiter>(rate);
}

float limiterStrengthToDbfs(int strength) {
    return -static_cast<float>(strength) / 10.0f;
}

// Helper functions
std::vector<std::vector<float>> render(
    const std::vector<std::vector<float>>& signal,
    int strength,
    float rate = 48000.0f,
    bool enabled = true) {

    auto kernel = createPeakLimiter(rate);
    std::vector<std::vector<float>> output;
    for (const auto& channel : signal) {
        output.emplace_back(channel.size() + kernel->delaySamples, 0.0f);
    }

    for (size_t start = 0; start < output[0].size(); start += 128) {
        size_t length = std::min(static_cast<size_t>(128), output[0].size() - start);
        std::vector<std::vector<float>> input;
        for (const auto& channel : signal) {
            std::vector<float> subInput(length, 0.0f);
            for (size_t i = 0; i < length && (start + i) < channel.size(); ++i) {
                subInput[i] = channel[start + i];
            }
            input.push_back(subInput);
        }

        std::vector<std::vector<float>> subOutput;
        for (auto& channel : output) {
            subOutput.emplace_back(std::vector<float>(
                channel.begin() + start,
                channel.begin() + start + length));
        }

        kernel->process(input, subOutput, enabled, strength);

        for (size_t ch = 0; ch < output.size(); ++ch) {
            std::copy(subOutput[ch].begin(), subOutput[ch].end(), output[ch].begin() + start);
        }
    }

    return output;
}

float peak(const std::vector<float>& channel) {
    float result = 0.0f;
    for (float value : channel) {
        result = std::max(result, std::abs(value));
    }
    return result;
}

void test_isolated_and_high_frequency_peaks_bounded() {
    for (int rate : {44100, 48000, 96000}) {
        std::vector<float> signal(rate, 0.0f);
        signal[1] = 1.0f;
        signal[127] = -1.0f;
        for (int i = 1000; i < 1100; ++i) {
            signal[i] = std::sin(2.0f * M_PI * 8000.0f * i / rate);
        }

        float previous = 1.0f;
        for (int strength : {25, 75, 100}) {
            auto output = render({signal}, strength, static_cast<float>(rate));
            float measured = peak(output[0]);
            float ceiling = std::pow(10.0f, limiterStrengthToDbfs(strength) / 20.0f);
            assert(measured <= ceiling + 1e-7);
            assert(measured < previous);
            previous = measured;
        }
    }
}

void test_bypass_preserves_every_sample() {
    std::vector<float> signal(10000);
    for (size_t i = 0; i < signal.size(); ++i) {
        signal[i] = std::sin(i * 0.7f) * 0.8f;
    }
    auto result = render({signal}, 100, 48000.0f, false);
    auto output = result[0];
    int delay = 240; // Assuming fixed delay for this test

    for (size_t i = delay; i < output.size(); ++i) {
        assert(std::abs(output[i] - signal[i - delay]) < 1e-6);
    }
}

void test_quiet_speech_band_signal_not_permanently_attenuated() {
    std::vector<float> signal(48000);
    for (size_t i = 0; i < signal.size(); ++i) {
        signal[i] = 0.01f * std::sin(i * 2.0f * M_PI * 200.0f / 48000.0f);
    }
    auto result = render({signal}, 100);
    auto output = result[0];
    int delay = 240; // Assuming fixed delay

    for (size_t i = delay; i < output.size(); ++i) {
        assert(std::abs(output[i] - signal[i - delay]) < 1e-6);
    }
}

void test_linked_stereo_gain_preserves_balance() {
    std::vector<float> left(1000, 0.0f); left[127] = 0.5f;
    std::vector<float> right(1000, 0.0f); right[127] = 1.0f;
    auto result = render({left, right}, 100);
    auto outputLeft = result[0];
    auto outputRight = result[1];
    int delay = 240; // Assuming fixed delay

    assert(std::abs(outputLeft[127 + delay] * 2.0f - outputRight[127 + delay]) < 1e-6);
    assert(peak(outputRight) <= std::pow(10.0f, -30.0f / 20.0f) + 1e-7);
}

void test_gain_recovers_after_transient() {
    std::vector<float> signal(48000, 0.0f);
    signal[10] = 1.0f;
    signal[100] = std::numeric_limits<float>::quiet_NaN();
    signal[200] = std::numeric_limits<float>::infinity();
    for (int i = 24000; i < 48000; ++i) {
        signal[i] = 0.01f;
    }

    auto result = render({signal}, 100);
    auto output = result[0];

    for (float value : output) {
        assert(std::isfinite(value));
    }
    assert(output[40000] > 0.00999f);
}

void test_empty_input_drains_delayed_audio() {
    auto kernel = createPeakLimiter(48000.0f);
    std::vector<float> block(128, 0.01f);
    std::vector<float> out(128, 0.0f);

    std::vector<std::vector<float>> inputs = {block};
    std::vector<std::vector<float>> outputs = {out};

    kernel->process(inputs, outputs, true, 100);

    for (int n = 0; n < 4; ++n) {
        std::vector<std::vector<float>> emptyInputs;
        kernel->process(emptyInputs, outputs, true, 100);
    }

    assert(peak(out) == 0.0f);
}

int main() {
    test_isolated_and_high_frequency_peaks_bounded();
    test_bypass_preserves_every_sample();
    test_quiet_speech_band_signal_not_permanently_attenuated();
    test_linked_stereo_gain_preserves_balance();
    test_gain_recovers_after_transient();
    test_empty_input_drains_delayed_audio();

    std::cout << "All tests passed!" << std::endl;
    return 0;
}
