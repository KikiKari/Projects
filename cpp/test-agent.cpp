// abstraction-provenance: {"artifact_sha256": "65490748e669db891bf0f87e5b51b028f07424192cade47c9e14cae51a3b2d5f", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "cpp"}
// test-agent.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <cstdlib>
#include <cstdio>
#include <fstream>
#include <cmath>
#include <curl/curl.h>
#include <nlohmann/json.hpp>

using json = nlohmann::json;

int main(int argc, char* argv[]) {
    const char* api_key = std::getenv("PERPLEXITY_API_KEY");
    if (!api_key || std::string(api_key).empty()) {
        std::cerr << "PERPLEXITY_API_KEY is required" << std::endl;
        return 1;
    }

    std::string prompt = "Compare recent open-source LLMs in terms of performance, licensing, and practical use.";
    if (argc > 1 && argv[1][0] != '\0') {
        prompt = argv[1];
    }

    const char* tmpdir = std::getenv("TMPDIR");
    std::string out_path = (tmpdir ? std::string(tmpdir) : "/tmp") + "/perplexity-agent-test.json";

    json body_json;
    body_json["preset"] = "fast-search";
    body_json["input"] = prompt;
    std::string body = body_json.dump();

    CURL* curl = curl_easy_init();
    if (!curl) {
        std::cerr << "Failed to initialize curl" << std::endl;
        return 1;
    }

    FILE* fp = std::fopen(out_path.c_str(), "wb");
    if (!fp) {
        std::cerr << "Failed to open output file: " << out_path << std::endl;
        curl_easy_cleanup(curl);
        return 1;
    }

    struct curl_slist* headers = nullptr;
    std::string auth_header = "Authorization: Bearer " + std::string(api_key);
    headers = curl_slist_append(headers, auth_header.c_str());
    headers = curl_slist_append(headers, "Content-Type: application/json");

    curl_easy_setopt(curl, CURLOPT_URL, "https://api.perplexity.ai/v1/agent");
    curl_easy_setopt(curl, CURLOPT_POST, 1L);
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS, body.c_str());
    curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, static_cast<long>(body.size()));
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, fp);

    CURLcode res = curl_easy_perform(curl);
    long http_code = 0;
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &http_code);

    std::fclose(fp);
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    if (res != CURLE_OK) {
        std::cerr << "curl_easy_perform() failed: " << curl_easy_strerror(res) << std::endl;
        return 1;
    }

    std::cout << "agent_http=" << http_code << std::endl;

    std::ifstream in(out_path);
    if (!in) {
        std::cerr << "Failed to open output file for reading: " << out_path << std::endl;
        return 1;
    }

    json response;
    try {
        in >> response;
    } catch (const json::exception& e) {
        std::cerr << "Failed to parse JSON: " << e.what() << std::endl;
        return 1;
    }

    json summary;
    if (response.is_object()) {
        json keys = json::array();
        for (auto& el : response.items()) {
            keys.push_back(el.key());
        }
        summary["keys"] = keys;
        summary["id"] = response.contains("id") ? response["id"] : json(nullptr);
        summary["status"] = response.contains("status") ? response["status"] : json(nullptr);
        if (response.contains("output") && response["output"].is_array()) {
            summary["output_count"] = response["output"].size();
        } else {
            summary["output_count"] = 0;
        }
        summary["error"] = response.contains("error") ? response["error"] : json(nullptr);
    } else if (response.is_array()) {
        json keys = json::array();
        for (size_t i = 0; i < response.size(); ++i) {
            keys.push_back(i);
        }
        summary["keys"] = keys;
        summary["id"] = nullptr;
        summary["status"] = nullptr;
        summary["output_count"] = 0;
        summary["error"] = nullptr;
    } else {
        summary["keys"] = nullptr;
        summary["id"] = nullptr;
        summary["status"] = nullptr;
        summary["output_count"] = 0;
        summary["error"] = nullptr;
    }

    std::cout << summary.dump(2) << std::endl;

    return 0;
}
