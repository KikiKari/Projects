// abstraction-provenance: {"artifact_sha256": "e749cd04090c04b2ccb83498b2d3b980fcff1ed905d22d5f2dd4b32b773137d5", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "cpp"}
// tiktok-common.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <regex>
#include <sstream>
#include <string>
#include <utility>
#include <variant>
#include <vector>

#if defined(__unix__) || defined(__APPLE__)
#include <unistd.h>
#endif

class Json {
public:
    using Array = std::vector<Json>;
    using Object = std::vector<std::pair<std::string, Json>>;
    using Value = std::variant<std::nullptr_t, bool, double, std::string, Array, Object>;

    Json() : value_(nullptr) {}
    Json(std::nullptr_t) : value_(nullptr) {}
    Json(bool value) : value_(value) {}
    Json(int value) : value_(static_cast<double>(value)) {}
    Json(double value) : value_(value) {}
    Json(const char* value) : value_(std::string(value)) {}
    Json(std::string value) : value_(std::move(value)) {}
    Json(Array value) : value_(std::move(value)) {}
    Json(Object value) : value_(std::move(value)) {}

    bool isNull() const { return std::holds_alternative<std::nullptr_t>(value_); }
    bool isBool() const { return std::holds_alternative<bool>(value_); }
    bool isNumber() const { return std::holds_alternative<double>(value_); }
    bool isString() const { return std::holds_alternative<std::string>(value_); }
    bool isArray() const { return std::holds_alternative<Array>(value_); }
    bool isObject() const { return std::holds_alternative<Object>(value_); }

    bool boolean() const { return std::get<bool>(value_); }
    double number() const { return std::get<double>(value_); }
    const std::string& string() const { return std::get<std::string>(value_); }
    const Array& array() const { return std::get<Array>(value_); }
    Array& array() { return std::get<Array>(value_); }
    const Object& object() const { return std::get<Object>(value_); }
    Object& object() { return std::get<Object>(value_); }

    const Json* get(const std::string& key) const {
        if (!isObject()) return nullptr;
        for (const auto& entry : object()) {
            if (entry.first == key) return &entry.second;
        }
        return nullptr;
    }

    void set(const std::string& key, Json value) {
        if (!isObject()) value_ = Object{};
        for (auto& entry : object()) {
            if (entry.first == key) {
                entry.second = std::move(value);
                return;
            }
        }
        object().emplace_back(key, std::move(value));
    }

    void erase(const std::string& key) {
        if (!isObject()) return;
        auto& entries = object();
        entries.erase(std::remove_if(entries.begin(), entries.end(),
            [&](const auto& entry) { return entry.first == key; }), entries.end());
    }

private:
    Value value_;
};

static std::string jsonQuote(const std::string& value) {
    std::ostringstream out;
    out << '"';
    for (unsigned char c : value) {
        switch (c) {
            case '"': out << "\\\""; break;
            case '\\': out << "\\\\"; break;
            case '\b': out << "\\b"; break;
            case '\f': out << "\\f"; break;
            case '\n': out << "\\n"; break;
            case '\r': out << "\\r"; break;
            case '\t': out << "\\t"; break;
            default:
                if (c < 0x20) {
                    out << "\\u" << std::hex << std::setw(4) << std::setfill('0')
                        << static_cast<int>(c) << std::dec;
                } else {
                    out << static_cast<char>(c);
                }
        }
    }
    out << '"';
    return out.str();
}

static std::string stringifyJson(const Json& value) {
    if (value.isNull()) return "null";
    if (value.isBool()) return value.boolean() ? "true" : "false";
    if (value.isNumber()) {
        const double number = value.number();
        if (!std::isfinite(number)) return "null";
        std::ostringstream out;
        out << std::setprecision(15) << number;
        return out.str();
    }
    if (value.isString()) return jsonQuote(value.string());
    if (value.isArray()) {
        std::string result = "[";
        bool first = true;
        for (const auto& element : value.array()) {
            if (!first) result += ',';
            first = false;
            result += stringifyJson(element);
        }
        return result + "]";
    }
    std::string result = "{";
    bool first = true;
    for (const auto& entry : value.object()) {
        if (!first) result += ',';
        first = false;
        result += jsonQuote(entry.first) + ':' + stringifyJson(entry.second);
    }
    return result + "}";
}

static std::string jsString(const Json& value) {
    if (value.isNull()) return "null";
    if (value.isBool()) return value.boolean() ? "true" : "false";
    if (value.isString()) return value.string();
    if (value.isNumber()) {
        if (std::isnan(value.number())) return "NaN";
        if (std::isinf(value.number())) return value.number() < 0 ? "-Infinity" : "Infinity";
        std::ostringstream out;
        out << std::setprecision(15) << value.number();
        return out.str();
    }
    if (value.isArray()) {
        std::string result;
        bool first = true;
        for (const auto& element : value.array()) {
            if (!first) result += ',';
            first = false;
            if (!element.isNull()) result += jsString(element);
        }
        return result;
    }
    return "[object Object]";
}

static bool jsTruthy(const Json& value) {
    if (value.isNull()) return false;
    if (value.isBool()) return value.boolean();
    if (value.isNumber()) return value.number() != 0 && !std::isnan(value.number());
    if (value.isString()) return !value.string().empty();
    return true;
}

static std::string trim(const std::string& value) {
    std::size_t begin = 0;
    std::size_t end = value.size();
    while (begin < end && std::isspace(static_cast<unsigned char>(value[begin]))) ++begin;
    while (end > begin && std::isspace(static_cast<unsigned char>(value[end - 1]))) --end;
    return value.substr(begin, end - begin);
}

static std::string lower(std::string value) {
    std::transform(value.begin(), value.end(), value.begin(),
        [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return value;
}

static bool usernameIsValid(const std::string& username) {
    if (username.empty() || username.size() > 24) return false;
    return std::all_of(username.begin(), username.end(), [](unsigned char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
               (c >= '0' && c <= '9') || c == '.' || c == '_';
    });
}

std::string normalizeUsername(const Json& raw) {
    std::string username = trim(jsString(jsTruthy(raw) ? raw : Json("")));
    std::size_t at = 0;
    while (at < username.size() && username[at] == '@') ++at;
    username.erase(0, at);
    if (!usernameIsValid(username)) {
        throw std::runtime_error(
            "Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores");
    }
    return username;
}

std::string normalizeUsername(const std::string& raw) {
    return normalizeUsername(Json(raw));
}

struct LoadState {
    bool overloaded;
    double loadPerCpu;
    double maximum;
};

static double jsNumber(const std::string& raw) {
    const std::string value = trim(raw);
    if (value.empty()) return 0.0;
    if (value == "Infinity" || value == "+Infinity") {
        return std::numeric_limits<double>::infinity();
    }
    if (value == "-Infinity") return -std::numeric_limits<double>::infinity();

    char* end = nullptr;
    const double number = std::strtod(value.c_str(), &end);
    if (end == value.c_str() || *end != '\0') return std::numeric_limits<double>::quiet_NaN();
    return number;
}

static unsigned int cpuCount() {
#if defined(__unix__) || defined(__APPLE__)
    const long count = sysconf(_SC_NPROCESSORS_ONLN);
    return static_cast<unsigned int>(std::max<long>(1, count));
#else
    return std::max(1u, std::thread::hardware_concurrency());
#endif
}

static bool getEnvironment(const char* name, std::string& value) {
    const char* found = std::getenv(name);
    if (!found) return false;
    value = found;
    return true;
}

LoadState loadState(const std::map<std::string, std::string>& env) {
    const unsigned int cpus = cpuCount();
    double observed;
    double maximum;

    auto testLoad = env.find("TIKTOK_TEST_LOAD_PER_CPU");
    if (testLoad != env.end()) {
        observed = jsNumber(testLoad->second);
    } else {
        double load[1] = {0.0};
#if defined(__unix__) || defined(__APPLE__)
        if (getloadavg(load, 1) != 1) load[0] = 0.0;
#endif
        observed = load[0] / cpus;
    }

    auto maxLoad = env.find("TIKTOK_MAX_LOAD_PER_CPU");
    maximum = maxLoad == env.end() ? 1.5 : jsNumber(maxLoad->second);

    if (!std::isfinite(observed) || !std::isfinite(maximum) || maximum <= 0) {
        throw std::runtime_error("Invalid TikTok load configuration");
    }
    return {observed > maximum, observed, maximum};
}

LoadState loadState() {
    std::map<std::string, std::string> env;
    std::string value;
    if (getEnvironment("TIKTOK_TEST_LOAD_PER_CPU", value))
        env["TIKTOK_TEST_LOAD_PER_CPU"] = value;
    if (getEnvironment("TIKTOK_MAX_LOAD_PER_CPU", value))
        env["TIKTOK_MAX_LOAD_PER_CPU"] = value;
    return loadState(env);
}

[[noreturn]] void enforceLoadLimit(const std::string& method) {
    const LoadState state = loadState();
    if (!state.overloaded) {
        std::exit(0);
    }

    std::ostringstream rounded;
    rounded << std::fixed << std::setprecision(3) << state.loadPerCpu;
    Json message(Json::Object{
        {"status", "overloaded"},
        {"method", method},
        {"loadPerCpu", std::stod(rounded.str())},
        {"maximum", state.maximum},
        {"message", "Host is overloaded; retry on another node or later"}
    });
    std::cerr << stringifyJson(message) << '\n';
    std::exit(75);
}

std::vector<std::string> liveHrefSelectors(const std::string& username) {
    const std::string href = "/@" + username + "/live";
    return {"a[href=\"" + href + "\"]", "a[href^=\"" + href + "?\"]"};
}

struct ParsedUrl {
    std::string protocol;
    std::string hostname;
    std::string pathname;
};

static bool parseUrl(const std::string& input, ParsedUrl& result) {
    if (input.empty()) return false;
    for (unsigned char c : input) {
        if (c <= 0x20 || c == 0x7f) return false;
    }

    std::string value = input;
    for (char& c : value) {
        if (c == '\\') c = '/';
    }

    const std::size_t colon = value.find(':');
    if (colon == std::string::npos || colon == 0) return false;
    for (std::size_t i = 0; i < colon; ++i) {
        const unsigned char c = value[i];
        if (!(std::isalpha(c) || (i > 0 && (std::isdigit(c) || c == '+' || c == '-' || c == '.'))))
            return false;
    }

    result.protocol = lower(value.substr(0, colon + 1));
    if (value.compare(colon + 1, 2, "//") != 0) return false;

    const std::size_t authorityStart = colon + 3;
    const std::size_t authorityEnd = value.find_first_of("/?#", authorityStart);
    std::string authority = value.substr(
        authorityStart,
        authorityEnd == std::string::npos ? std::string::npos : authorityEnd - authorityStart);
    if (authority.empty()) return false;

    const std::size_t at = authority.rfind('@');
    if (at != std::string::npos) authority.erase(0, at + 1);
    if (authority.empty()) return false;

    if (authority.front() == '[') {
        const std::size_t close = authority.find(']');
        if (close == std::string::npos) return false;
        result.hostname = lower(authority.substr(0, close + 1));
        if (close + 1 < authority.size() && authority[close + 1] != ':') return false;
    } else {
        const std::size_t port = authority.rfind(':');
        if (port != std::string::npos) {
            if (authority.find(':') != port) return false;
            const std::string portText = authority.substr(port + 1);
            if (!portText.empty() &&
                !std::all_of(portText.begin(), portText.end(),
                    [](unsigned char c) { return std::isdigit(c); })) return false;
            authority.erase(port);
        }
        result.hostname = lower(authority);
        if (result.hostname.empty()) return false;
    }

    if (authorityEnd == std::string::npos || value[authorityEnd] == '?' || value[authorityEnd] == '#') {
        result.pathname = "/";
    } else {
        const std::size_t pathEnd = value.find_first_of("?#", authorityEnd);
        result.pathname = value.substr(
            authorityEnd,
            pathEnd == std::string::npos ? std::string::npos : pathEnd - authorityEnd);
        if (result.pathname.empty()) result.pathname = "/";
    }
    return true;
}

bool isAllowedStreamUrl(const Json& value) {
    ParsedUrl url;
    if (!parseUrl(jsString(value), url)) return false;
    if (url.protocol != "https:" || lower(url.pathname).find(".flv") == std::string::npos)
        return false;

    static const std::regex hostPattern(
        R"((^|\.)tiktokcdn(?:-[a-z0-9-]+)?\.com$)", std::regex::ECMAScript);
    return std::regex_search(url.hostname, hostPattern);
}

bool isAllowedStreamUrl(const std::string& value) {
    return isAllowedStreamUrl(Json(value));
}

bool isSuccessfulStreamResponse(const Json& status, const Json& value) {
    if (!status.isNumber()) return false;
    const double code = status.number();
    return std::isfinite(code) && std::floor(code) == code &&
           code >= 200 && code < 300 && isAllowedStreamUrl(value);
}

bool isSuccessfulStreamResponse(int status, const std::string& value) {
    return status >= 200 && status < 300 && isAllowedStreamUrl(value);
}

std::optional<std::string> qualityKeyFromUrl(const Json& value) {
    ParsedUrl url;
    if (!parseUrl(jsString(value), url)) return std::nullopt;
    const std::string path = lower(url.pathname);
    static const std::regex pattern(R"(_(uhd_60|hd_60|origin|hd|sd|ld|ao)\.(flv|m3u8))");
    std::smatch match;
    if (!std::regex_search(path, match, pattern)) return std::nullopt;
    return match[1].str();
}

std::optional<std::string> qualityKeyFromUrl(const std::string& value) {
    return qualityKeyFromUrl(Json(value));
}

static const std::vector<std::string> FAILURE_STATUSES = {
    "offline", "restricted", "overloaded", "dependency_missing", "technical_error"
};

static bool isFailureStatus(const Json* status) {
    if (!status || !status->isString()) return false;
    return std::find(FAILURE_STATUSES.begin(), FAILURE_STATUSES.end(), status->string())
        != FAILURE_STATUSES.end();
}

Json normalizeExtractorResult(const Json& value, const std::string& method,
                              const std::string& username) {
    Json technicalError(Json::Object{
        {"success", false},
        {"status", "technical_error"},
        {"method", method},
        {"username", username},
        {"message", "invalid extractor result"}
    });

    if (!value.isObject()) return technicalError;

    const Json* success = value.get("success");
    const Json* status = value.get("status");
    if (success && success->isBool() && success->boolean()) {
        const Json* url = value.get("url");
        if (!status || !status->isString() || status->string() != "live" ||
            !url || !isAllowedStreamUrl(*url)) {
            return technicalError;
        }
        Json result = value;
        result.set("success", true);
        result.set("status", "live");
        return result;
    }

    if (!success || !success->isBool() || success->boolean()) return technicalError;

    Json result = value;
    result.set("success", false);
    result.set("status", isFailureStatus(status) ? *status : Json("technical_error"));

    const Json* inputMethod = value.get("method");
    result.set("method", inputMethod && inputMethod->isString() ? *inputMethod : Json(method));
    const Json* inputUsername = value.get("username");
    result.set("username", inputUsername && inputUsername->isString() ? *inputUsername : Json(username));

    result.erase("url");
    result.erase("streams");
    result.erase("allUrls");
    return result;
}

std::string classifyFinalFailure(const std::vector<Json>& results) {
    std::vector<std::string> statuses;
    for (const auto& result : results) {
        const Json* status = result.get("status");
        if (isFailureStatus(status)) statuses.push_back(status->string());
    }

    for (const char* status : {"overloaded", "restricted", "technical_error", "offline", "dependency_missing"}) {
        if (std::find(statuses.begin(), statuses.end(), status) != statuses.end()) return status;
    }
    return "technical_error";
}

int exitCodeForResult(const Json& result) {
    const Json* success = result.get("success");
    const Json* status = result.get("status");
    if (success && success->isBool() && success->boolean() &&
        status && status->isString() && status->string() == "live") return 0;
    if (status && status->isString() && status->string() == "overloaded") return 75;
    if (status && status->isString() &&
        (status->string() == "offline" || status->string() == "restricted")) return 1;
    return 2;
}

struct DirectLiveStateInput {
    std::string username;
    std::string currentPath;
    std::string title;
    std::string bodyText;
    bool successfulStreamResponse;
};

struct DirectLiveState {
    std::string status;
    std::string reason;
};

static std::string normalizeWhitespace(const std::string& value) {
    std::string result;
    bool pendingSpace = false;
    for (unsigned char c : value) {
        if (std::isspace(c)) {
            if (!result.empty()) pendingSpace = true;
        } else {
            if (pendingSpace) result.push_back(' ');
            pendingSpace = false;
            result.push_back(static_cast<char>(c));
        }
    }
    return result;
}

DirectLiveState classifyDirectLiveState(const DirectLiveStateInput& input) {
    const std::string expectedPath = "/@" + input.username + "/live";
    if (input.currentPath != expectedPath) {
        return {"offline", "target live page redirected"};
    }
    if (input.successfulStreamResponse) {
        return {"live", "successful TikTok CDN stream response"};
    }

    const std::string normalizedBody = lower(normalizeWhitespace(input.bodyText));
    const std::string normalizedTitle = lower(input.title);
    const std::string accountLiveTitle =
        "(@" + lower(input.username) + ") is live";
    const bool accountLive = normalizedTitle.find(accountLiveTitle) != std::string::npos;

    static const std::vector<std::string> endedMarkers = {
        "live has ended",
        "das live ist beendet",
        "live wurde beendet",
        "dieses live ist beendet",
        "stream has ended"
    };
    for (const auto& marker : endedMarkers) {
        if (normalizedBody.find(marker) != std::string::npos) {
            return {"offline", "target live page reports ended stream"};
        }
    }

    static const std::vector<std::string> restrictionMarkers = {
        "dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten",
        "melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen",
        "bei tiktok anmelden",
        "melde dich an für das volle live-erlebnis",
        "melde dich an für das vollständige erlebnis",
        "this live may contain content that could be uncomfortable",
        "log in to tiktok",
        "log in for the full live experience",
        "mature content",
        "age-restricted",
        "viewer discretion"
    };
    if (accountLive) {
        for (const auto& marker : restrictionMarkers) {
            if (normalizedBody.find(marker) != std::string::npos) {
                return {"restricted", "target live page requires authentication"};
            }
        }
        return {"restricted", "target is live but no accessible media response was available"};
    }
    return {"offline", "no account-specific live signal"};
}

bool forcedOffline(const std::string& method, const std::string& username) {
    std::string value;
    if (!getEnvironment("TIKTOK_TEST_OFFLINE", value) || value != "1") return false;

    Json message(Json::Object{
        {"success", false},
        {"status", "offline"},
        {"method", method},
        {"username", username},
        {"message", "forced offline test mode"}
    });
    std::cerr << stringifyJson(message) << '\n';
    return true;
}
