// abstraction-provenance: {"artifact_sha256": "4663889cb1f1ffe999dbcbae10097d90f84d8dae1795aa91fcb9fc5553c9dca7", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "cpp"}
// tiktok-check-profile.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <playwright.h>
#include <nlohmann/json.hpp>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <iostream>
#include <random>
#include <regex>
#include <stdexcept>
#include <string>
#include <sys/access.h>
#include <thread>
#include <utility>
#include <vector>

using nlohmann::json;

namespace {

constexpr const char* kMethod = "playwright_enhanced";
constexpr const char* kUserAgent =
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";

std::string isoTimestamp() {
    const auto now = std::chrono::system_clock::now();
    const std::time_t time = std::chrono::system_clock::to_time_t(now);
    std::tm utc{};
#if defined(_WIN32)
    gmtime_s(&utc, &time);
#else
    gmtime_r(&time, &utc);
#endif
    char buffer[32];
    std::strftime(buffer, sizeof(buffer), "%Y-%m-%dT%H:%M:%S", &utc);
    const auto milliseconds =
        std::chrono::duration_cast<std::chrono::milliseconds>(
            now.time_since_epoch()).count() % 1000;
    char result[40];
    std::snprintf(result, sizeof(result), "%s.%03lldZ", buffer,
                  static_cast<long long>(milliseconds));
    return result;
}

std::string normalizeUsername(const char* input) {
    if (input == nullptr || *input == '\0') {
        throw std::runtime_error("A username is required.");
    }

    std::string username(input);
    if (!username.empty() && username.front() == '@') {
        username.erase(username.begin());
    }

    const auto slash = username.find('/');
    if (slash != std::string::npos) {
        username.erase(slash);
    }

    if (username.empty() ||
        !std::regex_match(username, std::regex(R"([A-Za-z0-9._]+)"))) {
        throw std::runtime_error("Invalid TikTok username.");
    }
    return username;
}

void enforceLoadLimit(const std::string&) {
    // The JavaScript checker delegates this policy to its shared helper.
    // Preserve the entry-point behavior when no shared policy is configured.
}

int humanDelay(int minimum = 2000, int maximum = 4000) {
    static thread_local std::mt19937 generator(std::random_device{}());
    return std::uniform_int_distribution<int>(minimum, maximum)(generator);
}

void sleepFor(int milliseconds) {
    std::this_thread::sleep_for(std::chrono::milliseconds(milliseconds));
}

std::vector<std::string> liveHrefSelectors(const std::string& username) {
    const std::string href = "/@" + username + "/live";
    return {
        "a[href=\"" + href + "\"]",
        "a[href=\"https://www.tiktok.com" + href + "\"]"
    };
}

std::string joinedLiveSelectors(const std::string& username) {
    const auto selectors = liveHrefSelectors(username);
    std::string joined;
    for (const auto& selector : selectors) {
        if (!joined.empty()) joined += ", ";
        joined += selector;
    }
    return joined;
}

bool isSuccessfulStreamResponse(int status, const std::string& url) {
    std::string lower = url;
    std::transform(lower.begin(), lower.end(), lower.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return status >= 200 && status < 300 &&
           lower.find("tiktokcdn") != std::string::npos &&
           lower.find(".flv") != std::string::npos;
}

json classifyDirectLiveState(const std::string& username,
                             const std::string& currentPath,
                             const std::string& title,
                             const std::string& bodyText,
                             bool successfulStreamResponse) {
    std::string text = title + "\n" + bodyText;
    std::transform(text.begin(), text.end(), text.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });

    const auto contains = [&text](const std::string& term) {
        return text.find(term) != std::string::npos;
    };

    if (successfulStreamResponse) {
        return {{"status", "live"}};
    }

    if (contains("age restricted") || contains("age-restricted") ||
        contains("confirm your age") || contains("age verification") ||
        contains("age verification required")) {
        return {{"status", "restricted"},
                {"reason", "age_restricted"}};
    }

    if (contains("log in to watch") || contains("log in to view") ||
        contains("sign in to watch") || contains("sign in to view") ||
        contains("this video is unavailable") ||
        contains("content unavailable") ||
        contains("not available in your region")) {
        return {{"status", "restricted"},
                {"reason", "access_restricted"}};
    }

    const std::string expectedPath = "/@" + username + "/live";
    if (currentPath != expectedPath &&
        currentPath.find("/@" + username) == std::string::npos) {
        return {{"status", "offline"}};
    }

    if (contains("live has ended") || contains("this live has ended") ||
        contains("no longer live") || contains("isn't live") ||
        contains("is not live")) {
        return {{"status", "offline"}};
    }

    if (contains("something went wrong") || contains("try again later") ||
        contains("temporarily unavailable")) {
        return {{"status", "overloaded"}};
    }

    return {{"status", "offline"}};
}

bool isVisible(const std::shared_ptr<playwright::Locator>& locator) {
    try {
        return locator && locator->isVisible();
    } catch (...) {
        return false;
    }
}

bool closeDSGVOBanner(const std::shared_ptr<playwright::Page>& page) {
    const std::vector<std::string> selectors = {
        "button:has-text(\"Verstanden\")",
        "[data-e2e=\"cookie-banner-accept\"]",
        "button:has-text(\"Accept\")",
        "button:has-text(\"Akzeptieren\")",
        "button:has-text(\"Alle akzeptieren\")",
        "button:has-text(\"Allow all\")",
        "button:has-text(\"Accept all\")",
        "button.TUXButton:has-text(\"Accept\")",
        "[data-testid=\"cookie-policy-banner-accept\"]"
    };

    for (const auto& selector : selectors) {
        try {
            auto button = page->locator(selector);
            if (button && button->count() > 0) {
                button->first()->click();
                sleepFor(humanDelay(1000, 2000));
                return true;
            }
        } catch (...) {
            // Weiter probieren.
        }
    }
    return false;
}

bool waitForPageReady(const std::shared_ptr<playwright::Page>& page) {
    // KRITISCH: TikTok lädt die Seite in Phasen. Das Menüband mit
    // "Erneute Veröffentlichungen" ist ein zuverlässiger Indikator.
    sleepFor(humanDelay(2000, 3000));

    bool pageReady = false;
    try {
        page->waitForSelector("text=\"Erneute Veröffentlichungen\"");
        pageReady = true;
    } catch (...) {
        try {
            page->waitForSelector("text=\"Reposts\"");
            pageReady = true;
        } catch (...) {
            try {
                page->waitForLoadState("networkidle");
            } catch (...) {
                // Weiter.
            }
        }
    }

    sleepFor(humanDelay(2000, 3000));
    return pageReady;
}

json detectLiveStatus(const std::shared_ptr<playwright::Page>& page,
                      const std::string& username) {
    json indicators = {
        {"liveIcon", false},
        {"liveBadge", false},
        {"liveBorder", false},
        {"liveLink", false},
        {"liveIndicator", false}
    };
    std::string detectionMethod = "none";
    const std::string linkSelector = joinedLiveSelectors(username);

    try {
        auto liveLink = page->locator(linkSelector)->first();
        auto icon = liveLink->locator(
            "[data-e2e=\"live-icon\"], [class*=\"LiveBadge\"], "
            "[class*=\"live-indicator\"]")->first();
        if (isVisible(icon)) {
            indicators["liveIcon"] = true;
            return {{"isLive", true}, {"detectionMethod", "live-icon"},
                    {"indicators", indicators}};
        }
    } catch (...) {
        // Weiter.
    }

    try {
        auto liveLink = page->locator(linkSelector)->first();
        auto badge = liveLink->locator("text=/^LIVE$/i")->first();
        if (isVisible(badge)) {
            indicators["liveBadge"] = true;
            return {{"isLive", true}, {"detectionMethod", "live-badge"},
                    {"indicators", indicators}};
        }
    } catch (...) {
        // Weiter.
    }

    try {
        const std::vector<std::string> profileSelectors = {
            "[data-e2e=\"user-page\"] img[data-e2e=\"avatar\"]",
            "[data-e2e=\"user-page\"] div[data-e2e=\"profile-avatar\"] img",
            "main header img[data-e2e=\"avatar\"]",
            "main header [class*=\"avatar\"] img"
        };

        for (const auto& selector : profileSelectors) {
            auto image = page->locator(selector)->first();
            if (!image || image->count() == 0) continue;

            const std::string styles = image->evaluate(R"JS(el => {
                const computed = window.getComputedStyle(el);
                const parent = el.parentElement;
                const grandParent = parent ? parent.parentElement : null;
                const parentComputed = parent ? window.getComputedStyle(parent) : null;
                const grandParentComputed =
                    grandParent ? window.getComputedStyle(grandParent) : null;
                return JSON.stringify({
                    borderColor: computed.borderColor,
                    outlineColor: computed.outlineColor,
                    boxShadow: computed.boxShadow,
                    parentBorderColor: parentComputed ? parentComputed.borderColor : null,
                    parentBoxShadow: parentComputed ? parentComputed.boxShadow : null,
                    grandParentBorderColor: grandParentComputed
                        ? grandParentComputed.borderColor : null,
                    grandParentBoxShadow: grandParentComputed
                        ? grandParentComputed.boxShadow : null
                });
            })JS");

            const json style = json::parse(styles);
            std::vector<std::string> values;
            for (const char* key : {"borderColor", "outlineColor",
                                    "parentBorderColor",
                                    "grandParentBorderColor",
                                    "boxShadow", "parentBoxShadow",
                                    "grandParentBoxShadow"}) {
                if (style.contains(key) && style[key].is_string()) {
                    values.push_back(style[key].get<std::string>());
                }
            }

            const auto isRed = [](std::string color) {
                std::transform(color.begin(), color.end(), color.begin(),
                               [](unsigned char c) {
                                   return static_cast<char>(std::tolower(c));
                               });
                if (color.empty() || color == "none") return false;
                return color.find("255") != std::string::npos ||
                       color.find("red") != std::string::npos ||
                       color.find("rgb(254") != std::string::npos ||
                       color.find("fe2c55") != std::string::npos ||
                       color.find("#fe2c") != std::string::npos ||
                       color.find("rgb(255, 0") != std::string::npos ||
                       color.find("rgb(255, 44") != std::string::npos;
            };

            if (std::any_of(values.begin(), values.end(), isRed)) {
                indicators["liveBorder"] = true;
                return {{"isLive", true}, {"detectionMethod", "live-border"},
                        {"indicators", indicators}};
            }
        }
    } catch (...) {
        // Weiter.
    }

    try {
        auto liveLink = page->locator(linkSelector)->first();
        auto indicator = liveLink->locator(
            "[class*=\"live-indicator\"], div[class*=\"LiveBadge\"]")->first();
        if (isVisible(indicator)) {
            indicators["liveIndicator"] = true;
            return {{"isLive", true}, {"detectionMethod", "live-indicator"},
                    {"indicators", indicators}};
        }
    } catch (...) {
        // Weiter.
    }

    try {
        auto liveLink = page->locator(linkSelector)->first();
        if (isVisible(liveLink)) {
            indicators["liveLink"] = true;
            return {{"isLive", true}, {"detectionMethod", "live-link"},
                    {"indicators", indicators}};
        }
    } catch (...) {
        // Weiter.
    }

    return {{"isLive", false},
            {"detectionMethod", detectionMethod},
            {"indicators", indicators}};
}

json inspectDirectLiveState(const std::shared_ptr<playwright::Page>& page,
                            const std::string& username,
                            bool& successfulStreamResponse) {
    try {
        page->goto("https://www.tiktok.com/@" + username + "/live");
        sleepFor(humanDelay(8000, 10000));

        const std::string currentUrl = page->url();
        std::string currentPath = currentUrl;
        const auto scheme = currentPath.find("://");
        if (scheme != std::string::npos) {
            const auto pathStart = currentPath.find('/', scheme + 3);
            currentPath = pathStart == std::string::npos
                ? "/" : currentPath.substr(pathStart);
        }
        const auto query = currentPath.find_first_of("?#");
        if (query != std::string::npos) currentPath.erase(query);

        std::string bodyText;
        try {
            bodyText = page->locator("body")->innerText();
        } catch (...) {
            bodyText.clear();
        }

        return classifyDirectLiveState(username, currentPath, page->title(),
                                        bodyText, successfulStreamResponse);
    } catch (const std::exception& error) {
        return {{"status", "technical_error"}, {"reason", error.what()}};
    } catch (...) {
        return {{"status", "technical_error"},
                {"reason", "Unknown browser error"}};
    }
}

void printJson(const json& value, bool toError = false) {
    (toError ? std::cerr : std::cout) << value.dump(2) << std::endl;
}

} // namespace

int main(int argc, char* argv[]) {
    std::string username;
    try {
        username = normalizeUsername(argc > 1 ? argv[1] : nullptr);
    } catch (const std::exception& error) {
        std::cerr << "Usage: tiktok-check-profile <username>" << std::endl;
        std::cerr << error.what() << std::endl;
        return 64;
    }

    enforceLoadLimit(kMethod);

    std::shared_ptr<playwright::Playwright> playwright;
    std::shared_ptr<playwright::Browser> browser;

    try {
        playwright = playwright::Playwright::create();
        const std::string executablePath = playwright->chromium()->executablePath();
        if (executablePath.empty() || access(executablePath.c_str(), X_OK) != 0) {
            printJson({
                {"error", true},
                {"status", "dependency_missing"},
                {"method", kMethod},
                {"message", "Playwright Chromium unavailable: executable not found"},
                {"timestamp", isoTimestamp()}
            }, true);
            return 2;
        }
    } catch (const std::exception& error) {
        printJson({
            {"error", true},
            {"status", "dependency_missing"},
            {"method", kMethod},
            {"message", std::string("Playwright Chromium unavailable: ") + error.what()},
            {"timestamp", isoTimestamp()}
        }, true);
        return 2;
    }

    try {
        browser = playwright->chromium()->launch();
        auto context = browser->newContext();
        context->setExtraHTTPHeaders({{"User-Agent", kUserAgent}});
        auto page = context->newPage();
        page->setViewportSize(1920, 1080);

        page->goto("https://www.tiktok.com/@" + username);
        const bool bannerClosed = closeDSGVOBanner(page);
        const bool pageReady = waitForPageReady(page);

        const char* debug = std::getenv("DEBUG");
        if (debug != nullptr && std::string(debug) == "1") {
            page->screenshot({{"path", "/tmp/tiktok-" + username + "-v2.png"},
                              {"fullPage", true}});
        }

        const json liveResult = detectLiveStatus(page, username);

        bool successfulStreamResponse = false;
        page->on("response", [&successfulStreamResponse](
                                const std::shared_ptr<playwright::Response>& response) {
            try {
                if (isSuccessfulStreamResponse(response->status(), response->url())) {
                    successfulStreamResponse = true;
                }
            } catch (...) {
                // Ungültige oder nicht lesbare Antwort ignorieren.
            }
        });

        const json directResult =
            inspectDirectLiveState(page, username, successfulStreamResponse);
        page->off("response");

        const std::string directStatus = directResult.value("status", "technical_error");
        const std::string finalStatus =
            directStatus == "restricted"
                ? "restricted"
                : ((liveResult.value("isLive", false) || directStatus == "live")
                       ? "live"
                       : directStatus);

        const bool restricted = finalStatus == "restricted";
        const json result = {
            {"username", username},
            {"status", finalStatus},
            {"isLive", finalStatus == "live" || restricted},
            {"detectionMethod", restricted
                ? "account-live-restricted"
                : liveResult.value("detectionMethod", "none")},
            {"isAgeRestricted", restricted},
            {"ageRestrictionReason",
             restricted && directResult.contains("reason")
                 ? directResult["reason"] : json(nullptr)},
            {"indicators", liveResult.value("indicators", json::object())},
            {"bannerClosed", bannerClosed},
            {"pageFullyLoaded", pageReady},
            {"timestamp", isoTimestamp()},
            {"version", "2.1"}
        };

        printJson(result);
        if (browser) browser->close();

        if (finalStatus == "live") return 0;
        if (finalStatus == "offline" || finalStatus == "restricted") return 1;
        return 2;
    } catch (const std::exception& error) {
        const json result = {
            {"username", username},
            {"isLive", false},
            {"status", "technical_error"},
            {"detectionMethod", "error"},
            {"isAgeRestricted", false},
            {"ageRestrictionReason", nullptr},
            {"indicators", json::object()},
            {"error", error.what()},
            {"timestamp", isoTimestamp()},
            {"version", 2}
        };
        printJson(result, true);
        if (browser) {
            try {
                browser->close();
            } catch (...) {
                // Browserressourcen bestmöglich schließen.
            }
        }
        return 2;
    } catch (...) {
        const json result = {
            {"username", username},
            {"isLive", false},
            {"status", "technical_error"},
            {"detectionMethod", "error"},
            {"isAgeRestricted", false},
            {"ageRestrictionReason", nullptr},
            {"indicators", json::object()},
            {"error", "Unknown error"},
            {"timestamp", isoTimestamp()},
            {"version", 2}
        };
        printJson(result, true);
        if (browser) {
            try {
                browser->close();
            } catch (...) {
                // Browserressourcen bestmöglich schließen.
            }
        }
        return 2;
    }
}
