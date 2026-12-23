// abstraction-provenance: {"artifact_sha256": "75d4c6c12af3c4b9244c721efa936edae2430ca925a4ee8a78523f01709e6ceb", "source_sha256": "0de41fb59da23f15310f07878119b066efde625f75df499c4b9f106a89e06976", "target_language": "cpp"}
// sync-downloads.py — portiert nach cpp
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/sync-downloads.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <array>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
#include <cstdio>
#include <sys/wait.h>

namespace fs = std::filesystem;

class JsonReader {
public:
    explicit JsonReader(const std::string& text) : text_(text) {}

    std::string topLevelString(const std::string& wanted) {
        skipWhitespace();
        expect('{');
        skipWhitespace();

        if (consume('}')) {
            throw std::runtime_error("Missing JSON property: " + wanted);
        }

        while (true) {
            skipWhitespace();
            const std::string key = readString();
            skipWhitespace();
            expect(':');
            skipWhitespace();

            if (key == wanted) {
                if (position_ >= text_.size() || text_[position_] != '"') {
                    throw std::runtime_error("JSON property is not a string: " + wanted);
                }
                return readString();
            }

            skipValue();
            skipWhitespace();
            if (consume('}')) {
                break;
            }
            expect(',');
        }

        throw std::runtime_error("Missing JSON property: " + wanted);
    }

private:
    const std::string& text_;
    std::size_t position_ = 0;

    void skipWhitespace() {
        while (position_ < text_.size() &&
               (text_[position_] == ' ' || text_[position_] == '\t' ||
                text_[position_] == '\n' || text_[position_] == '\r')) {
            ++position_;
        }
    }

    bool consume(char c) {
        if (position_ < text_.size() && text_[position_] == c) {
            ++position_;
            return true;
        }
        return false;
    }

    void expect(char c) {
        if (!consume(c)) {
            throw std::runtime_error("Invalid JSON");
        }
    }

    static void appendUtf8(std::string& result, std::uint32_t cp) {
        if (cp <= 0x7f) {
            result.push_back(static_cast<char>(cp));
        } else if (cp <= 0x7ff) {
            result.push_back(static_cast<char>(0xc0 | (cp >> 6)));
            result.push_back(static_cast<char>(0x80 | (cp & 0x3f)));
        } else if (cp <= 0xffff) {
            result.push_back(static_cast<char>(0xe0 | (cp >> 12)));
            result.push_back(static_cast<char>(0x80 | ((cp >> 6) & 0x3f)));
            result.push_back(static_cast<char>(0x80 | (cp & 0x3f)));
        } else {
            result.push_back(static_cast<char>(0xf0 | (cp >> 18)));
            result.push_back(static_cast<char>(0x80 | ((cp >> 12) & 0x3f)));
            result.push_back(static_cast<char>(0x80 | ((cp >> 6) & 0x3f)));
            result.push_back(static_cast<char>(0x80 | (cp & 0x3f)));
        }
    }

    std::uint32_t readHex4() {
        if (position_ + 4 > text_.size()) {
            throw std::runtime_error("Invalid JSON escape");
        }
        std::uint32_t value = 0;
        for (int i = 0; i < 4; ++i) {
            const char c = text_[position_++];
            value <<= 4;
            if (c >= '0' && c <= '9') value |= static_cast<std::uint32_t>(c - '0');
            else if (c >= 'a' && c <= 'f') value |= static_cast<std::uint32_t>(c - 'a' + 10);
            else if (c >= 'A' && c <= 'F') value |= static_cast<std::uint32_t>(c - 'A' + 10);
            else throw std::runtime_error("Invalid JSON escape");
        }
        return value;
    }

    std::string readString() {
        expect('"');
        std::string result;

        while (position_ < text_.size()) {
            const unsigned char c = static_cast<unsigned char>(text_[position_++]);
            if (c == '"') {
                return result;
            }
            if (c < 0x20) {
                throw std::runtime_error("Invalid JSON string");
            }
            if (c != '\\') {
                result.push_back(static_cast<char>(c));
                continue;
            }

            if (position_ >= text_.size()) {
                throw std::runtime_error("Invalid JSON escape");
            }
            const char escape = text_[position_++];
            switch (escape) {
                case '"': result.push_back('"'); break;
                case '\\': result.push_back('\\'); break;
                case '/': result.push_back('/'); break;
                case 'b': result.push_back('\b'); break;
                case 'f': result.push_back('\f'); break;
                case 'n': result.push_back('\n'); break;
                case 'r': result.push_back('\r'); break;
                case 't': result.push_back('\t'); break;
                case 'u': {
                    std::uint32_t cp = readHex4();
                    if (cp >= 0xd800 && cp <= 0xdbff) {
                        if (position_ + 2 > text_.size() ||
                            text_[position_] != '\\' || text_[position_ + 1] != 'u') {
                            throw std::runtime_error("Invalid JSON surrogate pair");
                        }
                        position_ += 2;
                        const std::uint32_t low = readHex4();
                        if (low < 0xdc00 || low > 0xdfff) {
                            throw std::runtime_error("Invalid JSON surrogate pair");
                        }
                        cp = 0x10000 + ((cp - 0xd800) << 10) + (low - 0xdc00);
                    } else if (cp >= 0xdc00 && cp <= 0xdfff) {
                        throw std::runtime_error("Invalid JSON surrogate pair");
                    }
                    appendUtf8(result, cp);
                    break;
                }
                default:
                    throw std::runtime_error("Invalid JSON escape");
            }
        }

        throw std::runtime_error("Unterminated JSON string");
    }

    void skipValue() {
        skipWhitespace();
        if (position_ >= text_.size()) {
            throw std::runtime_error("Invalid JSON");
        }

        const char c = text_[position_];
        if (c == '"') {
            (void)readString();
        } else if (c == '{') {
            ++position_;
            skipWhitespace();
            if (consume('}')) return;
            while (true) {
                skipWhitespace();
                (void)readString();
                skipWhitespace();
                expect(':');
                skipValue();
                skipWhitespace();
                if (consume('}')) return;
                expect(',');
            }
        } else if (c == '[') {
            ++position_;
            skipWhitespace();
            if (consume(']')) return;
            while (true) {
                skipValue();
                skipWhitespace();
                if (consume(']')) return;
                expect(',');
            }
        } else {
            const std::size_t start = position_;
            while (position_ < text_.size() &&
                   text_[position_] != ',' && text_[position_] != '}' &&
                   text_[position_] != ']' && text_[position_] != ' ' &&
                   text_[position_] != '\t' && text_[position_] != '\n' &&
                   text_[position_] != '\r') {
                ++position_;
            }
            if (position_ == start) {
                throw std::runtime_error("Invalid JSON");
            }
        }
    }
};

static std::string shellQuote(const std::string& value) {
    std::string result = "'";
    for (char c : value) {
        if (c == '\'') result += "'\\''";
        else result.push_back(c);
    }
    result.push_back('\'');
    return result;
}

static int commandStatus(const std::string& command) {
    const int status = std::system(command.c_str());
    if (status == -1) return -1;
    if (WIFEXITED(status)) return WEXITSTATUS(status);
    return -1;
}

static std::string runAndCapture(const std::string& command) {
    FILE* pipe = popen(command.c_str(), "r");
    if (!pipe) {
        throw std::runtime_error("Could not run unzip");
    }

    std::string output;
    std::array<char, 8192> buffer{};
    while (true) {
        const std::size_t count = std::fread(buffer.data(), 1, buffer.size(), pipe);
        output.append(buffer.data(), count);
        if (count < buffer.size()) {
            if (std::ferror(pipe)) {
                pclose(pipe);
                throw std::runtime_error("Could not read unzip output");
            }
            break;
        }
    }

    const int status = pclose(pipe);
    if (status == -1 || !WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        throw std::runtime_error("Could not read manifest.json from ZIP");
    }
    return output;
}

static std::string readFile(const fs::path& path) {
    std::ifstream input(path, std::ios::binary);
    if (!input) {
        throw std::runtime_error("Could not read file: " + path.string());
    }
    return std::string(std::istreambuf_iterator<char>(input),
                       std::istreambuf_iterator<char>());
}

class Sha256 {
public:
    void update(const unsigned char* data, std::size_t length) {
        totalBytes_ += length;
        while (length > 0) {
            const std::size_t take = std::min(length, buffer_.size() - bufferSize_);
            std::copy(data, data + take, buffer_.begin() + bufferSize_);
            bufferSize_ += take;
            data += take;
            length -= take;

            if (bufferSize_ == buffer_.size()) {
                transform(buffer_.data());
                bufferSize_ = 0;
            }
        }
    }

    std::string finish() {
        const std::uint64_t bitLength = totalBytes_ * 8;
        buffer_[bufferSize_++] = 0x80;

        if (bufferSize_ > 56) {
            while (bufferSize_ < 64) buffer_[bufferSize_++] = 0;
            transform(buffer_.data());
            bufferSize_ = 0;
        }
        while (bufferSize_ < 56) buffer_[bufferSize_++] = 0;
        for (int i = 7; i >= 0; --i) {
            buffer_[bufferSize_++] = static_cast<unsigned char>(bitLength >> (i * 8));
        }
        transform(buffer_.data());

        static constexpr char digits[] = "0123456789abcdef";
        std::string result;
        result.reserve(64);
        for (std::uint32_t word : state_) {
            for (int shift = 28; shift >= 0; shift -= 4) {
                result.push_back(digits[(word >> shift) & 0xf]);
            }
        }
        return result;
    }

private:
    std::array<std::uint32_t, 8> state_ = {
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
        0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
    };
    std::array<unsigned char, 64> buffer_{};
    std::size_t bufferSize_ = 0;
    std::uint64_t totalBytes_ = 0;

    static std::uint32_t rotateRight(std::uint32_t value, unsigned int count) {
        return (value >> count) | (value << (32 - count));
    }

    void transform(const unsigned char* block) {
        static constexpr std::array<std::uint32_t, 64> constants = {
            0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
            0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
            0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
            0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
            0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
            0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
            0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
            0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2
        };

        std::array<std::uint32_t, 64> words{};
        for (int i = 0; i < 16; ++i) {
            const int offset = i * 4;
            words[i] = (static_cast<std::uint32_t>(block[offset]) << 24) |
                       (static_cast<std::uint32_t>(block[offset + 1]) << 16) |
                       (static_cast<std::uint32_t>(block[offset + 2]) << 8) |
                       static_cast<std::uint32_t>(block[offset + 3]);
        }
        for (int i = 16; i < 64; ++i) {
            const std::uint32_t s0 = rotateRight(words[i - 15], 7) ^
                                     rotateRight(words[i - 15], 18) ^
                                     (words[i - 15] >> 3);
            const std::uint32_t s1 = rotateRight(words[i - 2], 17) ^
                                     rotateRight(words[i - 2], 19) ^
                                     (words[i - 2] >> 10);
            words[i] = words[i - 16] + s0 + words[i - 7] + s1;
        }

        std::uint32_t a = state_[0], b = state_[1], c = state_[2], d = state_[3];
        std::uint32_t e = state_[4], f = state_[5], g = state_[6], h = state_[7];

        for (int i = 0; i < 64; ++i) {
            const std::uint32_t s1 = rotateRight(e, 6) ^ rotateRight(e, 11) ^ rotateRight(e, 25);
            const std::uint32_t choice = (e & f) ^ (~e & g);
            const std::uint32_t temp1 = h + s1 + choice + constants[i] + words[i];
            const std::uint32_t s0 = rotateRight(a, 2) ^ rotateRight(a, 13) ^ rotateRight(a, 22);
            const std::uint32_t majority = (a & b) ^ (a & c) ^ (b & c);
            const std::uint32_t temp2 = s0 + majority;

            h = g;
            g = f;
            f = e;
            e = d + temp1;
            d = c;
            c = b;
            b = a;
            a = temp1 + temp2;
        }

        state_[0] += a; state_[1] += b; state_[2] += c; state_[3] += d;
        state_[4] += e; state_[5] += f; state_[6] += g; state_[7] += h;
    }
};

static std::string sha256File(const fs::path& path) {
    std::ifstream input(path, std::ios::binary);
    if (!input) {
        throw std::runtime_error("Could not read file: " + path.string());
    }

    Sha256 hash;
    std::array<unsigned char, 65536> buffer{};
    while (input) {
        input.read(reinterpret_cast<char*>(buffer.data()), buffer.size());
        const std::streamsize count = input.gcount();
        if (count > 0) {
            hash.update(buffer.data(), static_cast<std::size_t>(count));
        }
    }
    if (!input.eof()) {
        throw std::runtime_error("Could not read file: " + path.string());
    }
    return hash.finish();
}

static std::string jsonQuote(const std::string& value) {
    std::string result = "\"";
    for (unsigned char c : value) {
        switch (c) {
            case '"': result += "\\\""; break;
            case '\\': result += "\\\\"; break;
            case '\b': result += "\\b"; break;
            case '\f': result += "\\f"; break;
            case '\n': result += "\\n"; break;
            case '\r': result += "\\r"; break;
            case '\t': result += "\\t"; break;
            default:
                if (c < 0x20) {
                    static constexpr char hex[] = "0123456789abcdef";
                    result += "\\u00";
                    result.push_back(hex[c >> 4]);
                    result.push_back(hex[c & 0xf]);
                } else {
                    result.push_back(static_cast<char>(c));
                }
        }
    }
    result.push_back('"');
    return result;
}

static void writeFile(const fs::path& path, const std::string& contents) {
    std::ofstream output(path, std::ios::binary);
    if (!output) {
        throw std::runtime_error("Could not write file: " + path.string());
    }
    output.write(contents.data(), static_cast<std::streamsize>(contents.size()));
    if (!output) {
        throw std::runtime_error("Could not write file: " + path.string());
    }
}

int main(int argc, char* argv[]) {
    try {
        fs::path fromDir;
        bool hasFromDir = false;

        for (int i = 1; i < argc; ++i) {
            const std::string argument = argv[i];
            if (argument == "--from-dir") {
                if (i + 1 >= argc) {
                    throw std::runtime_error("argument --from-dir: expected one argument");
                }
                fromDir = argv[++i];
                hasFromDir = true;
            } else {
                throw std::runtime_error("unrecognized argument: " + argument);
            }
        }

        if (!hasFromDir) {
            throw std::runtime_error("the following arguments are required: --from-dir");
        }

        fromDir = fs::absolute(fromDir);
        const fs::path sourcePath = fs::absolute(fs::path(__FILE__));
        const fs::path site = sourcePath.parent_path().parent_path();

        const std::string version = JsonReader(readFile(
            site.parent_path() / "plugin-source" / "browser-extension" / "manifest.json"
        )).topLevelString("version");

        const std::array<std::pair<std::string, std::string>, 5> kinds = {{
            {"extension", ""},
            {"plugin", ""},
            {"service", ""},
            {"android", "-source"},
            {"ios", "-source"}
        }};

        std::vector<std::string> names;
        for (const auto& kind : kinds) {
            names.push_back("tiktok-live-companion-" + kind.first + "-" +
                            version + kind.second + ".zip");
        }

        const std::string apkName = "tiktok-live-companion-android-" + version + ".apk";
        if (fs::is_regular_file(fromDir / apkName)) {
            names.push_back(apkName);
        }

        for (const std::string& name : names) {
            const fs::path source = fromDir / name;
            const std::string quotedSource = shellQuote(source.string());
            if (commandStatus("unzip -tqq " + quotedSource + " >/dev/null 2>&1") != 0) {
                throw std::runtime_error("Corrupt ZIP: " + name);
            }

            if (name.find("extension") != std::string::npos) {
                const std::string manifest = runAndCapture(
                    "unzip -p " + quotedSource + " 'manifest.json' 2>/dev/null"
                );
                if (JsonReader(manifest).topLevelString("version") != version) {
                    throw std::runtime_error("Manifest version mismatch");
                }
            }
        }

        const fs::path downloads = site / "public" / "downloads";
        for (const std::string& name : names) {
            const fs::path source = fromDir / name;
            const fs::path destination = downloads / name;
            fs::copy_file(source, destination, fs::copy_options::overwrite_existing);
            fs::permissions(destination, fs::status(source).permissions());
            fs::last_write_time(destination, fs::last_write_time(source));
        }

        std::string hashes;
        for (const std::string& name : names) {
            hashes += sha256File(downloads / name) + "  " + name + "\n";
        }

        writeFile(downloads / ("tiktok-live-companion-" + version + "-SHA256.txt"), hashes);
        writeFile(site / "src" / "download-checksums.ts",
                  "// Generated by site/scripts/sync-downloads.py; do not edit by hand.\n"
                  "export const downloadChecksums = " + jsonQuote(hashes) + ";\n");

        std::cout << hashes;
        return 0;
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
