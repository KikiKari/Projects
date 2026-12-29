// abstraction-provenance: {"artifact_sha256": "8514c7b4e79970df3779038f852a2a323fb7d66277a3cec5874541710f3818d9", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "cpp"}
// tiktok-common.test.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
// Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdlib>
#include <iostream>
#include <map>
#include <optional>
#include <regex>
#include <stdexcept>
#include <string>
#include <vector>

struct LoadState {
    bool overloaded = false;
};

struct ExtractorResult {
    std::string status;
    std::optional<std::string> url;
};

struct DirectLiveStateInput {
    std::string username;
    std::string currentPath;
    std::string title;
    std::string bodyText;
    bool successfulStreamResponse = false;
};

struct Result {
    bool success = false;
    std::string status;
};

static void require(bool condition, const std::string& message = "test assertion failed") {
    if (!condition) {
        throw std::runtime_error(message);
    }
}

static std::string trim(const std::string& value) {
    const auto first = std::find_if_not(value.begin(), value.end(), [](unsigned char c) {
        return std::isspace(c);
    });
    const auto last = std::find_if_not(value.rbegin(), value.rend(), [](unsigned char c) {
        return std::isspace(c);
    }).base();

    if (first >= last) {
        return {};
    }
    return std::string(first, last);
}

static std::string normalizeUsername(const std::string& input) {
    std::string username = trim(input);
    if (!username.empty() && username.front() == '@') {
        username.erase(username.begin());
    }

    static const std::regex validUsername(R"(^[A-Za-z0-9._]+$)");
    if (username.empty() || !std::regex_match(username, validUsername)) {
        throw std::invalid_argument("Invalid TikTok username");
    }
    return username;
}

static std::vector<std::string> liveHrefSelectors(const std::string& username) {
    const std::string normalized = normalizeUsername(username);
    return {
        "a[href=\"/@" + normalized + "/live\"]",
        "a[href^=\"/@" + normalized + "/live?\"]"
    };
}

static double parseNumber(const std::map<std::string, std::string>& values,
                          const std::string& key,
                          double fallback) {
    const auto it = values.find(key);
    if (it == values.end()) {
        return fallback;
    }

    try {
        std::size_t consumed = 0;
        const double parsed = std::stod(it->second, &consumed);
        if (consumed != it->second.size() || !std::isfinite(parsed)) {
            return fallback;
        }
        return parsed;
    } catch (...) {
        return fallback;
    }
}

static LoadState loadState(const std::map<std::string, std::string>& environment) {
    const double testLoad = parseNumber(environment, "TIKTOK_TEST_LOAD_PER_CPU", 0.0);
    const double maxLoad = parseNumber(environment, "TIKTOK_MAX_LOAD_PER_CPU", 1.0);
    return {testLoad > maxLoad};
}

static bool isAllowedStreamUrl(const std::string& url) {
    static const std::regex urlPattern(
        R"(^https://[^/?#]+(/[^?#]*\.(?:flv|m3u8))(?:\?[^#]*)?(?:#.*)?$)",
        std::regex::icase
    );

    std::smatch match;
    if (!std::regex_match(url, match, urlPattern)) {
        return false;
    }

    const auto schemeEnd = url.find("://");
    const auto hostStart = schemeEnd + 3;
    const auto hostEnd = url.find_first_of("/:?#", hostStart);
    const std::string host = url.substr(
        hostStart,
        hostEnd == std::string::npos ? std::string::npos : hostEnd - hostStart
    );

    const std::string lowerHost = [&host]() {
        std::string result = host;
        std::transform(result.begin(), result.end(), result.begin(), [](unsigned char c) {
            return static_cast<char>(std::tolower(c));
        });
        return result;
    }();

    return lowerHost.find(".tiktokcdn-") != std::string::npos &&
           lowerHost.size() >= 4 &&
           lowerHost.compare(lowerHost.size() - 4, 4, ".com") == 0;
}

static bool isSuccessfulStreamResponse(int statusCode, const std::string& url) {
    return (statusCode == 200 || statusCode == 206) && isAllowedStreamUrl(url);
}

static ExtractorResult normalizeExtractorResult(
    const std::map<std::string, std::string>& input,
    const std::string&,
    const std::string&) {
    const auto successIt = input.find("success");
    const auto statusIt = input.find("status");
    const auto urlIt = input.find("url");

    const bool successIsTrue = successIt != input.end() && successIt->second == "true";
    const bool successIsFalse = successIt != input.end() && successIt->second == "false";
    const std::string status = statusIt == input.end() ? "" : statusIt->second;

    if (successIsFalse && status == "offline") {
        return {"offline", std::nullopt};
    }

    if (successIsTrue && status == "live" &&
        urlIt != input.end() && isAllowedStreamUrl(urlIt->second)) {
        return {"live", urlIt->second};
    }

    return {"technical_error", std::nullopt};
}

static std::string classifyFinalFailure(const std::vector<std::string>& failures) {
    if (std::find(failures.begin(), failures.end(), "offline") != failures.end()) {
        return "offline";
    }
    if (std::find(failures.begin(), failures.end(), "dependency_missing") != failures.end()) {
        return "dependency_missing";
    }
    return "technical_error";
}

static int exitCodeForResult(const Result& result) {
    if (result.status == "technical_error") {
        return 2;
    }
    if (result.status == "restricted") {
        return 1;
    }
    return 0;
}

static std::string lowercase(std::string value) {
    std::transform(value.begin(), value.end(), value.begin(), [](unsigned char c) {
        return static_cast<char>(std::tolower(c));
    });
    return value;
}

static std::string classifyDirectLiveState(const DirectLiveStateInput& input) {
    const std::string body = lowercase(input.bodyText);

    if (body.find("unangenehm") != std::string::npos ||
        body.find("sensitive content") != std::string::npos ||
        body.find("content warning") != std::string::npos ||
        body.find("restricted") != std::string::npos) {
        return "restricted";
    }

    if (body.find("live has ended") != std::string::npos ||
        body.find("live ended") != std::string::npos ||
        body.find("has ended") != std::string::npos) {
        return "offline";
    }

    if (input.successfulStreamResponse) {
        return "live";
    }

    const std::string expectedPath = "/@" + input.username + "/live";
    if (input.currentPath != expectedPath) {
        return "offline";
    }

    return "offline";
}

static bool hasMatchingLiveLink(const std::string& html,
                                const std::vector<std::string>& selectors) {
    static const std::regex hrefPattern(R"re(href\s*=\s*["']([^"']*)["'])re",
                                        std::regex::icase);
    for (std::sregex_iterator it(html.begin(), html.end(), hrefPattern), end; it != end; ++it) {
        const std::string href = (*it)[1].str();
        for (const std::string& selector : selectors) {
            const std::string exactPrefix = "a[href=\"";
            const std::string startsPrefix = "a[href^=\"";

            if (selector.compare(0, exactPrefix.size(), exactPrefix) == 0) {
                const std::size_t valueStart = exactPrefix.size();
                const std::size_t valueEnd = selector.find("\"]", valueStart);
                if (valueEnd != std::string::npos &&
                    href == selector.substr(valueStart, valueEnd - valueStart)) {
                    return true;
                }
            } else if (selector.compare(0, startsPrefix.size(), startsPrefix) == 0) {
                const std::size_t valueStart = startsPrefix.size();
                const std::size_t valueEnd = selector.find("\"]", valueStart);
                if (valueEnd != std::string::npos &&
                    href.rfind(selector.substr(valueStart, valueEnd - valueStart), 0) == 0) {
                    return true;
                }
            }
        }
    }
    return false;
}

int main() {
    try {
        require(normalizeUsername("@example_creator") == "example_creator");
        require(normalizeUsername(" example_creator ") == "example_creator");

        bool invalidUsernameRejected = false;
        try {
            normalizeUsername("example_creator;id");
        } catch (const std::invalid_argument&) {
            invalidUsernameRejected = true;
        }
        require(invalidUsernameRejected);

        require(liveHrefSelectors("example_creator") ==
                std::vector<std::string>{
                    "a[href=\"/@example_creator/live\"]",
                    "a[href^=\"/@example_creator/live?\"]"
                });

        require(loadState({
            {"TIKTOK_TEST_LOAD_PER_CPU", "2"},
            {"TIKTOK_MAX_LOAD_PER_CPU", "1.5"}
        }).overloaded);

        require(isAllowedStreamUrl(
            "https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x"));
        require(!isAllowedStreamUrl(
            "https://attacker.example/path/tiktokcdn/video.flv"));
        require(!isAllowedStreamUrl(
            "http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv"));

        const std::string allowedUrl =
            "https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x";
        require(isSuccessfulStreamResponse(200, allowedUrl));
        require(isSuccessfulStreamResponse(206, allowedUrl));
        require(!isSuccessfulStreamResponse(404, allowedUrl));

        require(normalizeExtractorResult(
                    {{"success", "false"}, {"status", "offline"}},
                    "streamlink",
                    "example_creator").status == "technical_error");

        require(normalizeExtractorResult(
                    {{"success", "true"}, {"status", "live"}},
                    "streamlink",
                    "example_creator").status == "technical_error");

        const ExtractorResult offlineResult = normalizeExtractorResult(
            {{"success", "false"}, {"status", "offline"}, {"url", allowedUrl}},
            "streamlink",
            "example_creator");
        require(offlineResult.status == "offline");
        require(!offlineResult.url.has_value());

        require(normalizeExtractorResult(
                    {{"success", "true"}, {"status", "live"}, {"url", allowedUrl}},
                    "streamlink",
                    "example_creator").status == "live");

        require(classifyFinalFailure({"offline", "dependency_missing"}) == "offline");
        require(exitCodeForResult({false, "restricted"}) == 1);
        require(exitCodeForResult({false, "technical_error"}) == 2);

        require(classifyDirectLiveState({
                    "example_creator",
                    "/@example_creator/live",
                    "Example (@example_creator) is LIVE - TikTok LIVE",
                    "Dieses LIVE enthält Themen, die unangenehm sein könnten.",
                    false
                }) == "restricted");

        require(classifyDirectLiveState({
                    "example_creator",
                    "/@example_creator/live",
                    "Example (@example_creator) is LIVE - TikTok LIVE",
                    "LIVE has ended",
                    false
                }) == "offline");

        require(classifyDirectLiveState({
                    "example_creator",
                    "/@example_creator/live",
                    "Example (@example_creator) is LIVE - TikTok LIVE",
                    "Suggested LIVE creators",
                    true
                }) == "live");

        const std::string html = R"html(
            <aside><a href="/@other_creator/live"><span>LIVE</span></a></aside>
            <main><header><h1>example_creator</h1></header></main>
        )html";
        require(!hasMatchingLiveLink(html, liveHrefSelectors("example_creator")),
                "sidebar LIVE for another account must not match");
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }

    return 0;
}
