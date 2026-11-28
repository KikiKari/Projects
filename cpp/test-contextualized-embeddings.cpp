// abstraction-provenance: {"artifact_sha256": "9ad253eabb60cf012265264d6385888161f04037acd26694d42ff59fda04c5fc", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "cpp"}
// test-contextualized-embeddings.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <string>
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <filesystem>
#include <curl/curl.h>
#include <nlohmann/json.hpp>

using json = nlohmann::json;

// Callback function to write response data to file
size_t WriteCallback(void* contents, size_t size, size_t nmemb, std::ofstream* file) {
    size_t totalSize = size * nmemb;
    file->write(static_cast<char*>(contents), totalSize);
    return totalSize;
}

int main() {
    // Check for required environment variable
    const char* api_key = std::getenv("PERPLEXITY_API_KEY");
    if (!api_key) {
        std::cerr << "PERPLEXITY_API_KEY is required" << std::endl;
        return 1;
    }

    // Get temporary directory
    const char* tmpdir = std::getenv("TMPDIR");
    std::string out_path = tmpdir ? tmpdir : "/tmp";
    out_path += "/perplexity-contextualized-embeddings-test.json";

    // Create JSON payload
    json payload = {
        {"input", {{
            "OpenClaw can route web search through Perplexity.",
            "The Perplexity MCP server exposes search and reasoning tools.",
            "Contextualized embeddings improve document chunk retrieval."
        }}},
        {"model", "pplx-embed-context-v1-4b"}
    };

    std::string payload_str = payload.dump();

    // Initialize CURL
    CURL* curl = curl_easy_init();
    long http_code = 0;
    
    if (curl) {
        // Open output file
        std::ofstream outfile(out_path, std::ios::binary);
        if (!outfile.is_open()) {
            std::cerr << "Failed to open output file" << std::endl;
            curl_easy_cleanup(curl);
            return 1;
        }

        // Set headers
        struct curl_slist* headers = nullptr;
        headers = curl_slist_append(headers, "Content-Type: application/json");
        
        std::string auth_header = "Authorization: Bearer ";
        auth_header += api_key;
        headers = curl_slist_append(headers, auth_header.c_str());

        // Configure CURL
        curl_easy_setopt(curl, CURLOPT_URL, "https://api.perplexity.ai/v1/contextualizedembeddings");
        curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, payload_str.c_str());
        curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, payload_str.length());
        curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, WriteCallback);
        curl_easy_setopt(curl, CURLOPT_WRITEDATA, &outfile);
        curl_easy_setopt(curl, CURLOPT_FOLLOWLOCATION, 1L);

        // Perform request
        CURLcode res = curl_easy_perform(curl);
        
        // Get HTTP response code
        curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &http_code);
        
        // Cleanup
        outfile.close();
        curl_slist_free_all(headers);
        curl_easy_cleanup(curl);

        if (res != CURLE_OK) {
            std::cerr << "CURL request failed: " << curl_easy_strerror(res) << std::endl;
            return 1;
        }
    } else {
        std::cerr << "Failed to initialize CURL" << std::endl;
        return 1;
    }

    // Output HTTP status code
    std::cout << "contextualized_embeddings_http=" << http_code << std::endl;

    // Process and output JSON response
    try {
        std::ifstream infile(out_path);
        if (!infile.is_open()) {
            std::cerr << "Failed to open response file" << std::endl;
            return 1;
        }

        json response;
        infile >> response;
        infile.close();

        json result = {
            {"keys", json::array()},
            {"model", json(nullptr)},
            {"document_count", 0},
            {"first_chunk_count", 0},
            {"error", json(nullptr)}
        };

        // Extract keys
        for (auto& el : response.items()) {
            result["keys"].push_back(el.key());
        }

        // Extract model
        if (response.contains("model")) {
            result["model"] = response["model"];
        }

        // Extract document count
        if (response.contains("data")) {
            result["document_count"] = response["data"].size();
            
            // Extract first chunk count
            if (!response["data"].empty() && response["data"][0].contains("data")) {
                result["first_chunk_count"] = response["data"][0]["data"].size();
            }
        }

        // Extract error
        if (response.contains("error")) {
            result["error"] = response["error"];
        }

        std::cout << result.dump(2) << std::endl;
    } catch (const std::exception& e) {
        std::cerr << "Error processing JSON: " << e.what() << std::endl;
        return 1;
    }

    return 0;
}
