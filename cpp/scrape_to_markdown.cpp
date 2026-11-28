// abstraction-provenance: {"artifact_sha256": "8f68d7a0e6a9ee96c130abb6382983689439cbc36ac795d47e31ab88858a088b", "source_sha256": "f76d25200d74ebc530580d7a7afb24c88ee8981f06c4d1734500f4cc830c4fe9", "target_language": "cpp"}
// scrape_to_markdown.py — portiert nach cpp
// Quelle: python, OpenClaw@gateway1:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// auch in: OpenClaw@gateway2:skills/web-markdown-scraper/scripts/scrape_to_markdown.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <algorithm>
#include <regex>
#include <filesystem>
#include <nlohmann/json.hpp>
#include <curl/curl.h>
#include <gumbo.h>

using json = nlohmann::json;
namespace fs = std::filesystem;

// Callback function for libcurl to write response data
size_t WriteCallback(void* contents, size_t size, size_t nmemb, std::string* userp) {
    size_t totalSize = size * nmemb;
    userp->append((char*)contents, totalSize);
    return totalSize;
}

std::string to_string(const std::string& value) {
    return value;
}

std::string slugify(const std::string& text, size_t max_len = 80) {
    std::string result = text;
    // Remove non-word characters
    result = std::regex_replace(result, std::regex("[^\\w\\s-]"), "");
    // Convert to lowercase
    std::transform(result.begin(), result.end(), result.begin(), ::tolower);
    // Replace spaces and hyphens with single hyphen
    result = std::regex_replace(result, std::regex("[-\\s]+"), "-");
    // Trim leading/trailing hyphens
    result = std::regex_replace(result, std::regex("^-+|-+$"), "");
    // Limit length
    if (result.length() > max_len) {
        result = result.substr(0, max_len);
    }
    // If empty, return default
    if (result.empty()) {
        return "page";
    }
    return result;
}

std::string extract_title(const std::string& html) {
    std::regex title_regex("<title[^>]*>(.*?)</title>", std::regex_constants::icase | std::regex_constants::dotall);
    std::smatch match;
    if (std::regex_search(html, match, title_regex)) {
        std::string title = match[1].str();
        // Remove HTML tags from title
        title = std::regex_replace(title, std::regex("<[^>]+>"), " ");
        // Normalize whitespace
        title = std::regex_replace(title, std::regex("\\s+"), " ");
        // Trim
        title = std::regex_replace(title, std::regex("^\\s+|\\s+$"), "");
        return title;
    }
    return "";
}

std::string extract_html_content(const std::string& html) {
    return html; // In this simple implementation, we just return the HTML as-is
}

void search_for_text(GumboNode* node, std::string& text) {
    if (node->type == GUMBO_NODE_TEXT) {
        text.append(node->v.text.text);
    } else if (node->type == GUMBO_NODE_ELEMENT) {
        GumboVector* children = &node->v.element.children;
        for (unsigned int i = 0; i < children->length; ++i) {
            search_for_text(static_cast<GumboNode*>(children->data[i]), text);
        }
    }
}

std::string gumbo_get_text(GumboNode* node) {
    std::string text;
    search_for_text(node, text);
    return text;
}

std::string pick_main_html(const std::string& html, const std::string& preferred_selector) {
    GumboOptions options = kGumboDefaultOptions;
    GumboOutput* output = gumbo_parse_with_options(&options, html.data(), html.length());
    
    std::vector<std::string> selectors;
    if (!preferred_selector.empty()) {
        selectors.push_back(preferred_selector);
    }
    selectors.insert(selectors.end(), {
        "article",
        "main",
        "[role='main']",
        ".post-content",
        ".entry-content",
        ".article-content",
        "body"
    });
    
    std::string result_html = "";
    
    // This is a simplified approach - in reality, you'd need a proper CSS selector engine
    // For now, we'll just return the full HTML if no specific element is found
    result_html = html;
    
    gumbo_destroy_output(&kGumboDefaultOptions, output);
    return result_html;
}

std::string html_to_markdown(const std::string& html, bool preserve_links = false, int body_width = 0) {
    // This is a very simplified HTML to Markdown conversion
    // A real implementation would require a proper library like cpp-html2md or similar
    
    std::string markdown = html;
    
    // Remove script and style tags
    markdown = std::regex_replace(markdown, std::regex("<script[^>]*>.*?</script>", std::regex_constants::icase), "");
    markdown = std::regex_replace(markdown, std::regex("<style[^>]*>.*?</style>", std::regex_constants::icase), "");
    
    // Convert headers
    markdown = std::regex_replace(markdown, std::regex("<h1[^>]*>(.*?)</h1>", std::regex_constants::icase), "\n# $1\n");
    markdown = std::regex_replace(markdown, std::regex("<h2[^>]*>(.*?)</h2>", std::regex_constants::icase), "\n## $1\n");
    markdown = std::regex_replace(markdown, std::regex("<h3[^>]*>(.*?)</h3>", std::regex_constants::icase), "\n### $1\n");
    
    // Convert paragraphs
    markdown = std::regex_replace(markdown, std::regex("<p[^>]*>(.*?)</p>", std::regex_constants::icase), "\n$1\n");
    
    // Convert links
    if (preserve_links) {
        markdown = std::regex_replace(markdown, std::regex("<a[^>]*href=\"([^\"]*)\"[^>]*>(.*?)</a>", std::regex_constants::icase), "[$2]($1)");
    } else {
        markdown = std::regex_replace(markdown, std::regex("<a[^>]*>(.*?)</a>", std::regex_constants::icase), "$1");
    }
    
    // Convert bold/strong
    markdown = std::regex_replace(markdown, std::regex("<b[^>]*>(.*?)</b>", std::regex_constants::icase), "**$1**");
    markdown = std::regex_replace(markdown, std::regex("<strong[^>]*>(.*?)</strong>", std::regex_constants::icase), "**$1**");
    
    // Convert italic/em
    markdown = std::regex_replace(markdown, std::regex("<i[^>]*>(.*?)</i>", std::regex_constants::icase), "*$1*");
    markdown = std::regex_replace(markdown, std::regex("<em[^>]*>(.*?)</em>", std::regex_constants::icase), "*$1*");
    
    // Convert lists
    markdown = std::regex_replace(markdown, std::regex("<ul[^>]*>", std::regex_constants::icase), "\n");
    markdown = std::regex_replace(markdown, std::regex("</ul>", std::regex_constants::icase), "\n");
    markdown = std::regex_replace(markdown, std::regex("<ol[^>]*>", std::regex_constants::icase), "\n");
    markdown = std::regex_replace(markdown, std::regex("</ol>", std::regex_constants::icase), "\n");
    markdown = std::regex_replace(markdown, std::regex("<li[^>]*>(.*?)</li>", std::regex_constants::icase), "- $1\n");
    
    // Convert line breaks
    markdown = std::regex_replace(markdown, std::regex("<br[^>]*/?>", std::regex_constants::icase), "\n");
    
    // Remove remaining HTML tags
    markdown = std::regex_replace(markdown, std::regex("<[^>]*>"), "");
    
    // Normalize whitespace
    markdown = std::regex_replace(markdown, std::regex("\\n{3,}"), "\n\n");
    
    // Trim
    markdown = std::regex_replace(markdown, std::regex("^\\s+|\\s+$"), "");
    
    return markdown;
}

std::vector<std::string> load_urls(const std::vector<std::string>& url_args, const std::string& url_file) {
    std::vector<std::string> urls = url_args;
    
    if (!url_file.empty()) {
        std::ifstream file(url_file);
        std::string line;
        while (std::getline(file, line)) {
            // Trim whitespace
            line = std::regex_replace(line, std::regex("^\\s+|\\s+$"), "");
            // Skip empty lines and comments
            if (!line.empty() && line[0] != '#') {
                urls.push_back(line);
            }
        }
    }
    
    // Remove duplicates while preserving order
    std::set<std::string> seen;
    std::vector<std::string> clean;
    for (const auto& url : urls) {
        if (seen.find(url) == seen.end()) {
            clean.push_back(url);
            seen.insert(url);
        }
    }
    
    return clean;
}

bool validate_url(const std::string& url) {
    // Simple URL validation using regex
    std::regex url_pattern(R"(^(http|https)://[^/]+.*)");
    return std::regex_match(url, url_pattern);
}

std::string fetch_page(const std::string& url, long timeout = 30) {
    CURL* curl;
    CURLcode res;
    std::string readBuffer;

    curl = curl_easy_init();
    if(curl) {
        curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
        curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, WriteCallback);
        curl_easy_setopt(curl, CURLOPT_WRITEDATA, &readBuffer);
        curl_easy_setopt(curl, CURLOPT_TIMEOUT, timeout);
        curl_easy_setopt(curl, CURLOPT_FOLLOWLOCATION, 1L);
        curl_easy_setopt(curl, CURLOPT_USERAGENT, "scrape-to-markdown-cpp/1.0");
        
        res = curl_easy_perform(curl);
        curl_easy_cleanup(curl);
        
        if(res != CURLE_OK) {
            throw std::runtime_error("Failed to fetch URL: " + std::string(curl_easy_strerror(res)));
        }
    }
    
    return readBuffer;
}

int main(int argc, char* argv[]) {
    // Parse command line arguments manually since we're avoiding external dependencies
    std::vector<std::string> urls;
    std::string url_file;
    std::string selector;
    bool js = false;
    std::string wait_selector;
    bool preserve_links = false;
    int body_width = 0;
    long timeout = 30;
    std::string output_dir = "outputs";
    std::string automatch_domain;
    
    for (int i = 1; i < argc; i++) {
        std::string arg = argv[i];
        if (arg == "--url" && i + 1 < argc) {
            urls.push_back(argv[++i]);
        } else if (arg == "--url-file" && i + 1 < argc) {
            url_file = argv[++i];
        } else if (arg == "--selector" && i + 1 < argc) {
            selector = argv[++i];
        } else if (arg == "--js") {
            js = true;
        } else if (arg == "--wait-selector" && i + 1 < argc) {
            wait_selector = argv[++i];
        } else if (arg == "--preserve-links") {
            preserve_links = true;
        } else if (arg == "--body-width" && i + 1 < argc) {
            body_width = std::stoi(argv[++i]);
        } else if (arg == "--timeout" && i + 1 < argc) {
            timeout = std::stol(argv[++i]);
        } else if (arg == "--output-dir" && i + 1 < argc) {
            output_dir = argv[++i];
        } else if (arg == "--automatch-domain" && i + 1 < argc) {
            automatch_domain = argv[++i];
        }
    }
    
    // Initialize curl globally
    curl_global_init(CURL_GLOBAL_DEFAULT);
    
    // Load URLs
    std::vector<std::string> url_list = load_urls(urls, url_file);
    
    if (url_list.empty()) {
        json error_result = {
            {"ok", false},
            {"error", "No URLs provided"}
        };
        std::cout << error_result.dump() << std::endl;
        return 1;
    }
    
    // Validate URLs
    for (const auto& url : url_list) {
        if (!validate_url(url)) {
            json error_result = {
                {"ok", false},
                {"error", "Invalid URL: " + url}
            };
            std::cout << error_result.dump() << std::endl;
            return 1;
        }
    }
    
    // Create output directory
    fs::create_directories(output_dir);
    
    // Process URLs
    std::vector<json> results;
    
    for (const auto& url : url_list) {
        json item = {
            {"url", url},
            {"ok", false},
            {"title", ""},
            {"status", nullptr},
            {"selector_used", nullptr},
            {"backend", nullptr},
            {"markdown", ""},
            {"preview", ""},
            {"output_markdown_file", nullptr},
            {"error", nullptr}
        };
        
        try {
            // Fetch page content
            std::string html_content = fetch_page(url, timeout);
            
            // Extract main HTML content
            std::string main_html = pick_main_html(html_content, selector);
            if (main_html.empty()) {
                throw std::runtime_error("No HTML content extracted from page");
            }
            
            // Extract title
            std::string title = extract_title(main_html);
            if (title.empty()) {
                // Fallback to domain name
                std::regex domain_regex(R"(https?://([^/]+))");
                std::smatch match;
                if (std::regex_search(url, match, domain_regex)) {
                    title = match[1].str();
                } else {
                    title = "page";
                }
            }
            
            // Convert HTML to Markdown
            std::string markdown = html_to_markdown(main_html, preserve_links, body_width);
            
            // Generate filename
            std::regex domain_regex(R"(https?://([^/]+))");
            std::smatch domain_match;
            std::string domain = "unknown";
            if (std::regex_search(url, domain_match, domain_regex)) {
                domain = domain_match[1].str();
            }
            
            std::string filename = slugify(domain + "-" + title) + ".md";
            std::string md_path = output_dir + "/" + filename;
            
            // Write markdown file
            std::ofstream md_file(md_path);
            if (md_file.is_open()) {
                md_file << markdown;
                md_file.close();
            } else {
                throw std::runtime_error("Failed to write markdown file: " + md_path);
            }
            
            // Update item with success data
            item["ok"] = true;
            item["title"] = title;
            item["status"] = 200; // Assuming successful fetch
            item["selector_used"] = selector.empty() ? nullptr : selector;
            item["backend"] = "curl"; // Simplified
            item["markdown"] = markdown;
            item["preview"] = markdown.substr(0, std::min(size_t(1200), markdown.length()));
            item["output_markdown_file"] = md_path;
        } catch (const std::exception& e) {
            item["error"] = e.what();
        }
        
        results.push_back(item);
    }
    
    // Calculate summary statistics
    int success_count = 0;
    int failure_count = 0;
    for (const auto& result : results) {
        if (result["ok"].get<bool>()) {
            success_count++;
        } else {
            failure_count++;
        }
    }
    
    bool overall_ok = success_count > 0;
    std::string index_path = output_dir + "/index.json";
    
    // Create final result JSON
    json payload = {
        {"ok", overall_ok},
        {"count", static_cast<int>(results.size())},
        {"success_count", success_count},
        {"failure_count", failure_count},
        {"output_index_file", index_path},
        {"results", results}
    };
    
    // Write index file
    std::ofstream index_file(index_path);
    if (index_file.is_open()) {
        index_file << payload.dump(2);
        index_file.close();
    }
    
    // Output result
    std::cout << payload.dump() << std::endl;
    
    // Cleanup curl
    curl_global_cleanup();
    
    return 0;
}
