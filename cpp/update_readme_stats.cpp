// abstraction-provenance: {"artifact_sha256": "b49c9aea82245fafaecdf4566abadd3f2140983ffed67d036d23fc714195e424", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "cpp"}
// update_readme_stats.py — portiert nach cpp
// Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <sstream>
#include <regex>
#include <string>
#include <vector>
#include <map>
#include <stdexcept>
#include <cstdlib>
#include <curl/curl.h>
#include <nlohmann/json.hpp>

using json = nlohmann::json;

const std::string API_BASE = "https://clawhub.ai/api/v1";
const std::string TOKEN = std::getenv("CLAWHUB_TOKEN") ? std::string(std::getenv("CLAWHUB_TOKEN")) : "";

struct SkillInfo {
    int downloads;
    std::string version;
    std::string security;
};

struct SkillEntry {
    std::string name;
    std::string slug;
};

const std::vector<SkillEntry> SKILLS = {
    {"Cluster Gateway",           "cluster-gateway"},
    {"MCP Tool Utils",            "mcp-tool-utils"},
    {"Reports Creator",           "reports-creator"},
    {"Relay Node",                "relay-node"},
    {"JSON Utils",                "json-utils"},
    {"Log Collector",             "log-collector"},
    {"TikTok Live Monitor",       "tiktok-live-monitor"},
    {"Doc Scraper",               "doc-scraper"},
    {"Workspace Database Manager","workspace-database-manager"},
    {"Scripting Utils",           "scripting-utils"},
};

size_t write_callback(char* ptr, size_t size, size_t nmemb, std::string* data) {
    data->append(ptr, size * nmemb);
    return size * nmemb;
}

SkillInfo parse_skill(const json& data) {
    auto skill = data.value("skill", json::object());
    auto stats = skill.value("stats", json::object());
    auto latest_version = data.value("latestVersion", json::object());
    std::string version = latest_version.value("version", "1.0.0");
    auto mod = data.value("moderation", json::object());

    int downloads = stats.value("downloads", 0);

    std::string security;
    if (mod.is_null()) {
        security = "✅ Pass";
    } else if (mod.value("isMalwareBlocked", false)) {
        security = "🚫 Blocked";
    } else {
        security = "🔍 Review";
    }

    if (!version.empty() && version[0] != 'v') {
        version = "v" + version;
    }

    return {downloads, version, security};
}

SkillInfo fetch_skill(const std::string& slug) {
    std::string url = API_BASE + "/skills/" + slug;
    CURL* curl = curl_easy_init();
    if (!curl) {
        throw std::runtime_error("Failed to initialize CURL");
    }

    std::string response_data;
    struct curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, "Accept: application/json");
    if (!TOKEN.empty()) {
        std::string auth_header = "Authorization: Bearer " + TOKEN;
        headers = curl_slist_append(headers, auth_header.c_str());
    }

    curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, write_callback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response_data);
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 10L);

    CURLcode res = curl_easy_perform(curl);
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    if (res != CURLE_OK) {
        throw std::runtime_error("CURL error: " + std::string(curl_easy_strerror(res)));
    }

    try {
        json data = json::parse(response_data);
        return parse_skill(data);
    } catch (const json::parse_error& e) {
        throw std::runtime_error("JSON parse error: " + std::string(e.what()));
    }
}

int main() {
    std::map<std::string, SkillInfo> stats;
    int errors = 0;

    for (const auto& skill : SKILLS) {
        try {
            SkillInfo s = fetch_skill(skill.slug);
            stats[skill.slug] = s;
            std::cout << "  OK  " << skill.slug << ": " << s.downloads << " downloads, " 
                      << s.version << ", " << s.security << std::endl;
        } catch (const std::exception& exc) {
            std::cerr << "  ERR " << skill.slug << ": " << exc.what() << std::endl;
            errors++;
        }
    }

    if (stats.empty()) {
        std::cerr << "No data fetched — aborting." << std::endl;
        return 1;
    }

    std::ifstream readme_file("README.md");
    if (!readme_file.is_open()) {
        std::cerr << "Failed to open README.md" << std::endl;
        return 1;
    }

    std::stringstream buffer;
    buffer << readme_file.rdbuf();
    std::string content = buffer.str();
    readme_file.close();

    for (const auto& skill : SKILLS) {
        if (stats.find(skill.slug) == stats.end()) {
            continue;
        }

        int dl = stats[skill.slug].downloads;
        std::string escaped_name = std::regex_replace(skill.name, std::regex(R"([\^\$\.\*\+\?\{\}\(\)\[\]\\])"), R"(\$&)");
        std::regex pattern(R"((\|\s*\[?)" + escaped_name + R"(\]?[^|]*\|[^|]*\|)\s*\d+\s*(\|))", std::regex::icase);
        std::string replacement = R"(\1 )" + std::to_string(dl) + R"( \2)";
        std::string new_content = std::regex_replace(content, pattern, replacement);

        if (new_content != content) {
            content = new_content;
            std::cout << "  Updated: " << skill.name << " -> " << dl << std::endl;
        }
    }

    std::ofstream out_file("README.md");
    if (!out_file.is_open()) {
        std::cerr << "Failed to write README.md" << std::endl;
        return 1;
    }
    out_file << content;
    out_file.close();

    std::cout << "Done: " << stats.size() << " skills, " << errors << " errors." << std::endl;
    return 0;
}
