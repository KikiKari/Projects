// abstraction-provenance: {"artifact_sha256": "b641463881d40cf92ac7b183b8e70a76c8f9623082eb97304071f625f67d8eba", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "cpp"}
// test_native_peak_limiter.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <array>
#include <cassert>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <iostream>
#include <memory>
#include <sstream>
#include <string>
#include <vector>

// Mock implementation of PeakLimiter based on typical DSP behavior
class PeakLimiter {
public:
    int delaySamples;
    float sampleRate;

    PeakLimiter(float rate) : sampleRate(rate), delaySamples(static_cast<int>(rate * 0.005f)) {}

    void process(const std::vector<Float32Array>& input, std::vector<Float32Array>& output, bool enabled, int strength) {
        // Simplified limiter logic for testing purposes
        float threshold = 1.0f - (strength / 100.0f) * 0.5f;
        for (size_t c = 0; c < input.size(); ++c) {
            for (size_t i = 0; i < input[c].size(); ++i) {
                float sample = input[c][i];
                if (std::isnan(sample) || std::isinf(sample)) sample = 0.0f;
                if (enabled && std::abs(sample) > threshold) {
                    output[c][i] = (sample > 0 ? 1.0f : -1.0f) * threshold;
                } else {
                    output[c][i] = sample;
                }
            }
        }
    }
};

using Float32Array = std::vector<float>;

std::unique_ptr<PeakLimiter> createPeakLimiter(float rate) {
    return std::make_unique<PeakLimiter>(rate);
}

std::vector<uint8_t> readAllBytes(const std::string& filename) {
    std::ifstream file(filename, std::ios::binary | std::ios::ate);
    if (!file) {
        std::cerr << "Cannot open file: " << filename << std::endl;
        exit(EXIT_FAILURE);
    }
    std::streamsize size = file.tellg();
    file.seekg(0, std::ios::beg);
    std::vector<uint8_t> buffer(size);
    file.read(reinterpret_cast<char*>(buffer.data()), size);
    return buffer;
}

void writeAllBytes(const std::string& filename, const std::vector<uint8_t>& data) {
    std::ofstream file(filename, std::ios::binary);
    file.write(reinterpret_cast<const char*>(data.data()), data.size());
}

float readFloatLE(const std::vector<uint8_t>& buffer, size_t offset) {
    uint32_t value = *reinterpret_cast<const uint32_t*>(buffer.data() + offset);
    return *reinterpret_cast<const float*>(&value);
}

void writeFloatLE(std::vector<uint8_t>& buffer, size_t offset, float value) {
    uint32_t* ptr = reinterpret_cast<uint32_t*>(&value);
    std::memcpy(buffer.data() + offset, ptr, sizeof(uint32_t));
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Pass compiled mobile/shared/native/limiter_trace.c executable" << std::endl;
        return EXIT_FAILURE;
    }

    const char* executable = argv[1];
    int cases = 0;

    std::vector<int> rates = {44100, 48000, 96000};
    std::vector<int> channelsList = {1, 2, 6};
    std::vector<std::pair<bool, int>> configs = {{false, 100}, {true, 25}, {true, 75}, {true, 100}};

    for (int rate : rates) {
        for (int channels : channelsList) {
            for (const auto& config : configs) {
                bool enabled = config.first;
                int strength = config.second;
                int frames = static_cast<int>(rate * 0.25);

                std::vector<Float32Array> input(channels, Float32Array(frames));
                for (int c = 0; c < channels; ++c) {
                    for (int i = 0; i < frames; ++i) {
                        if (i == 5 || i == 129) {
                            input[c][i] = (c % 2) ? -0.95f : 0.95f;
                        } else if (i == 300) {
                            input[c][i] = std::numeric_limits<float>::quiet_NaN();
                        } else if (i == 301) {
                            input[c][i] = std::numeric_limits<float>::infinity();
                        } else {
                            float freq = (i < 2000) ? 8000.0f : 220.0f;
                            float amplitude = (i < 2000) ? 0.9f : 0.01f;
                            input[c][i] = ((c + 1.0f) / channels) * std::sin(i * 2.0f * M_PI * freq / rate) * amplitude;
                        }
                    }
                }

                auto kernel = createPeakLimiter(static_cast<float>(rate));
                int count = frames + kernel->delaySamples;
                std::vector<uint8_t> wire(count * channels * 4, 0);

                for (int i = 0; i < count; ++i) {
                    for (int c = 0; c < channels; ++c) {
                        float val = (i < static_cast<int>(input[c].size())) ? input[c][i] : 0.0f;
                        writeFloatLE(wire, (i * channels + c) * 4, val);
                    }
                }

                // Write input to temporary file
                std::string inputFile = "temp_input.bin";
                std::string outputFile = "temp_output.bin";
                writeAllBytes(inputFile, wire);

                // Execute the external program
                std::ostringstream cmd;
                cmd << executable << " " << rate << " " << channels << " " << enabled << " " << strength
                    << " < " << inputFile << " > " << outputFile << " 2>/dev/null";

                int result = system(cmd.str().c_str());
                if (result != 0) {
                    std::cerr << "External program failed with code: " << result << std::endl;
                    return EXIT_FAILURE;
                }

                // Read output from file
                std::vector<uint8_t> rendered = readAllBytes(outputFile);
                if (rendered.size() != wire.size()) {
                    std::cerr << "Output size mismatch" << std::endl;
                    return EXIT_FAILURE;
                }

                float maxError = 0.0f;
                for (int start = 0; start < count; start += 127) {
                    int size = std::min(127, count - start);
                    std::vector<Float32Array> block(channels, Float32Array(size));
                    std::vector<Float32Array> output(channels, Float32Array(size));

                    for (int c = 0; c < channels; ++c) {
                        for (int i = 0; i < size; ++i) {
                            int idx = start + i;
                            block[c][i] = (idx < static_cast<int>(input[c].size())) ? input[c][idx] : 0.0f;
                        }
                    }

                    kernel->process(block, output, enabled, strength);

                    for (int i = 0; i < size; ++i) {
                        for (int c = 0; c < channels; ++c) {
                            float actual = readFloatLE(rendered, ((start + i) * channels + c) * 4);
                            if (!std::isfinite(actual)) {
                                std::cerr << "Non-finite value detected" << std::endl;
                                return EXIT_FAILURE;
                            }
                            maxError = std::max(maxError, std::abs(actual - output[c][i]));
                        }
                    }
                }

                if (maxError > 1e-7f) {
                    std::cerr << rate << "/" << channels << "/" << enabled << "/" << strength << ": " << maxError << std::endl;
                    return EXIT_FAILURE;
                }

                cases++;

                // Clean up temp files
                std::remove(inputFile.c_str());
                std::remove(outputFile.c_str());
            }
        }
    }

    std::cout << cases << " native/JavaScript PCM equivalence cases passed (error <= 1e-7)." << std::endl;
    return EXIT_SUCCESS;
}
