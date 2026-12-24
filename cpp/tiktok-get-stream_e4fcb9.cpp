// abstraction-provenance: {"artifact_sha256": "42542ec8291cd4e399e477af4a9547f9a8bd0222fd077222df2611b60995870a", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "cpp"}
// tiktok-get-stream.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <nlohmann/json.hpp>

#include <algorithm>
#include <array>
#include <chrono>
#include <csignal>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <iostream>
#include <optional>
#include <poll.h>
#include <regex>
#include <string>
#include <string_view>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>
#include <fcntl.h>
#include <ctime>
#include <iomanip>
#include <sstream>
#include <thread>
#include <vector>

using json = nlohmann::json;
namespace fs = std::filesystem;

static constexpr int FALLBACK_TIMEOUT_MS = 45000;
static constexpr std::size_t FALLBACK_MAX_OUTPUT = 1024 * 1024;

struct Execution {
    int code = 2;
    std::string stdoutText;
    std::string stderrText;
    bool overflow = false;
    bool timedOut = false;
};

static std::string trim(std::string value) {
    const auto first = value.find_first_not_of(" \t\n\r");
    if (first == std::string::npos) return {};
    const auto last = value.find_last_not_of(" \t\n\r");
    return value.substr(first, last - first + 1);
}

static std::string timestampNow() {
    const auto now = std::chrono::system_clock::now();
    const std::time_t time = std::chrono::system_clock::to_time_t(now);
    std::tm tm{};
    gmtime_r(&time, &tm);
    std::ostringstream out;
    out << std::put_time(&tm, "%Y-%m-%dT%H:%M:%S") << ".";
    const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
        now.time_since_epoch()).count() % 1000;
    out << std::setw(3) << std::setfill('0') << ms << "Z";
    return out.str();
}

static void logMessage(const std::string& message) {
    std::cerr << message << '\n';
}

static std::optional<std::string> normalizeUsername(const std::string& input) {
    std::string name = trim(input);
    if (!name.empty() && name.front() == '@') name.erase(name.begin());
    if (name.empty() || name.size() > 50 ||
        !std::regex_match(name, std::regex("[A-Za-z0-9._]+"))) {
        return std::nullopt;
    }
    return name;
}

static bool validTikTokFlvUrl(const std::string& url) {
    static const std::regex urlPattern(R"(^https://([^/:?#]+)(?::[0-9]+)?/[^?#]*\.flv(?:\?[^#]*)?$)",
                                       std::regex::icase);
    std::smatch match;
    if (!std::regex_match(url, match, urlPattern)) return false;

    std::string host = match[1].str();
    std::transform(host.begin(), host.end(), host.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    const auto allowedSuffix = [&](const std::string& suffix) {
        return host == suffix ||
               (host.size() > suffix.size() &&
                host.compare(host.size() - suffix.size(), suffix.size(), suffix) == 0 &&
                host[host.size() - suffix.size() - 1] == '.');
    };
    return allowedSuffix("tiktokcdn.com") ||
           allowedSuffix("tiktokv.com") ||
           allowedSuffix("tiktokcdn-us.com");
}

static std::string qualityKeyFromUrl(const std::string& url) {
    const std::array<std::pair<std::string_view, std::string_view>, 6> qualities{{
        {"_origin.flv", "original"}, {"_uhd_60.flv", "1080p60"},
        {"_hd_60.flv", "720p60"}, {"_hd.flv", "720p"},
        {"_sd.flv", "540p"}, {"_ld.flv", "360p"}
    }};
    for (const auto& [suffix, quality] : qualities) {
        if (url.find(suffix) != std::string::npos) return std::string(quality);
    }
    return "unknown";
}

static json normalizeExtractorResult(const json& value,
                                     const std::string& method,
                                     const std::string& username) {
    json result = value.is_object() ? value : json::object();
    result["method"] = method;
    result["username"] = username;

    if (result.value("success", false)) {
        const std::string url = result.value("url", "");
        if (!validTikTokFlvUrl(url)) {
            result["success"] = false;
            result["status"] = "technical_error";
            result["error"] = "Extractor returned a URL that is not an allowed HTTPS TikTok-CDN FLV URL";
            result.erase("url");
            return result;
        }
        result["status"] = "live";
        if (!result.contains("quality")) result["quality"] = qualityKeyFromUrl(url);
        if (!result.contains("timestamp")) result["timestamp"] = timestampNow();
        return result;
    }

    if (!result.contains("status") || !result["status"].is_string()) {
        result["status"] = "technical_error";
    }
    return result;
}

static Execution runFallback(const fs::path& scriptPath,
                             const std::vector<std::string>& args) {
    Execution execution;
    int outPipe[2], errPipe[2];
    if (pipe(outPipe) != 0 || pipe(errPipe) != 0) {
        execution.stderrText = "failed to create fallback pipes";
        return execution;
    }

    const pid_t pid = fork();
    if (pid < 0) {
        close(outPipe[0]); close(outPipe[1]);
        close(errPipe[0]); close(errPipe[1]);
        execution.stderrText = "failed to start fallback process";
        return execution;
    }

    if (pid == 0) {
        setpgid(0, 0);
        close(outPipe[0]);
        close(errPipe[0]);
        dup2(outPipe[1], STDOUT_FILENO);
        dup2(errPipe[1], STDERR_FILENO);
        close(outPipe[1]);
        close(errPipe[1]);

        std::vector<std::string> storage;
        storage.reserve(args.size() + 2);
        storage.emplace_back("bash");
        storage.push_back(scriptPath.string());
        storage.insert(storage.end(), args.begin(), args.end());

        std::vector<char*> argv;
        argv.reserve(storage.size() + 1);
        for (auto& item : storage) argv.push_back(item.data());
        argv.push_back(nullptr);
        execvp("bash", argv.data());
        const std::string error = std::string("failed to execute fallback: ") + std::strerror(errno) + "\n";
        (void)!write(STDERR_FILENO, error.data(), error.size());
        _exit(127);
    }

    setpgid(pid, pid);
    close(outPipe[1]);
    close(errPipe[1]);
    fcntl(outPipe[0], F_SETFL, fcntl(outPipe[0], F_GETFL) | O_NONBLOCK);
    fcntl(errPipe[0], F_SETFL, fcntl(errPipe[0], F_GETFL) | O_NONBLOCK);

    bool outOpen = true, errOpen = true, childDone = false;
    int status = 0;
    const auto deadline = std::chrono::steady_clock::now() +
                          std::chrono::milliseconds(FALLBACK_TIMEOUT_MS);

    auto collect = [&](int fd, std::string& target, bool& open) {
        char buffer[8192];
        for (;;) {
            const ssize_t count = read(fd, buffer, sizeof(buffer));
            if (count > 0) {
                if (target.size() + static_cast<std::size_t>(count) > FALLBACK_MAX_OUTPUT) {
                    execution.overflow = true;
                } else if (!execution.overflow) {
                    target.append(buffer, static_cast<std::size_t>(count));
                }
            } else if (count == 0) {
                open = false;
                close(fd);
                break;
            } else {
                if (errno == EAGAIN || errno == EWOULDBLOCK) break;
                open = false;
                close(fd);
                break;
            }
        }
    };

    while (outOpen || errOpen || !childDone) {
        if (!execution.timedOut && std::chrono::steady_clock::now() >= deadline && !childDone) {
            execution.timedOut = true;
            kill(-pid, SIGTERM);
            std::thread([pid] {
                std::this_thread::sleep_for(std::chrono::seconds(3));
                kill(-pid, SIGKILL);
            }).detach();
        }

        pollfd fds[2]{};
        nfds_t count = 0;
        if (outOpen) fds[count++] = {outPipe[0], POLLIN | POLLHUP, 0};
        if (errOpen) fds[count++] = {errPipe[0], POLLIN | POLLHUP, 0};
        if (count) poll(fds, count, 100);
        if (outOpen) collect(outPipe[0], execution.stdoutText, outOpen);
        if (errOpen) collect(errPipe[0], execution.stderrText, errOpen);

        if (!childDone) {
            const pid_t result = waitpid(pid, &status, WNOHANG);
            if (result == pid) childDone = true;
            else if (result < 0 && errno != EINTR) childDone = true;
        }
    }

    if (WIFEXITED(status)) execution.code = WEXITSTATUS(status);
    else if (WIFSIGNALED(status)) execution.code = 128 + WTERMSIG(status);
    else execution.code = 2;

    if (execution.overflow) {
        execution.stdoutText.clear();
        execution.stderrText = "fallback output exceeded limit";
        execution.code = 2;
    } else if (execution.timedOut) {
        execution.stderrText = trim(execution.stderrText + "\nfallback timeout");
        execution.code = 2;
    } else {
        execution.stdoutText = trim(execution.stdoutText);
        execution.stderrText = trim(execution.stderrText);
    }
    return execution;
}

static json parseFallbackResult(const std::string& method,
                                const std::string& username,
                                const Execution& execution) {
    for (const std::string* text : {&execution.stdoutText, &execution.stderrText}) {
        if (text->empty()) continue;
        try {
            const json value = json::parse(*text);
            if (value.is_object() || value.is_array()) {
                return normalizeExtractorResult(value, method, username);
            }
        } catch (...) {
            // Den naechsten Ausgabekanal versuchen.
        }
    }

    json result{
        {"success", false},
        {"status", execution.code == 75 ? "overloaded" : "technical_error"},
        {"method", method},
        {"username", username},
        {"message", execution.stderrText.empty()
                        ? "fallback exited " + std::to_string(execution.code)
                        : execution.stderrText}
    };
    return normalizeExtractorResult(result, method, username);
}

static std::string qualityFormat(const std::string& quality) {
    if (quality == "original")
        return "hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld";
    if (quality == "1080p60")
        return "hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld";
    if (quality == "720p60")
        return "hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld";
    if (quality == "720p")
        return "hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld";
    if (quality == "540p") return "hls-sd/hls-ld/flv-sd/flv-ld";
    if (quality == "360p") return "hls-ld/flv-ld";
    return "hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld";
}

static bool isSuccessfulStreamResponse(int status, const std::string& url) {
    return status >= 200 && status < 300 && validTikTokFlvUrl(url);
}

static json extractWithPlaywright(const std::string& username,
                                  const std::string& qualityPreference) {
    (void)username;
    (void)qualityPreference;
    return {
        {"success", false},
        {"method", "playwright"},
        {"status", "dependency_missing"},
        {"error", "Playwright is not available as a native C++ dependency"}
    };
}

static json tryStreamlink(const fs::path& baseDir,
                          const std::string& username,
                          const std::string& quality) {
    const auto script = baseDir / "extraction-methods" / "extract-tiktok-streamlink.sh";
    return parseFallbackResult(
        "streamlink", username,
        runFallback(script, {username, quality, "--json"}));
}

static json tryYtDlp(const fs::path& baseDir,
                     const std::string& username,
                     const std::string& quality) {
    const auto script = baseDir / "extraction-methods" / "extract-tiktok-yt-dlp.sh";
    return parseFallbackResult(
        "yt-dlp", username,
        runFallback(script, {username, qualityFormat(quality), "--json"}));
}

static json getStreamUrl(const fs::path& baseDir,
                         const std::string& username,
                         const std::string& qualityPreference) {
    const std::string timestamp = timestampNow();

    logMessage("[1/3] Trying Playwright for @" + username + "...");
    json pwResult = extractWithPlaywright(username, qualityPreference);
    if (pwResult.value("success", false)) {
        pwResult["timestamp"] = timestamp;
        return pwResult;
    }
    if (pwResult.value("status", "") == "restricted" ||
        pwResult.value("status", "") == "overloaded") {
        return pwResult;
    }
    logMessage("Playwright result: " +
               pwResult.value("reason", pwResult.value("error", std::string("failed"))));

    logMessage("[2/3] Trying streamlink for @" + username +
               " (quality: " + qualityPreference + ")...");
    json slResult = tryStreamlink(baseDir, username, qualityPreference);
    if (slResult.value("success", false)) return slResult;
    if (slResult.value("status", "") == "restricted" ||
        slResult.value("status", "") == "overloaded") {
        return slResult;
    }
    logMessage("Streamlink result: " +
               slResult.value("message", slResult.value("error", std::string("failed"))));

    logMessage("[3/3] Trying yt-dlp for @" + username + "...");
    json ytResult = tryYtDlp(baseDir, username, qualityPreference);
    if (ytResult.value("success", false)) return ytResult;
    if (ytResult.value("status", "") == "restricted" ||
        ytResult.value("status", "") == "overloaded") {
        return ytResult;
    }
    logMessage("yt-dlp result: " +
               ytResult.value("message", ytResult.value("error", std::string("failed"))));

    std::string status = "technical_error";
    const std::array<json, 3> results{pwResult, slResult, ytResult};
    for (const auto& result : results) {
        if (result.value("status", "") == "offline") {
            status = "offline";
            break;
        }
        if (result.value("status", "") == "restricted") {
            status = "restricted";
            break;
        }
        if (result.value("status", "") == "overloaded") {
            status = "overloaded";
            break;
        }
    }

    json finalResult{
        {"success", false},
        {"status", status},
        {"username", username},
        {"message", "All extraction methods failed (Playwright, streamlink, yt-dlp)."},
        {"timestamp", timestamp}
    };
    if (pwResult.contains("reason")) finalResult["playwrightReason"] = pwResult["reason"];
    else if (pwResult.contains("error")) finalResult["playwrightReason"] = pwResult["error"];
    if (slResult.contains("message")) finalResult["streamlinkReason"] = slResult["message"];
    else if (slResult.contains("error")) finalResult["streamlinkReason"] = slResult["error"];
    if (ytResult.contains("message")) finalResult["ytdlpReason"] = ytResult["message"];
    else if (ytResult.contains("error")) finalResult["ytdlpReason"] = ytResult["error"];
    return finalResult;
}

static int exitCodeForResult(const json& result) {
    if (result.value("success", false)) return 0;
    if (result.value("status", "") == "overloaded") return 75;
    if (result.value("status", "") == "technical_error" ||
        result.value("status", "") == "dependency_missing") return 2;
    return 1;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Usage: tiktok-get-stream <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]\n";
        return 1;
    }

    const auto username = normalizeUsername(argv[1]);
    if (!username) {
        std::cerr << "Invalid username\n";
        return 64;
    }

    const char* forceOffline = std::getenv("TIKTOK_FORCE_OFFLINE");
    if (forceOffline && std::string(forceOffline) == "1") return 1;

    std::string quality = "auto";
    bool jsonOutput = false;
    for (int i = 2; i < argc; ++i) {
        const std::string argument = argv[i];
        if (argument == "--json") {
            jsonOutput = true;
        } else if (!argument.starts_with("--")) {
            quality = argument;
        }
    }

    const std::array<std::string, 7> allowed{
        "original", "1080p60", "720p60", "720p", "540p", "360p", "auto"
    };
    if (std::find(allowed.begin(), allowed.end(), quality) == allowed.end()) {
        std::cerr << "Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto\n";
        return 64;
    }

    std::error_code ec;
    fs::path executablePath = fs::absolute(argv[0], ec);
    if (ec) executablePath = argv[0];
    const fs::path baseDir = executablePath.parent_path();

    try {
        json result = getStreamUrl(baseDir, *username, quality);
        if (jsonOutput) {
            std::cout << result.dump(2) << '\n';
        } else if (result.value("success", false)) {
            std::cout << result.value("url", "") << '\n';
        } else {
            std::cerr << result.value("message", std::string("Stream extraction failed")) << '\n';
        }
        return exitCodeForResult(result);
    } catch (const std::exception& error) {
        std::cerr << "Unhandled error: " << error.what() << '\n';
        return 2;
    }
}
