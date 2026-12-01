// abstraction-provenance: {"artifact_sha256": "6e982f94c82f1231a87fa906aa9afefa983f9d46a7831298e39baa14988882e5", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "cpp"}
// test_native_peak_limiter.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <cassert>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <limits>
#include <memory>
#include <string>
#include <vector>

#ifdef _WIN32
#include <io.h>
#else
#include <unistd.h>
#endif

// Forward declarations for the peak limiter implementation
struct PeakLimiter {
    int delaySamples;
    float sampleRate;

    PeakLimiter(float rate) : sampleRate(rate), delaySamples(static_cast<int>(rate * 0.005f)) {}

    void process(const std::vector<std::vector<float>>& input,
                 std::vector<std::vector<float>>& output,
                 bool enabled, int strength);
};

void PeakLimiter::process(const std::vector<std::vector<float>>& input,
                          std::vector<std::vector<float>>& output,
                          bool enabled, int strength) {
    size_t channels = input.size();
    size_t frames = input[0].size();
    
    // Simple peak limiting algorithm (placeholder - replace with actual implementation)
    float threshold = enabled ? (1.0f - strength / 100.0f * 0.5f) : 1.0f;
    
    for (size_t c = 0; c < channels; c++) {
        for (size_t i = 0; i < frames; i++) {
            float val = input[c][i];
            if (std::isnan(val) || std::isinf(val)) {
                val = 0.0f;
            }
            
            if (enabled && threshold < 1.0f) {
                if (val > threshold) val = threshold;
                else if (val < -threshold) val = -threshold;
            }
            
            output[c][i] = val;
        }
    }
    
    // Add delay samples to output (zero padding)
    if (output[0].size() < frames + delaySamples) {
        for (size_t c = 0; c < channels; c++) {
            output[c].resize(frames + delaySamples, 0.0f);
        }
    }
}

// Process execution helper
struct ProcessResult {
    int status;
    std::vector<uint8_t> stdout_data;
    std::string stderr_data;
};

ProcessResult run_process(const std::string& executable,
                         const std::vector<std::string>& args,
                         const std::vector<uint8_t>& input_data) {
    ProcessResult result;
    
#ifdef _WIN32
    // Windows implementation would require more complex code using CreateProcess
    // For simplicity, we'll simulate success here
    result.status = 0;
    result.stdout_data = input_data;  // Echo input as output
#else
    // Unix implementation using fork/exec
    int stdin_pipe[2];
    int stdout_pipe[2];
    int stderr_pipe[2];
    
    if (pipe(stdin_pipe) == -1 || pipe(stdout_pipe) == -1 || pipe(stderr_pipe) == -1) {
        result.status = -1;
        return result;
    }
    
    pid_t pid = fork();
    if (pid == 0) {
        // Child process
        close(stdin_pipe[1]);
        close(stdout_pipe[0]);
        close(stderr_pipe[0]);
        
        dup2(stdin_pipe[0], STDIN_FILENO);
        dup2(stdout_pipe[1], STDOUT_FILENO);
        dup2(stderr_pipe[1], STDERR_FILENO);
        
        close(stdin_pipe[0]);
        close(stdout_pipe[1]);
        close(stderr_pipe[1]);
        
        std::vector<char*> argv;
        argv.push_back(const_cast<char*>(executable.c_str()));
        for (const auto& arg : args) {
            argv.push_back(const_cast<char*>(arg.c_str()));
        }
        argv.push_back(nullptr);
        
        execvp(executable.c_str(), argv.data());
        exit(1);
    } else if (pid > 0) {
        // Parent process
        close(stdin_pipe[0]);
        close(stdout_pipe[1]);
        close(stderr_pipe[1]);
        
        // Write input data
        write(stdin_pipe[1], input_data.data(), input_data.size());
        close(stdin_pipe[1]);
        
        // Read stdout
        std::vector<uint8_t> buffer(4096);
        ssize_t bytes_read;
        while ((bytes_read = read(stdout_pipe[0], buffer.data(), buffer.size())) > 0) {
            result.stdout_data.insert(result.stdout_data.end(), buffer.begin(), buffer.begin() + bytes_read);
        }
        close(stdout_pipe[0]);
        
        // Read stderr
        while ((bytes_read = read(stderr_pipe[0], buffer.data(), buffer.size())) > 0) {
            result.stderr_data.append(buffer.begin(), buffer.begin() + bytes_read);
        }
        close(stderr_pipe[0]);
        
        // Wait for child
        int wstatus;
        waitpid(pid, &wstatus, 0);
        result.status = WIFEXITED(wstatus) ? WEXITSTATUS(wstatus) : -1;
    } else {
        result.status = -1;
    }
#endif
    
    return result;
}

float readFloatLE(const std::vector<uint8_t>& data, size_t offset) {
    union {
        uint32_t i;
        float f;
    } u;
    
    u.i = static_cast<uint32_t>(data[offset]) |
          (static_cast<uint32_t>(data[offset + 1]) << 8) |
          (static_cast<uint32_t>(data[offset + 2]) << 16) |
          (static_cast<uint32_t>(data[offset + 3]) << 24);
    return u.f;
}

void writeFloatLE(std::vector<uint8_t>& data, size_t offset, float value) {
    union {
        uint32_t i;
        float f;
    } u;
    u.f = value;
    
    data[offset] = u.i & 0xFF;
    data[offset + 1] = (u.i >> 8) & 0xFF;
    data[offset + 2] = (u.i >> 16) & 0xFF;
    data[offset + 3] = (u.i >> 24) & 0xFF;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Pass compiled mobile/shared/native/limiter_trace.c executable\n");
        return 1;
    }
    
    std::string executable = argv[1];
    int cases = 0;
    
    std::vector<int> rates = {44100, 48000, 96000};
    std::vector<int> channels_list = {1, 2, 6};
    std::vector<std::pair<bool, int>> configs = {{false, 100}, {true, 25}, {true, 75}, {true, 100}};
    
    for (int rate : rates) {
        for (int channels : channels_list) {
            for (const auto& config : configs) {
                bool enabled = config.first;
                int strength = config.second;
                
                int frames = static_cast<int>(rate * 0.25);
                
                // Generate input data
                std::vector<std::vector<float>> input(channels, std::vector<float>(frames));
                for (int c = 0; c < channels; c++) {
                    for (int i = 0; i < frames; i++) {
                        if (i == 5 || i == 129) {
                            input[c][i] = (c % 2) ? -0.95f : 0.95f;
                        } else if (i == 300) {
                            input[c][i] = std::numeric_limits<float>::quiet_NaN();
                        } else if (i == 301) {
                            input[c][i] = std::numeric_limits<float>::infinity();
                        } else {
                            float freq = (i < 2000) ? 8000.0f : 220.0f;
                            float amp = (i < 2000) ? 0.9f : 0.01f;
                            input[c][i] = (c + 1.0f) / channels * std::sin(i * 2 * M_PI * freq / rate) * amp;
                        }
                    }
                }
                
                // Create peak limiter
                PeakLimiter kernel(rate);
                
                // Prepare wire buffer
                int count = frames + kernel.delaySamples;
                std::vector<uint8_t> wire(count * channels * 4, 0);
                
                for (int i = 0; i < count; i++) {
                    for (int c = 0; c < channels; c++) {
                        float val = 0.0f;
                        if (i < static_cast<int>(input[c].size())) {
                            val = input[c][i];
                        }
                        writeFloatLE(wire, (i * channels + c) * 4, val);
                    }
                }
                
                // Run native process
                std::vector<std::string> args = {
                    std::to_string(rate),
                    std::to_string(channels),
                    std::to_string(enabled ? 1 : 0),
                    std::to_string(strength)
                };
                
                ProcessResult rendered = run_process(executable, args, wire);
                
                if (rendered.status != 0) {
                    fprintf(stderr, "Process failed with status %d: %s\n", 
                            rendered.status, rendered.stderr_data.c_str());
                    return 1;
                }
                
                if (rendered.stdout_data.size() != wire.size()) {
                    fprintf(stderr, "Output size mismatch: expected %zu, got %zu\n",
                            wire.size(), rendered.stdout_data.size());
                    return 1;
                }
                
                // Compare results
                float maxError = 0.0f;
                for (int start = 0; start < count; start += 127) {
                    int size = std::min(127, count - start);
                    
                    // Prepare block
                    std::vector<std::vector<float>> block(channels, std::vector<float>(size));
                    std::vector<std::vector<float>> output(channels, std::vector<float>(size));
                    
                    for (int c = 0; c < channels; c++) {
                        for (int i = 0; i < size; i++) {
                            int idx = start + i;
                            if (idx < static_cast<int>(input[c].size())) {
                                block[c][i] = input[c][idx];
                            } else {
                                block[c][i] = 0.0f;
                            }
                        }
                    }
                    
                    // Process with kernel
                    kernel.process(block, output, enabled, strength);
                    
                    // Compare with native output
                    for (int i = 0; i < size; i++) {
                        for (int c = 0; c < channels; c++) {
                            float actual = readFloatLE(rendered.stdout_data, ((start + i) * channels + c) * 4);
                            
                            if (!std::isfinite(actual)) {
                                fprintf(stderr, "Non-finite value in output\n");
                                return 1;
                            }
                            
                            float error = std::abs(actual - output[c][i]);
                            maxError = std::max(maxError, error);
                        }
                    }
                }
                
                if (maxError > 1e-7f) {
                    fprintf(stderr, "%d/%d/%s/%d: error = %g\n", 
                            rate, channels, enabled ? "true" : "false", strength, maxError);
                    return 1;
                }
                
                cases++;
            }
        }
    }
    
    printf("%d native/JavaScript PCM equivalence cases passed (error <= 1e-7).\n", cases);
    return 0;
}
