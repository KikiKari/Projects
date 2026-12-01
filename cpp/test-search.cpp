// abstraction-provenance: {"artifact_sha256": "4b9a6ebf7811df033aea8d8a271347b8cb202eac9374801d7e817cecdd25eb0e", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "cpp"}
// test-search.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <sstream>
#include <curl/curl.h>
#include <nlohmann/json.hpp>

using json = nlohmann::json;

// Callback function to write response data into a string
size_t WriteCallback(void* contents, size_t size, size_t nmemb, std::string* response) {
    size_t totalSize = size * nmemb;
    response->append((char*)contents, totalSize);
    return totalSize;
}

int main(int argc, char* argv[]) {
    // Ensure PERPLEXITY_API_KEY is set
    const char* api_key = std::getenv("PERPLEXITY_API_KEY");
    if (!api_key) {
        std::cerr << "PERPLEXITY_API_KEY is required" << std::endl;
        return 1;
    }

    // Get query from command line argument or default value
    std::string query = (argc > 1) ? argv[1] : "Perplexity API Platform";

    // Get environment variables with defaults
    const char* max_results_str = std::getenv("PERPLEXITY_MAX_RESULTS");
    int max_results = max_results_str ? std::stoi(max_results_str) : 3;

    const char* max_tokens_per_page_str = std::getenv("PERPLEXITY_MAX_TOKENS_PER_PAGE");
    int max_tokens_per_page = max_tokens_per_page_str ? std::stoi(max_tokens_per_page_str) : 256;

    // Determine output file path
    const char* tmpdir = std::getenv("TMPDIR");
    std::string out_file = tmpdir ? std::string(tmpdir) + "/perplexity-search-test.json" : "/tmp/perplexity-search-test.json";

    // Build JSON payload
    json payload = {
        {"query", query},
        {"max_results", max_results},
        {"max_tokens_per_page", max_tokens_per_page}
    };

    // Initialize CURL
    CURL* curl = curl_easy_init();
    if (!curl) {
        std::cerr << "Failed to initialize CURL" << std::endl;
        return 1;
    }

    std::string response_data;
    long http_code = 0;

    // Set up CURL options
    curl_easy_setopt(curl, CURLOPT_URL, "https://api.perplexity.ai/search");
    curl_easy_setopt(curl, CURLOPT_POST, 1L);
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS, payload.dump().c_str());
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, WriteCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response_data);

    // Set headers
    struct curl_slist* headers = nullptr;
    std::string auth_header = "Authorization: Bearer " + std::string(api_key);
    headers = curl_slist_append(headers, auth_header.c_str());
    headers = curl_slist_append(headers, "Content-Type: application/json");
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);

    // Perform the request
    CURLcode res = curl_easy_perform(curl);
    if (res != CURLE_OK) {
        std::cerr << "CURL error: " << curl_easy_strerror(res) << std::endl;
        curl_slist_free_all(headers);
        curl_easy_cleanup(curl);
        return 1;
    }

    // Get HTTP response code
    curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &http_code);

    // Cleanup
    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);

    // Write response to file
    std::ofstream outFile(out_file);
    if (outFile.is_open()) {
        outFile << response_data;
        outFile.close();
    } else {
        std::cerr << "Failed to open output file: " << out_file << std::endl;
        return 1;
    }

    // Parse response and extract information
    json response_json;
    try {
        response_json = json::parse(response_data);
    } catch (const json::exception& e) {
        std::cerr << "JSON parse error: " << e.what() << std::endl;
        return 1;
    }

    // Extract keys
    json keys_array = json::array();
    for (auto& el : response_json.items()) {
        keys_array.push_back(el.key());
    }

    // Get results array (handle both 'results' and 'data' fields)
    json results_array = json::array();
    if (response_json.contains("results")) {
        results_array = response_json["results"];
    } else if (response_json.contains("data")) {
        results_array = response_json["data"];
    }

    // Get first result or null
    json first_result = nullptr;
    if (!results_array.empty()) {
        first_result = results_array[0];
    }

    // Output results
    std::cout << "search_http=" << http_code << std::endl;
    
    json output = {
        {"keys", keys_array},
        {"result_count", results_array.size()},
        {"first", first_result}
    };
    
    std::cout << output.dump(2) << std::endl;

    return 0;
}
