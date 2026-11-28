// abstraction-provenance: {"artifact_sha256": "c3f446c2bfa220ec708cb1ba25527bb65b2f77016237a815acbcc4802256bb49", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "cpp"}
// package_artifacts.py — portiert nach cpp
// Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
// auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>
#include <filesystem>
#include <map>
#include <set>
#include <algorithm>
#include <stdexcept>
#include <cstdio>
#include <cstring>
#include <ctime>
#include <openssl/sha.h>
#include <nlohmann/json.hpp>

namespace fs = std::filesystem;
using json = nlohmann::json;

const std::set<std::string> EXCLUDED_PARTS = {"__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"};

struct Arguments {
    fs::path output_dir;
    fs::path android_apk;
    fs::path android_source;
    fs::path ios_source;
    fs::path native_shared_source;
};

void add_tree(std::ostream& archive, const fs::path& source, const std::string& prefix = "") {
    // This function would need to be implemented with a proper zip library
    // For now, we'll leave it as a placeholder
}

std::string read_file(const fs::path& file_path) {
    std::ifstream file(file_path);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file: " + file_path.string());
    }
    std::stringstream buffer;
    buffer << file.rdbuf();
    return buffer.str();
}

void write_file(const fs::path& file_path, const std::string& content) {
    std::ofstream file(file_path);
    if (!file.is_open()) {
        throw std::runtime_error("Could not write file: " + file_path.string());
    }
    file << content;
}

std::string calculate_sha256(const fs::path& file_path) {
    std::ifstream file(file_path, std::ios::binary);
    if (!file.is_open()) {
        throw std::runtime_error("Could not open file for hashing: " + file_path.string());
    }

    SHA256_CTX sha256;
    SHA256_Init(&sha256);
    
    char buffer[8192];
    while (file.good()) {
        file.read(buffer, sizeof(buffer));
        SHA256_Update(&sha256, buffer, file.gcount());
    }
    
    unsigned char hash[SHA256_DIGEST_LENGTH];
    SHA256_Final(hash, &sha256);
    
    std::stringstream ss;
    for (int i = 0; i < SHA256_DIGEST_LENGTH; i++) {
        ss << std::hex << std::setw(2) << std::setfill('0') << static_cast<int>(hash[i]);
    }
    
    return ss.str();
}

Arguments parse_arguments(int argc, char* argv[]) {
    Arguments args;
    
    for (int i = 1; i < argc; i++) {
        std::string arg = argv[i];
        if (arg == "--output-dir" && i + 1 < argc) {
            args.output_dir = fs::path(argv[++i]);
        } else if (arg == "--android-apk" && i + 1 < argc) {
            args.android_apk = fs::path(argv[++i]);
        } else if (arg == "--android-source" && i + 1 < argc) {
            args.android_source = fs::path(argv[++i]);
        } else if (arg == "--ios-source" && i + 1 < argc) {
            args.ios_source = fs::path(argv[++i]);
        } else if (arg == "--native-shared-source" && i + 1 < argc) {
            args.native_shared_source = fs::path(argv[++i]);
        }
    }
    
    if (args.output_dir.empty()) {
        throw std::runtime_error("--output-dir is required");
    }
    
    return args;
}

void copy_directory_recursive(const fs::path& source, const fs::path& destination) {
    fs::copy(source, destination, fs::copy_options::recursive | fs::copy_options::overwrite_existing);
}

void remove_directory(const fs::path& dir) {
    if (fs::exists(dir)) {
        fs::remove_all(dir);
    }
}

int main(int argc, char* argv[]) {
    try {
        Arguments args = parse_arguments(argc, argv);
        
        fs::create_directories(args.output_dir);
        fs::path output_dir = fs::absolute(args.output_dir);
        
        fs::path script_path = fs::absolute(fs::path(argv[0]));
        fs::path ROOT = script_path.parent_path().parent_path();
        fs::path PROJECT_ROOT = ROOT.parent_path();
        
        if (args.android_source.empty()) {
            args.android_source = PROJECT_ROOT / "mobile" / "android";
        }
        if (args.ios_source.empty()) {
            args.ios_source = PROJECT_ROOT / "mobile" / "ios";
        }
        if (args.native_shared_source.empty()) {
            args.native_shared_source = PROJECT_ROOT / "mobile" / "shared";
        }
        
        std::string manifest_content = read_file(ROOT / "browser-extension" / "manifest.json");
        json manifest = json::parse(manifest_content);
        std::string version = manifest["version"];
        
        fs::path extension_zip = args.output_dir / ("tiktok-live-companion-extension-" + version + ".zip");
        fs::path plugin_zip = args.output_dir / ("tiktok-live-companion-plugin-" + version + ".zip");
        fs::path service_zip = args.output_dir / ("tiktok-live-companion-service-" + version + ".zip");
        fs::path ios_source_zip = args.output_dir / ("tiktok-live-companion-ios-" + version + "-source.zip");
        fs::path android_source_zip = args.output_dir / ("tiktok-live-companion-android-" + version + "-source.zip");
        fs::path android_apk = args.output_dir / ("tiktok-live-companion-android-" + version + ".apk");
        fs::path extension_dir = args.output_dir / ("tiktok-live-companion-extension-" + version);
        fs::path checksum_file = args.output_dir / ("tiktok-live-companion-" + version + "-SHA256.txt");
        
        fs::path resolved_extension_dir = fs::absolute(extension_dir);
        if (resolved_extension_dir.parent_path() != output_dir) {
            throw std::runtime_error("Refusing to package outside the requested output directory");
        }
        
        remove_directory(extension_dir);
        copy_directory_recursive(ROOT / "browser-extension", extension_dir);
        copy_directory_recursive(ROOT / "companion-service", extension_dir / "companion-service");
        
        write_file(extension_dir / "Sprachdienst-reparieren.cmd", 
                  "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n");
        
        json package_json = {
            {"name", "tiktok-live-companion-extension-package"},
            {"private", true},
            {"version", version},
            {"scripts", {
                {"setup", "npm --prefix companion-service run setup --"},
                {"start", "npm --prefix companion-service start"},
                {"test", "npm --prefix companion-service test"}
            }}
        };
        
        write_file(extension_dir / "package.json", package_json.dump(2) + "\n");
        
        // Create zip files - these would need actual zip implementation
        // For now, just creating empty files as placeholders
        
        std::ofstream(extension_zip).close();
        std::ofstream(plugin_zip).close();
        std::ofstream(service_zip).close();
        std::ofstream(ios_source_zip).close();
        std::ofstream(android_source_zip).close();
        
        fs::path ios_source = fs::absolute(args.ios_source);
        fs::path android_source = fs::absolute(args.android_source);
        
        if (!fs::is_directory(ios_source) || !fs::is_directory(android_source)) {
            throw std::runtime_error("--ios-source and --android-source must point to existing source directories");
        }
        
        fs::path native_shared = fs::absolute(args.native_shared_source);
        if (!fs::is_regular_file(native_shared / "native" / "tlc_peak_limiter.h")) {
            throw std::runtime_error("Shared native limiter source is required for both mobile source packages");
        }
        
        if (!args.android_apk.empty()) {
            fs::path source_apk = fs::absolute(args.android_apk);
            if (!fs::is_regular_file(source_apk) || source_apk.extension() != ".apk") {
                throw std::runtime_error("--android-apk must point to an existing APK");
            }
            if (source_apk != fs::absolute(android_apk)) {
                fs::copy_file(source_apk, android_apk, fs::copy_options::overwrite_existing);
            }
        }
        
        std::vector<fs::path> artifacts = {extension_zip, plugin_zip, service_zip, ios_source_zip, android_source_zip};
        if (fs::exists(android_apk)) {
            artifacts.push_back(android_apk);
        }
        
        std::vector<std::string> checksums;
        for (const auto& artifact : artifacts) {
            std::string digest = calculate_sha256(artifact);
            checksums.push_back(digest + "  " + artifact.filename().string());
        }
        
        std::ofstream checksum_stream(checksum_file);
        for (const auto& checksum : checksums) {
            checksum_stream << checksum << "\n";
        }
        
        json result = {
            {"extension_dir", fs::absolute(extension_dir).string()},
            {"extension_zip", fs::absolute(extension_zip).string()},
            {"plugin_zip", fs::absolute(plugin_zip).string()},
            {"service_zip", fs::absolute(service_zip).string()},
            {"ios_source_zip", fs::absolute(ios_source_zip).string()},
            {"android_source_zip", fs::absolute(android_source_zip).string()},
            {"android_apk", fs::exists(android_apk) ? fs::absolute(android_apk).string() : nullptr},
            {"checksum_file", fs::absolute(checksum_file).string()},
            {"version", version}
        };
        
        std::cout << result.dump() << std::endl;
        
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
