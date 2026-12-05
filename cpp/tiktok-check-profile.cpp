// abstraction-provenance: {"artifact_sha256": "7dc3457d44e8a8dad06d5be051df69724474acb924bf065f6bff2bcb8211cebc", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "cpp"}
// tiktok-check-profile.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <curl/curl.h>
#include <iostream>
#include <string>
#include <regex>
#include <cstdlib>
#include <cmath>
#include <ctime>
#include <sstream>
#include <iomanip>
#include <fstream>
#include <unistd.h>

static size_t WriteCallback(void* contents, size_t size, size_t nmemb, void* userp) {
    ((std::string*)userp)->append((char*)contents, size * nmemb);
    return size * nmemb;
}

std::string iso8601_now() {
    std::time_t now = std::time(nullptr);
    std::tm tm_utc;
    gmtime_r(&now, &tm_utc);
    char buf[32];
    std::strftime(buf, sizeof(buf), "%Y-%m-%dT%H:%M:%S.000Z", &tm_utc);
    return std::string(buf);
}

void rejectBusyNode() {
    const char* env = std::getenv("TIKTOK_MAX_LOAD_PER_CPU");
    if (!env) return;
    double limit;
    try {
        limit = std::stod(env);
    } catch (...) {
        return;
    }
    if (!std::isfinite(limit) || limit <= 0) return;
    long cpuCount = sysconf(_SC_NPROCESSORS_ONLN);
    if (cpuCount < 1) cpuCount = 1;
    double loadavg[1];
    if (getloadavg(loadavg, 1) < 1) return;
    double normalizedLoad = loadavg[0] / (double)cpuCount;
    if (normalizedLoad > limit) {
        std::ostringstream oss;
        oss << "NODE_BUSY normalizedLoad=" << std::fixed << std::setprecision(2) << normalizedLoad << " limit=" << limit;
        std::cerr << oss.str() << std::endl;
        std::exit(75);
    }
}

std::string escape_json(const std::string& s) {
    std::string out;
    for (char c : s) {
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default: out += c;
        }
    }
    return out;
}

bool contains(const std::string& haystack, const std::string& needle) {
    return haystack.find(needle) != std::string::npos;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Usage: tiktok-check-profile <username>" << std::endl;
        return 1;
    }
    std::string rawUsername = argv[1];
    size_t pos = 0;
    while (pos < rawUsername.size() && rawUsername[pos] == '@') pos++;
    std::string username = rawUsername.substr(pos);
    if (username.empty()) {
        std::cerr << "Username must not be empty" << std::endl;
        return 1;
    }

    rejectBusyNode();

    CURL* curl = curl_easy_init();
    if (!curl) {
        std::cerr << "Failed to init curl" << std::endl;
        return 1;
    }

    std::string url = "https://www.tiktok.com/@" + username;
    std::string html;

    curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, WriteCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &html);
    curl_easy_setopt(curl, CURLOPT_FOLLOWLOCATION, 1L);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 30L);
    curl_easy_setopt(curl, CURLOPT_USERAGENT, "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36");
    curl_easy_setopt(curl, CURLOPT_ACCEPT_ENCODING, "");

    CURLcode res = curl_easy_perform(curl);
    long http_code = 0;
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &http_code);
    curl_easy_cleanup(curl);

    if (res != CURLE_OK) {
        std::ostringstream oss;
        oss << "{\n  \"error\": true,\n  \"message\": \"" << escape_json(curl_easy_strerror(res)) << "\",\n  \"timestamp\": \"" << iso8601_now() << "\"\n}";
        std::cerr << oss.str() << std::endl;
        return 1;
    }

    if (http_code != 200) {
        std::ostringstream oss;
        oss << "{\n  \"error\": true,\n  \"message\": \"HTTP " << http_code << "\",\n  \"timestamp\": \"" << iso8601_now() << "\"\n}";
        std::cerr << oss.str() << std::endl;
        return 1;
    }

    if (std::getenv("DEBUG") && std::string(std::getenv("DEBUG")) == "1") {
        std::ofstream out("/tmp/tiktok-" + username + ".html");
        out << html;
        out.close();
    }

    bool liveIconVisible = contains(html, "data-e2e=\"live-icon\"") || contains(html, "data-e2e='live-icon'");
    bool liveBadgeVisible = false;
    {
        std::regex re(">\\s*LIVE\\s*<", std::regex::icase);
        liveBadgeVisible = std::regex_search(html, re);
    }
    bool hasLiveBorder = false;
    {
        std::regex re("border(-color)?\\s*:\\s*[^;]*(255|red|fe2c55|#fe2c)", std::regex::icase);
        hasLiveBorder = std::regex_search(html, re);
        if (!hasLiveBorder) {
            std::regex re2("box-shadow\\s*:\\s*[^;]*(255|254)", std::regex::icase);
            hasLiveBorder = std::regex_search(html, re2);
        }
    }
    std::string liveLinkNeedle = "/@" + username + "/live";
    bool hasLiveLink = contains(html, liveLinkNeedle);
    bool liveIndicatorVisible = contains(html, "live-indicator") || contains(html, "LiveBadge");

    bool isLive = liveIconVisible || liveBadgeVisible || hasLiveBorder || hasLiveLink || liveIndicatorVisible;

    std::ostringstream oss;
    oss << "{\n";
    oss << "  \"username\": \"" << escape_json(username) << "\",\n";
    oss << "  \"isLive\": " << (isLive ? "true" : "false") << ",\n";
    oss << "  \"timestamp\": \"" << iso8601_now() << "\",\n";
    oss << "  \"indicators\": {\n";
    oss << "    \"liveIcon\": " << (liveIconVisible ? "true" : "false") << ",\n";
    oss << "    \"liveBadge\": " << (liveBadgeVisible ? "true" : "false") << ",\n";
    oss << "    \"liveBorder\": " << (hasLiveBorder ? "true" : "false") << ",\n";
    oss << "    \"liveLink\": " << (hasLiveLink ? "true" : "false") << ",\n";
    oss << "    \"liveIndicator\": " << (liveIndicatorVisible ? "true" : "false") << "\n";
    oss << "  }\n";
    oss << "}";
    std::cout << oss.str() << std::endl;

    return isLive ? 0 : 1;
}
