// abstraction-provenance: {"artifact_sha256": "29bbbd3b5da007c9fabc404e48edb327b9f14882c37da4c64bdbfd48be40c1e9", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "cpp"}
// tavily_search.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
// auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <curl/curl.h>
#include <nlohmann/json.hpp>

#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <optional>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

using json = nlohmann::json;

static size_t write_callback(char* data, size_t size, size_t count, void* user_data) {
    const size_t length = size * count;
    static_cast<std::string*>(user_data)->append(data, length);
    return length;
}

json search(
    const std::string& query,
    const std::string& api_key,
    const std::string& search_depth = "basic",
    const std::string& topic = "general",
    int max_results = 5,
    bool include_answer = true,
    bool include_raw_content = false,
    bool include_images = false,
    const std::optional<std::vector<std::string>>& include_domains = std::nullopt,
    const std::optional<std::vector<std::string>>& exclude_domains = std::nullopt
) {
    if (api_key.empty()) {
        return {
            {"error", "Tavily API key required. Get one at https://tavily.com"},
            {"setup_instructions", "Set TAVILY_API_KEY environment variable or pass --api-key"}
        };
    }

    try {
        json params = {
            {"query", query},
            {"search_depth", search_depth},
            {"topic", topic},
            {"max_results", max_results},
            {"include_answer", include_answer},
            {"include_raw_content", include_raw_content},
            {"include_images", include_images}
        };

        if (include_domains && !include_domains->empty()) {
            params["include_domains"] = *include_domains;
        }
        if (exclude_domains && !exclude_domains->empty()) {
            params["exclude_domains"] = *exclude_domains;
        }

        CURL* curl = curl_easy_init();
        if (!curl) {
            throw std::runtime_error("Failed to initialize HTTP client");
        }

        std::string response_body;
        const std::string request_body = params.dump();
        struct curl_slist* headers = nullptr;
        headers = curl_slist_append(headers, "Content-Type: application/json");
        headers = curl_slist_append(headers, "Accept: application/json");
        const std::string key_header = "X-API-Key: " + api_key;
        headers = curl_slist_append(headers, key_header.c_str());

        curl_easy_setopt(curl, CURLOPT_URL, "https://api.tavily.com/search");
        curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
        curl_easy_setopt(curl, CURLOPT_POST, 1L);
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, request_body.c_str());
        curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, static_cast<long>(request_body.size()));
        curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, write_callback);
        curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response_body);
        curl_easy_setopt(curl, CURLOPT_USERAGENT, "tavily-search-cpp/1.0");

        const CURLcode curl_result = curl_easy_perform(curl);
        long status_code = 0;
        curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &status_code);

        curl_slist_free_all(headers);
        curl_easy_cleanup(curl);

        if (curl_result != CURLE_OK) {
            throw std::runtime_error(curl_easy_strerror(curl_result));
        }
        if (status_code < 200 || status_code >= 300) {
            throw std::runtime_error(response_body.empty()
                ? "HTTP error " + std::to_string(status_code)
                : response_body);
        }

        const json response = json::parse(response_body);
        return {
            {"success", true},
            {"query", query},
            {"answer", response.value("answer", json(nullptr))},
            {"results", response.value("results", json::array())},
            {"images", response.value("images", json::array())},
            {"response_time", response.value("response_time", json(nullptr))},
            {"usage", response.value("usage", json::object())}
        };
    } catch (const std::exception& e) {
        return {
            {"error", e.what()},
            {"query", query}
        };
    }
}

static std::string display_value(const json& value) {
    if (value.is_null()) return "None";
    if (value.is_string()) return value.get<std::string>();
    if (value.is_boolean()) return value.get<bool>() ? "True" : "False";
    return value.dump();
}

static bool truthy(const json& value) {
    if (value.is_null()) return false;
    if (value.is_boolean()) return value.get<bool>();
    if (value.is_number()) return value != 0;
    if (value.is_string()) return !value.get<std::string>().empty();
    if (value.is_array() || value.is_object()) return !value.empty();
    return false;
}

static std::string usage_text(const char* program) {
    std::ostringstream out;
    out << "usage: " << program << " [--api-key API_KEY] [--depth {basic,advanced}] "
        << "[--topic {general,news}] [--max-results MAX_RESULTS] [--no-answer] "
        << "[--raw-content] [--images] [--include-domains INCLUDE_DOMAINS "
        << "[INCLUDE_DOMAINS ...]] [--exclude-domains EXCLUDE_DOMAINS "
        << "[EXCLUDE_DOMAINS ...]] [--json] query\n";
    return out.str();
}

static void print_help(const char* program) {
    std::cout
        << usage_text(program)
        << "\nTavily AI Search - Optimized search for LLMs\n\n"
        << "positional arguments:\n"
        << "  query                 Search query\n\n"
        << "options:\n"
        << "  -h, --help            show this help message and exit\n"
        << "  --api-key API_KEY     Tavily API key (or set TAVILY_API_KEY env var)\n"
        << "  --depth {basic,advanced}\n"
        << "                        Search depth: 'basic' (fast) or 'advanced' (comprehensive)\n"
        << "  --topic {general,news}\n"
        << "                        Search topic: 'general' or 'news' (current events)\n"
        << "  --max-results MAX_RESULTS\n"
        << "                        Maximum number of results (1-10)\n"
        << "  --no-answer           Exclude AI-generated answer summary\n"
        << "  --raw-content         Include raw HTML content of sources\n"
        << "  --images              Include relevant images in results\n"
        << "  --include-domains INCLUDE_DOMAINS [INCLUDE_DOMAINS ...]\n"
        << "                        List of domains to specifically include\n"
        << "  --exclude-domains EXCLUDE_DOMAINS [EXCLUDE_DOMAINS ...]\n"
        << "                        List of domains to exclude\n"
        << "  --json                Output raw JSON response\n\n"
        << "Examples:\n"
        << "  # Basic search\n"
        << "  " << program << " \"What is quantum computing?\"\n\n"
        << "  # Advanced search with more results\n"
        << "  " << program << " \"Climate change solutions\" --depth advanced --max-results 10\n\n"
        << "  # News-focused search\n"
        << "  " << program << " \"AI developments\" --topic news\n\n"
        << "  # Domain filtering\n"
        << "  " << program << " \"Python tutorials\" --include-domains python.org --exclude-domains w3schools.com\n\n"
        << "  # Include images in results\n"
        << "  " << program << " \"Eiffel Tower\" --images\n\n"
        << "Environment Variables:\n"
        << "  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)\n";
}

static int argument_error(const char* program, const std::string& message) {
    std::cerr << usage_text(program) << program << ": error: " << message << '\n';
    return 2;
}

int main(int argc, char* argv[]) {
    std::string query;
    std::string api_key;
    std::string depth = "basic";
    std::string topic = "general";
    int max_results = 5;
    bool no_answer = false;
    bool raw_content = false;
    bool images = false;
    bool raw_json = false;
    std::optional<std::vector<std::string>> include_domains;
    std::optional<std::vector<std::string>> exclude_domains;
    bool options_enabled = true;

    for (int i = 1; i < argc; ++i) {
        std::string arg = argv[i];

        if (options_enabled && arg == "--") {
            options_enabled = false;
            continue;
        }
        if (options_enabled && (arg == "-h" || arg == "--help")) {
            print_help(argv[0]);
            return 0;
        }
        if (options_enabled && arg.rfind("--", 0) == 0) {
            std::string option = arg;
            std::optional<std::string> inline_value;
            const auto equals = arg.find('=');
            if (equals != std::string::npos) {
                option = arg.substr(0, equals);
                inline_value = arg.substr(equals + 1);
            }

            auto get_value = [&](const std::string& name) -> std::optional<std::string> {
                if (inline_value) return inline_value;
                if (i + 1 >= argc || std::string(argv[i + 1]).rfind("-", 0) == 0) {
                    return std::nullopt;
                }
                return std::string(argv[++i]);
            };

            if (option == "--api-key") {
                auto value = get_value(option);
                if (!value) return argument_error(argv[0], "argument --api-key: expected one argument");
                api_key = *value;
            } else if (option == "--depth") {
                auto value = get_value(option);
                if (!value) return argument_error(argv[0], "argument --depth: expected one argument");
                if (*value != "basic" && *value != "advanced") {
                    return argument_error(argv[0], "argument --depth: invalid choice: '" + *value + "' (choose from 'basic', 'advanced')");
                }
                depth = *value;
            } else if (option == "--topic") {
                auto value = get_value(option);
                if (!value) return argument_error(argv[0], "argument --topic: expected one argument");
                if (*value != "general" && *value != "news") {
                    return argument_error(argv[0], "argument --topic: invalid choice: '" + *value + "' (choose from 'general', 'news')");
                }
                topic = *value;
            } else if (option == "--max-results") {
                auto value = get_value(option);
                if (!value) return argument_error(argv[0], "argument --max-results: expected one argument");
                try {
                    size_t consumed = 0;
                    max_results = std::stoi(*value, &consumed);
                    if (consumed != value->size()) throw std::invalid_argument("invalid integer");
                } catch (...) {
                    return argument_error(argv[0], "argument --max-results: invalid int value: '" + *value + "'");
                }
            } else if (option == "--no-answer" || option == "--raw-content" ||
                       option == "--images" || option == "--json") {
                if (inline_value) {
                    return argument_error(argv[0], "option " + option + " does not take a value");
                }
                if (option == "--no-answer") no_answer = true;
                else if (option == "--raw-content") raw_content = true;
                else if (option == "--images") images = true;
                else raw_json = true;
            } else if (option == "--include-domains" || option == "--exclude-domains") {
                if (inline_value) {
                    return argument_error(argv[0], "option " + option + " does not support an inline value");
                }
                std::vector<std::string> domains;
                while (i + 1 < argc && std::string(argv[i + 1]).rfind("-", 0) != 0) {
                    domains.emplace_back(argv[++i]);
                }
                if (domains.empty()) {
                    return argument_error(argv[0], "argument " + option + ": expected at least one argument");
                }
                if (option == "--include-domains") include_domains = std::move(domains);
                else exclude_domains = std::move(domains);
            } else {
                return argument_error(argv[0], "unrecognized arguments: " + arg);
            }
        } else {
            if (!query.empty()) {
                return argument_error(argv[0], "unrecognized arguments: " + arg);
            }
            query = std::move(arg);
        }
    }

    if (query.empty()) {
        return argument_error(argv[0], "the following arguments are required: query");
    }

    if (api_key.empty()) {
        const char* environment_key = std::getenv("TAVILY_API_KEY");
        if (environment_key) api_key = environment_key;
    }

    curl_global_init(CURL_GLOBAL_DEFAULT);
    const json result = search(
        query,
        api_key,
        depth,
        topic,
        max_results,
        !no_answer,
        raw_content,
        images,
        include_domains,
        exclude_domains
    );
    curl_global_cleanup();

    if (raw_json) {
        std::cout << result.dump(2) << '\n';
        return 0;
    }

    if (result.contains("error")) {
        std::cerr << "Error: " << display_value(result["error"]) << '\n';
        if (result.contains("install_command")) {
            std::cerr << "\nTo install: " << display_value(result["install_command"]) << '\n';
        }
        if (result.contains("setup_instructions")) {
            std::cerr << "\nSetup: " << display_value(result["setup_instructions"]) << '\n';
        }
        return 1;
    }

    std::cout << "Query: " << display_value(result.value("query", json(nullptr))) << '\n';

    const json response_time = result.value("response_time", json("N/A"));
    std::cout << "Response time: " << display_value(response_time) << "s\n";

    json credits = "N/A";
    if (result.contains("usage") && result["usage"].is_object()) {
        credits = result["usage"].value("credits", json("N/A"));
    }
    std::cout << "Credits used: " << display_value(credits) << "\n\n";

    const json answer = result.value("answer", json(nullptr));
    if (truthy(answer)) {
        std::cout << "=== AI ANSWER ===\n" << display_value(answer) << "\n\n";
    }

    const json results = result.value("results", json::array());
    if (truthy(results) && results.is_array()) {
        std::cout << "=== RESULTS ===\n";
        for (size_t i = 0; i < results.size(); ++i) {
            const json& item = results[i];
            const json title = item.is_object()
                ? item.value("title", json("No title"))
                : json("No title");
            const json url = item.is_object()
                ? item.value("url", json("N/A"))
                : json("N/A");

            std::cout << "\n" << (i + 1) << ". " << display_value(title) << '\n';
            std::cout << "   URL: " << display_value(url) << '\n';
            std::cout << "   Score: ";
            if (item.is_object() && item.contains("score") && item["score"].is_number()) {
                std::cout << std::fixed << std::setprecision(3) << item["score"].get<double>()
                          << std::defaultfloat;
            } else {
                std::cout << "N/A";
            }
            std::cout << '\n';

            if (item.is_object() && item.contains("content") && truthy(item["content"])) {
                std::string content = display_value(item["content"]);
                if (content.size() > 200) content = content.substr(0, 200) + "...";
                std::cout << "   " << content << '\n';
            }
        }
        std::cout << '\n';
    }

    const json image_list = result.value("images", json::array());
    if (truthy(image_list) && image_list.is_array()) {
        std::cout << "\n=== IMAGES (" << image_list.size() << ") ===\n";
        for (size_t i = 0; i < image_list.size() && i < 5; ++i) {
            std::cout << "   " << display_value(image_list[i]) << '\n';
        }
    }

    return 0;
}
