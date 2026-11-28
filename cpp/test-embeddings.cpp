// abstraction-provenance: {"artifact_sha256": "fa424d6fe5ec15c64d566908cb022557c9ab895ffa0af2f3310f5b8797719cc0", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "cpp"}
// test-embeddings.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <vector>
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <curl/curl.h>
#include <nlohmann/json.hpp>

using json = nlohmann::json;

// Callback function to write response data to a string
size_t WriteCallback(void* contents, size_t size, size_t nmemb, std::string* response) {
    size_t totalSize = size * nmemb;
    response->append((char*)contents, totalSize);
    return totalSize;
}

int main() {
    // Check for required environment variable
    const char* api_key = std::getenv("PERPLEXITY_API_KEY");
    if (!api_key) {
        std::cerr << "PERPLEXITY_API_KEY is required" << std::endl;
        return 1;
    }

    // Determine temporary file path
    std::string tmpdir = "/tmp";
    if (const char* tmp_env = std::getenv("TMPDIR")) {
        tmpdir = std::string(tmp_env);
    }
    std::string out_file = tmpdir + "/perplexity-embeddings-test.json";

    // Prepare JSON payload
    json payload = {
        {"input", {
            "Scientists explore the universe driven by curiosity.",
            "Curiosity compels us to seek explanations, not just observations.",
            "Historical discoveries began with curious questions.",
            "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
            "Philosophy examines the nature of curiosity."
        }},
        {"model", "pplx-embed-v1-4b"}
    };

    // Initialize CURL
    CURL* curl = curl_easy_init();
    if (!curl) {
        std::cerr << "Failed to initialize CURL" << std::endl;
        return 1;
    }

    std::string response_data;
    long http_code = 0;

    // Set CURL options
    curl_easy_setopt(curl, CURLOPT_URL, "https://api.perplexity.ai/v1/embeddings");
    curl_easy_setopt(curl, CURLOPT_POST, 1L);
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS, payload.dump().c_str());
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, WriteCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response_data);
    
    // Set headers
    struct curl_slist* headers = nullptr;
    headers = curl_slist_append(headers, ("Authorization: Bearer " + std::string(api_key)).c_str());
    headers = curl_slist_append(headers, "Content-Type: application/json");
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);

    // Perform request
    CURLcode res = curl_easy_perform(curl);
    if (res != CURLE_OK) {
        std::cerr << "CURL request failed: " << curl_easy_strerror(res) << std::endl;
        curl_slist_free_all(headers);
        curl_easy_cleanup(curl);
        return 1;
    }

    // Get HTTP response code
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &http_code);
    std::cout << "embeddings_http=" << http_code << std::endl;

    // Save response to file
    std::ofstream file(out_file);
    if (file.is_open()) {
        file << response_data;
        file.close();
    }

    // Process and output JSON result
    try {
        json response_json = json::parse(response_data);
        
        json result = {
            {"keys", json::array()},
            {"model", response_json.contains("model") ? response_json["model"] : nullptr},
            {"item_count", response_json.contains("data") ? response_json["data"].size() : 0},
            {"first_dim", (response_json.contains("data") && 
                          response_json["data"].size() > 0 && 
                          response_json["data"][0].contains("embedding")) ? 
                          response_json["data"][0]["embedding"].size() : 0},
            {"error", response_json.contains("error") ? response_json["error"] : nullptr}
        };
        
        // Add keys to the keys array
        for (auto& el : response_json.items()) {
            result["keys"].push_back(el.key());
        }
        
        std::cout << result.dump() << std::endl;
    } catch (const std::exception& e) {
        std::cerr << "Error processing JSON: " << e.what() << std::endl;
        curl_slist_free_all(headers);
        curl_easy_cleanup(curl);
        return 1;
    }

    // Cleanup
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);
    return 0;
}
