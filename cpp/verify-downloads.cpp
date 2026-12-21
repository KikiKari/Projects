// abstraction-provenance: {"artifact_sha256": "44d9f6452982636e600485b48158349bd25b43e70c32789bc1b38a09623f4e66", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "cpp"}
// verify-downloads.py — portiert nach cpp
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <archive.h>
#include <archive_entry.h>
#include <curl/curl.h>
#include <openssl/sha.h>

#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <optional>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

struct ArtifactResult {
    std::string name;
    std::string sha256;
    std::size_t bytes;
};

std::string readFile(const std::filesystem::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file) {
        throw std::runtime_error("Unable to read file: " + path.string());
    }
    return std::string(std::istreambuf_iterator<char>(file),
                       std::istreambuf_iterator<char>());
}

std::string sha256Hex(const std::string& data) {
    unsigned char digest[SHA256_DIGEST_LENGTH];
    SHA256(reinterpret_cast<const unsigned char*>(data.data()), data.size(), digest);

    std::ostringstream output;
    output << std::hex << std::setfill('0');
    for (unsigned char byte : digest) {
        output << std::setw(2) << static_cast<unsigned int>(byte);
    }
    return output.str();
}

std::size_t appendResponse(char* data, std::size_t size, std::size_t count,
                           void* userData) {
    const std::size_t length = size * count;
    static_cast<std::string*>(userData)->append(data, length);
    return length;
}

std::string download(const std::string& url) {
    CURL* curl = curl_easy_init();
    if (!curl) {
        throw std::runtime_error("Unable to initialize HTTP client");
    }

    std::string response;
    curl_easy_setopt(curl, CURLOPT_URL, url.c_str());
    curl_easy_setopt(curl, CURLOPT_FOLLOWLOCATION, 1L);
    curl_easy_setopt(curl, CURLOPT_FAILONERROR, 1L);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 30L);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, appendResponse);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response);

    const CURLcode status = curl_easy_perform(curl);
    const std::string error = status == CURLE_OK ? "" : curl_easy_strerror(status);
    curl_easy_cleanup(curl);

    if (status != CURLE_OK) {
        throw std::runtime_error("HTTP download failed: " + error);
    }
    return response;
}

std::string encodeUtf8(std::uint32_t codepoint) {
    std::string result;
    if (codepoint <= 0x7f) {
        result.push_back(static_cast<char>(codepoint));
    } else if (codepoint <= 0x7ff) {
        result.push_back(static_cast<char>(0xc0 | (codepoint >> 6)));
        result.push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
    } else if (codepoint <= 0xffff) {
        result.push_back(static_cast<char>(0xe0 | (codepoint >> 12)));
        result.push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3f)));
        result.push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
    } else {
        result.push_back(static_cast<char>(0xf0 | (codepoint >> 18)));
        result.push_back(static_cast<char>(0x80 | ((codepoint >> 12) & 0x3f)));
        result.push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3f)));
        result.push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
    }
    return result;
}

class JsonParser {
public:
    explicit JsonParser(const std::string& input) : input_(input) {}

    std::optional<std::string> manifestVersion() {
        skipWhitespace();
        if (!consume('{')) {
            fail();
        }

        std::optional<std::string> version;
        skipWhitespace();
        if (consume('}')) {
            finish();
            return version;
        }

        while (true) {
            skipWhitespace();
            const std::string key = parseString();
            skipWhitespace();
            require(':');
            skipWhitespace();

            if (key == "version") {
                if (peek() == '"') {
                    version = parseString();
                } else {
                    skipValue();
                    version.reset();
                }
            } else {
                skipValue();
            }

            skipWhitespace();
            if (consume('}')) {
                break;
            }
            require(',');
        }

        finish();
        return version;
    }

private:
    const std::string& input_;
    std::size_t position_ = 0;

    char peek() const {
        return position_ < input_.size() ? input_[position_] : '\0';
    }

    void skipWhitespace() {
        while (peek() == ' ' || peek() == '\t' || peek() == '\n' || peek() == '\r') {
            ++position_;
        }
    }

    bool consume(char expected) {
        if (peek() == expected) {
            ++position_;
            return true;
        }
        return false;
    }

    void require(char expected) {
        if (!consume(expected)) {
            fail();
        }
    }

    [[noreturn]] void fail() const {
        throw std::runtime_error("Invalid JSON manifest");
    }

    void finish() {
        skipWhitespace();
        if (position_ != input_.size()) {
            fail();
        }
    }

    unsigned int parseHexQuad() {
        unsigned int value = 0;
        for (int i = 0; i < 4; ++i) {
            const char c = peek();
            ++position_;
            value <<= 4;
            if (c >= '0' && c <= '9') {
                value |= static_cast<unsigned int>(c - '0');
            } else if (c >= 'a' && c <= 'f') {
                value |= static_cast<unsigned int>(c - 'a' + 10);
            } else if (c >= 'A' && c <= 'F') {
                value |= static_cast<unsigned int>(c - 'A' + 10);
            } else {
                fail();
            }
        }
        return value;
    }

    std::string parseString() {
        require('"');
        std::string result;

        while (true) {
            if (position_ >= input_.size()) {
                fail();
            }
            const unsigned char c = static_cast<unsigned char>(input_[position_++]);
            if (c == '"') {
                return result;
            }
            if (c < 0x20) {
                fail();
            }
            if (c != '\\') {
                result.push_back(static_cast<char>(c));
                continue;
            }

            if (position_ >= input_.size()) {
                fail();
            }
            const char escaped = input_[position_++];
            switch (escaped) {
                case '"': result.push_back('"'); break;
                case '\\': result.push_back('\\'); break;
                case '/': result.push_back('/'); break;
                case 'b': result.push_back('\b'); break;
                case 'f': result.push_back('\f'); break;
                case 'n': result.push_back('\n'); break;
                case 'r': result.push_back('\r'); break;
                case 't': result.push_back('\t'); break;
                case 'u': {
                    std::uint32_t codepoint = parseHexQuad();
                    if (codepoint >= 0xd800 && codepoint <= 0xdbff) {
                        if (position_ + 2 > input_.size() ||
                            input_[position_] != '\\' ||
                            input_[position_ + 1] != 'u') {
                            fail();
                        }
                        position_ += 2;
                        const std::uint32_t low = parseHexQuad();
                        if (low < 0xdc00 || low > 0xdfff) {
                            fail();
                        }
                        codepoint = 0x10000 + ((codepoint - 0xd800) << 10) +
                                    (low - 0xdc00);
                    } else if (codepoint >= 0xdc00 && codepoint <= 0xdfff) {
                        fail();
                    }
                    result += encodeUtf8(codepoint);
                    break;
                }
                default:
                    fail();
            }
        }
    }

    void skipNumber() {
        consume('-');
        if (consume('0')) {
            if (peek() >= '0' && peek() <= '9') {
                fail();
            }
        } else {
            if (peek() < '1' || peek() > '9') {
                fail();
            }
            while (peek() >= '0' && peek() <= '9') {
                ++position_;
            }
        }

        if (consume('.')) {
            if (peek() < '0' || peek() > '9') {
                fail();
            }
            while (peek() >= '0' && peek() <= '9') {
                ++position_;
            }
        }

        if (consume('e') || consume('E')) {
            if (!consume('+')) {
                consume('-');
            }
            if (peek() < '0' || peek() > '9') {
                fail();
            }
            while (peek() >= '0' && peek() <= '9') {
                ++position_;
            }
        }
    }

    void skipValue() {
        skipWhitespace();
        if (peek() == '"') {
            parseString();
        } else if (peek() == '{') {
            ++position_;
            skipWhitespace();
            if (consume('}')) {
                return;
            }
            while (true) {
                skipWhitespace();
                parseString();
                skipWhitespace();
                require(':');
                skipValue();
                skipWhitespace();
                if (consume('}')) {
                    return;
                }
                require(',');
            }
        } else if (peek() == '[') {
            ++position_;
            skipWhitespace();
            if (consume(']')) {
                return;
            }
            while (true) {
                skipValue();
                skipWhitespace();
                if (consume(']')) {
                    return;
                }
                require(',');
            }
        } else if (peek() == 't') {
            require('t'); require('r'); require('u'); require('e');
        } else if (peek() == 'f') {
            require('f'); require('a'); require('l'); require('s'); require('e');
        } else if (peek() == 'n') {
            require('n'); require('u'); require('l'); require('l');
        } else {
            skipNumber();
        }
    }
};

std::map<std::string, std::string> readZipEntries(const std::string& data) {
    struct archive* zip = archive_read_new();
    if (!zip) {
        throw std::runtime_error("Unable to initialize ZIP reader");
    }

    archive_read_support_format_zip(zip);
    archive_read_support_filter_all(zip);

    if (archive_read_open_memory(zip, data.data(), data.size()) != ARCHIVE_OK) {
        const std::string error = archive_error_string(zip)
                                      ? archive_error_string(zip)
                                      : "Unable to open ZIP archive";
        archive_read_free(zip);
        throw std::runtime_error(error);
    }

    std::map<std::string, std::string> entries;
    struct archive_entry* entry = nullptr;
    int status;

    while ((status = archive_read_next_header(zip, &entry)) == ARCHIVE_OK) {
        const char* rawName = archive_entry_pathname(entry);
        const std::string name = rawName ? rawName : "";
        std::string contents;
        char buffer[16384];

        while (true) {
            const la_ssize_t amount = archive_read_data(zip, buffer, sizeof(buffer));
            if (amount == 0) {
                break;
            }
            if (amount < 0) {
                const std::string error = archive_error_string(zip)
                                              ? archive_error_string(zip)
                                              : "Corrupt archive";
                archive_read_free(zip);
                throw std::runtime_error(error);
            }
            contents.append(buffer, static_cast<std::size_t>(amount));
        }
        entries[name] = std::move(contents);
    }

    if (status != ARCHIVE_EOF) {
        const std::string error = archive_error_string(zip)
                                      ? archive_error_string(zip)
                                      : "Corrupt archive";
        archive_read_free(zip);
        throw std::runtime_error(error);
    }

    archive_read_free(zip);
    return entries;
}

std::string jsonString(const std::string& value) {
    static const char hex[] = "0123456789abcdef";
    std::string result = "\"";

    for (std::size_t i = 0; i < value.size();) {
        const unsigned char first = static_cast<unsigned char>(value[i]);
        std::uint32_t codepoint = first;
        std::size_t length = 1;

        if (first >= 0xc2 && first <= 0xdf && i + 1 < value.size()) {
            codepoint = ((first & 0x1f) << 6) |
                        (static_cast<unsigned char>(value[i + 1]) & 0x3f);
            length = 2;
        } else if (first >= 0xe0 && first <= 0xef && i + 2 < value.size()) {
            codepoint = ((first & 0x0f) << 12) |
                        ((static_cast<unsigned char>(value[i + 1]) & 0x3f) << 6) |
                        (static_cast<unsigned char>(value[i + 2]) & 0x3f);
            length = 3;
        } else if (first >= 0xf0 && first <= 0xf4 && i + 3 < value.size()) {
            codepoint = ((first & 0x07) << 18) |
                        ((static_cast<unsigned char>(value[i + 1]) & 0x3f) << 12) |
                        ((static_cast<unsigned char>(value[i + 2]) & 0x3f) << 6) |
                        (static_cast<unsigned char>(value[i + 3]) & 0x3f);
            length = 4;
        }

        if (length == 1 && first >= 0x80) {
            result += "\\ufffd";
            ++i;
            continue;
        }

        if (codepoint == '"') {
            result += "\\\"";
        } else if (codepoint == '\\') {
            result += "\\\\";
        } else if (codepoint == '\b') {
            result += "\\b";
        } else if (codepoint == '\f') {
            result += "\\f";
        } else if (codepoint == '\n') {
            result += "\\n";
        } else if (codepoint == '\r') {
            result += "\\r";
        } else if (codepoint == '\t') {
            result += "\\t";
        } else if (codepoint < 0x20) {
            result += "\\u00";
            result.push_back(hex[(codepoint >> 4) & 0xf]);
            result.push_back(hex[codepoint & 0xf]);
        } else if (codepoint <= 0x7f) {
            result.push_back(static_cast<char>(codepoint));
        } else if (codepoint <= 0xffff) {
            result += "\\u";
            for (int shift = 12; shift >= 0; shift -= 4) {
                result.push_back(hex[(codepoint >> shift) & 0xf]);
            }
        } else {
            codepoint -= 0x10000;
            const std::uint32_t high = 0xd800 + (codepoint >> 10);
            const std::uint32_t low = 0xdc00 + (codepoint & 0x3ff);
            result += "\\u";
            for (int shift = 12; shift >= 0; shift -= 4) {
                result.push_back(hex[(high >> shift) & 0xf]);
            }
            result += "\\u";
            for (int shift = 12; shift >= 0; shift -= 4) {
                result.push_back(hex[(low >> shift) & 0xf]);
            }
        }
        i += length;
    }

    result.push_back('"');
    return result;
}

std::string formatArtifacts(const std::vector<ArtifactResult>& artifacts) {
    std::ostringstream output;
    output << "[";
    for (std::size_t i = 0; i < artifacts.size(); ++i) {
        if (i != 0) {
            output << ",";
        }
        output << "\n  {\n"
               << "    \"name\": " << jsonString(artifacts[i].name) << ",\n"
               << "    \"sha256\": " << jsonString(artifacts[i].sha256) << ",\n"
               << "    \"bytes\": " << artifacts[i].bytes << ",\n"
               << "    \"verified\": true\n"
               << "  }";
    }
    if (!artifacts.empty()) {
        output << "\n";
    }
    output << "]";
    return output.str();
}

std::string trimTrailingSlashes(std::string value) {
    while (!value.empty() && value.back() == '/') {
        value.pop_back();
    }
    return value;
}

}  // namespace

int main(int argc, char* argv[]) {
    std::string baseUrl;
    std::filesystem::path reportPath;
    bool haveBaseUrl = false;
    bool haveReport = false;

    for (int i = 1; i < argc; ++i) {
        const std::string argument = argv[i];
        if (argument == "--base-url" || argument == "--report") {
            if (i + 1 >= argc) {
                std::cerr << "argument " << argument << ": expected one argument\n";
                return 2;
            }
            const std::string value = argv[++i];
            if (argument == "--base-url") {
                baseUrl = value;
                haveBaseUrl = true;
            } else {
                reportPath = value;
                haveReport = true;
            }
        } else if (argument.rfind("--base-url=", 0) == 0) {
            baseUrl = argument.substr(11);
            haveBaseUrl = true;
        } else if (argument.rfind("--report=", 0) == 0) {
            reportPath = argument.substr(9);
            haveReport = true;
        } else {
            std::cerr << "unrecognized arguments: " << argument << "\n";
            return 2;
        }
    }

    if (!haveBaseUrl) {
        std::cerr << "the following arguments are required: --base-url\n";
        return 2;
    }
    if (!haveReport) {
        std::cerr << "the following arguments are required: --report\n";
        return 2;
    }

    try {
        const std::filesystem::path sourcePath =
            std::filesystem::absolute(std::filesystem::path(__FILE__)).lexically_normal();
        const std::filesystem::path root =
            sourcePath.parent_path().parent_path();

        const std::filesystem::path downloads = root / "public/downloads";
        const std::string checksumText =
            readFile(downloads / "tiktok-live-companion-0.8.2-SHA256.txt");

        if (curl_global_init(CURL_GLOBAL_DEFAULT) != CURLE_OK) {
            throw std::runtime_error("Unable to initialize HTTP client");
        }

        std::vector<ArtifactResult> results;
        std::istringstream checksumStream(checksumText);
        std::string line;

        while (std::getline(checksumStream, line)) {
            if (!line.empty() && line.back() == '\r') {
                line.pop_back();
            }
            const std::size_t separator = line.find("  ");
            if (separator == std::string::npos) {
                curl_global_cleanup();
                throw std::runtime_error("Invalid checksum entry");
            }

            const std::string expected = line.substr(0, separator);
            const std::string name = line.substr(separator + 2);
            const std::string url =
                trimTrailingSlashes(baseUrl) + "/downloads/" + name;
            const std::string data = download(url);
            const std::string actual = sha256Hex(data);

            if (actual != expected || data != readFile(downloads / name)) {
                curl_global_cleanup();
                throw std::runtime_error("HTTP artifact mismatch: " + name);
            }

            const std::map<std::string, std::string> entries = readZipEntries(data);

            if (name.find("-extension-") != std::string::npos) {
                const auto manifest = entries.find("manifest.json");
                if (manifest == entries.end()) {
                    throw std::runtime_error("Wrong extension version");
                }

                const std::optional<std::string> version =
                    JsonParser(manifest->second).manifestVersion();
                if (!version || *version != "0.8.2") {
                    throw std::runtime_error("Wrong extension version");
                }

                const std::filesystem::path sourceDirectory =
                    root.parent_path() / "plugin-source/browser-extension";
                for (const std::string& source :
                     {"background.js", "content.js", "sidepanel.js", "sidepanel.html"}) {
                    const auto archived = entries.find(source);
                    if (archived == entries.end() ||
                        archived->second != readFile(sourceDirectory / source)) {
                        throw std::runtime_error("Extension source mismatch: " + source);
                    }
                }
            }

            results.push_back({name, actual, data.size()});
        }

        curl_global_cleanup();

        const std::string artifactsJson = formatArtifacts(results);
        std::ostringstream report;
        report << "{\n"
               << "  \"base_url\": " << jsonString(baseUrl) << ",\n"
               << "  \"artifacts\": ";

        std::istringstream artifactsLines(artifactsJson);
        std::string artifactLine;
        bool firstLine = true;
        while (std::getline(artifactsLines, artifactLine)) {
            if (!firstLine) {
                report << "\n";
            }
            report << "  " << artifactLine;
            firstLine = false;
        }
        report << "\n}";

        std::ofstream output(reportPath, std::ios::binary);
        if (!output) {
            throw std::runtime_error("Unable to write report: " + reportPath.string());
        }
        const std::string reportText = report.str();
        output.write(reportText.data(), static_cast<std::streamsize>(reportText.size()));
        if (!output) {
            throw std::runtime_error("Unable to write report: " + reportPath.string());
        }

        std::cout << artifactsJson << "\n";
    } catch (const std::exception& error) {
        curl_global_cleanup();
        std::cerr << error.what() << "\n";
        return 1;
    }

    return 0;
}
