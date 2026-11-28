// abstraction-provenance: {"artifact_sha256": "3a03f2dee9039b6317d440a9f171a3cfca6d4161eb9f4775cb1e3d1fdcb593f6", "source_sha256": "1f527088e5105131f811dca855610f67bcbd817cc60cc202940b7f16a589f34b", "target_language": "cpp"}
// sync-downloads.py — portiert nach cpp
// Quelle: python, Projects@TikTok-Live-Companion:site/scripts/sync-downloads.py
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/sync-downloads.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>
#include <sstream>
#include <iomanip>
#include <openssl/sha.h>
#include <nlohmann/json.hpp>
#include <zip.h>

namespace fs = std::filesystem;
using json = nlohmann::json;

std::string readFile(const fs::path& path) {
    std::ifstream file(path);
    return std::string((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
}

std::string calculateSHA256(const fs::path& path) {
    std::ifstream file(path, std::ios::binary);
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

bool testZip(const fs::path& path) {
    int err = 0;
    zip_t* archive = zip_open(path.string().c_str(), ZIP_RDONLY, &err);
    if (!archive) {
        return true;
    }
    bool result = zip_get_num_entries(archive, 0) <= 0;
    zip_close(archive);
    return result;
}

std::string getVersionFromManifest(const fs::path& manifestPath) {
    std::ifstream file(manifestPath);
    json manifest = json::parse(file);
    return manifest["version"];
}

int main(int argc, char* argv[]) {
    if (argc != 3 || std::string(argv[1]) != "--from-dir") {
        std::cerr << "Usage: " << argv[0] << " --from-dir <directory>" << std::endl;
        return 1;
    }

    fs::path fromDir = argv[2];
    fs::path scriptPath = fs::canonical(fs::path(argv[0]));
    fs::path site = scriptPath.parent_path().parent_path();
    
    fs::path manifestPath = site.parent_path() / "plugin-source/browser-extension/manifest.json";
    std::string version = getVersionFromManifest(manifestPath);

    std::vector<std::string> names = {
        "tiktok-live-companion-extension-" + version + ".zip",
        "tiktok-live-companion-plugin-" + version + ".zip",
        "tiktok-live-companion-service-" + version + ".zip",
        "tiktok-live-companion-android-" + version + "-source.zip",
        "tiktok-live-companion-ios-" + version + "-source.zip"
    };

    std::string apkName = "tiktok-live-companion-android-" + version + ".apk";
    if (fs::exists(fromDir / apkName)) {
        names.push_back(apkName);
    }

    // Validate ZIP files
    for (const auto& name : names) {
        fs::path src = fromDir / name;
        if (testZip(src)) {
            std::cerr << "Corrupt ZIP: " << name << std::endl;
            return 1;
        }
        
        if (name.find("extension") != std::string::npos) {
            // For extension ZIP, check manifest version
            int err = 0;
            zip_t* archive = zip_open(src.string().c_str(), ZIP_RDONLY, &err);
            if (archive) {
                zip_file_t* manifestFile = zip_fopen(archive, "manifest.json", 0);
                if (manifestFile) {
                    char buffer[8192];
                    zip_int64_t bytesRead = zip_fread(manifestFile, buffer, sizeof(buffer) - 1);
                    if (bytesRead > 0) {
                        buffer[bytesRead] = '\0';
                        json manifest = json::parse(std::string(buffer));
                        if (manifest["version"] != version) {
                            std::cerr << "Manifest version mismatch" << std::endl;
                            zip_fclose(manifestFile);
                            zip_close(archive);
                            return 1;
                        }
                    }
                    zip_fclose(manifestFile);
                }
                zip_close(archive);
            }
        }
    }

    // Copy files
    fs::path downloadsDir = site / "public/downloads";
    fs::create_directories(downloadsDir);
    
    for (const auto& name : names) {
        fs::copy_file(fromDir / name, downloadsDir / name, fs::copy_options::overwrite_existing);
    }

    // Generate hashes
    std::ostringstream hashesStream;
    for (const auto& name : names) {
        std::string hash = calculateSHA256(downloadsDir / name);
        hashesStream << hash << "  " << name << "\n";
    }
    std::string hashes = hashesStream.str();

    // Write SHA256 checksums file
    fs::path checksumsFile = downloadsDir / ("tiktok-live-companion-" + version + "-SHA256.txt");
    std::ofstream(checksumsFile) << hashes;

    // Write TypeScript file
    fs::path tsFile = site / "src/download-checksums.ts";
    std::ofstream(tsFile) << "// Generated by site/scripts/sync-downloads.py; do not edit by hand.\nexport const downloadChecksums = " << json(hashes) << ";\n";

    std::cout << hashes;

    return 0;
}
