// abstraction-provenance: {"artifact_sha256": "9e418b617fb688991642645be02855478eb916456baf4f4bd1995e67b5760b69", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "cpp"}
// test_peak_limiter.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <cmath>
#include <functional>
#include <limits>
#include <vector>
#include <algorithm>
#include <iostream>

// Mocking the required functions and classes from content-core.js
// These would need to be properly implemented based on the actual PeakLimiter logic

struct PeakLimiter {
    int delaySamples;
    int rate;

    PeakLimiter(int sampleRate) : rate(sampleRate) {
        // Assuming delay is calculated based on sample rate, e.g., 10ms buffer
        delaySamples = static_cast<int>(sampleRate * 0.01);
    }

    void process(const std::vector<std::vector<float>>& input,
                 std::vector<std::vector<float>>& output,
                 bool enabled, int strength) {
        // Simplified processing logic placeholder
        // Actual implementation would mirror the JS behavior
        size_t channels = input.size();
        size_t length = input[0].size();

        for (size_t ch = 0; ch < channels; ++ch) {
            for (size_t i = 0; i < length; ++i) {
                if (enabled) {
                    float gain = 1.0f;
                    if (strength > 0) {
                        gain = std::pow(10.0f, -(strength / 100.0f) * 30.0f / 20.0f);
                    }
                    output[ch][i] = input[ch][i] * gain;
                } else {
                    output[ch][i] = input[ch][i];
                }
            }
        }
    }
};

PeakLimiter createPeakLimiter(int rate) {
    return PeakLimiter(rate);
}

float limiterStrengthToDbfs(int strength) {
    return -(strength / 100.0f) * 30.0f;
}

struct RenderResult {
    std::vector<std::vector<float>> output;
    int delay;
};

RenderResult render(const std::vector<std::vector<float>>& signal, int strength, int rate = 48000, bool enabled = true) {
    auto kernel = createPeakLimiter(rate);
    std::vector<std::vector<float>> output;
    
    for (const auto& channel : signal) {
        output.emplace_back(channel.size() + kernel.delaySamples, 0.0f);
    }

    for (int start = 0; start < static_cast<int>(output[0].size()); start += 128) {
        int length = std::min(128, static_cast<int>(output[0].size()) - start);
        std::vector<std::vector<float>> inputBlock;
        std::vector<std::vector<float>> outputBlock;

        for (const auto& channel : signal) {
            std::vector<float> block(length, 0.0f);
            for (int i = 0; i < length; ++i) {
                if (start + i < static_cast<int>(channel.size())) {
                    block[i] = channel[start + i];
                }
            }
            inputBlock.push_back(block);
        }

        for (auto& channel : output) {
            outputBlock.push_back(std::vector<float>(
                channel.begin() + start, channel.begin() + start + length));
        }

        kernel.process(inputBlock, outputBlock, enabled, strength);

        // Copy back processed data
        for (size_t ch = 0; ch < output.size(); ++ch) {
            std::copy(outputBlock[ch].begin(), outputBlock[ch].end(), output[ch].begin() + start);
        }
    }

    return {output, kernel.delaySamples};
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
            auto result = render({signal}, strength, rate);
            float measured = peak(result.output[0]);
            float ceiling = std::pow(10.0f, limiterStrengthToDbfs(strength) / 20.0f);
            assert(measured <= ceiling + 1e-7);
            assert(measured < previous);
            assert(static_cast<float>(result.delay) / rate <= 0.01f);
            previous = measured;
        }
    }
}

void test_bypass_preserves_every_sample() {
    std::vector<float> signal(10000);
    for (size_t i = 0; i < signal.size(); ++i) {
        signal[i] = std::sin(i * 0.7f) * 0.8f;
    }
    auto result = render({signal}, 100, 48000, false);
    bool match = true;
    for (size_t i = result.delay; i < signal.size(); ++i) {
        if (result.output[0][i] != signal[i - result.delay]) {
            match = false;
            break;
        }
    }
    assert(match);
}

void test_quiet_speech_band_signal_not_attenuated() {
    std::vector<float> signal(48000);
    for (size_t i = 0; i < signal.size(); ++i) {
        signal[i] = 0.01f * std::sin(i * 2.0f * M_PI * 200.0f / 48000.0f);
    }
    auto result = render({signal}, 100);
    bool match = true;
    for (size_t i = result.delay; i < signal.size(); ++i) {
        if (result.output[0][i] != signal[i - result.delay]) {
            match = false;
            break;
        }
    }
    assert(match);
}

void test_linked_stereo_gain_preserves_balance() {
    std::vector<float> left(1000, 0.0f); left[127] = 0.5f;
    std::vector<float> right(1000, 0.0f); right[127] = 1.0f;
    auto result = render({left, right}, 100);
    assert(std::abs(result.output[0][127 + result.delay] * 2 - result.output[1][127 + result.delay]) < 1e-6);
    assert(peak(result.output[1]) <= std::pow(10.0f, -30.0f / 20.0f) + 1e-7);
}

void test_gain_recovers_after_transient() {
    std::vector<float> signal(48000, 0.0f);
    signal[10] = 1.0f;
    signal[100] = std::numeric_limits<float>::quiet_NaN();
    signal[200] = std::numeric_limits<float>::infinity();
    for (int i = 24000; i < 48000; ++i) signal[i] = 0.01f;
    auto result = render({signal}, 100);
    for (float val : result.output[0]) {
        assert(std::isfinite(val));
    }
    assert(result.output[0][40000] > 0.00999f);
}

void test_empty_input_drains_delayed_audio() {
    auto kernel = createPeakLimiter(48000);
    std::vector<float> block(128, 0.01f);
    std::vector<float> out(128, 0.0f);
    std::vector<std::vector<float>> inputBlock = {block};
    std::vector<std::vector<float>> outputBlock = {out};

    kernel.process(inputBlock, outputBlock, true, 100);

    for (int n = 0; n < 4; ++n) {
        std::vector<std::vector<float>> emptyInput;
        kernel.process(emptyInput, outputBlock, true, 100);
    }

    assert(peak(out) == 0.0f);
}

int main() {
    test_isolated_and_high_frequency_peaks_bounded();
    test_bypass_preserves_every_sample();
    test_quiet_speech_band_signal_not_attenuated();
    test_linked_stereo_gain_preserves_balance();
    test_gain_recovers_after_transient();
    test_empty_input_drains_delayed_audio();
    std::cout << "All tests passed!" << std::endl;
    return 0;
}
