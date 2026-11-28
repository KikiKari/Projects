// abstraction-provenance: {"artifact_sha256": "3588d2b9ca2653ea3b3f8a5a4c2c86a198cba67684954caa785eb8bd60bcd74f", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "cpp"}
// package_artifacts.py — portiert nach cpp
// Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>
#include <map>
#include <set>
#include <algorithm>
#include <stdexcept>
#include <sstream>
#include <iomanip>
#include <openssl/sha.h>
#include <nlohmann/json.hpp>
#include <zip.h>

namespace fs = std::filesystem;
using json = nlohmann::json;

const std::set<std::string> EXCLUDED_PARTS = {"__pycache__", ".gradle", ".kotlin", ".cxx", "build", "DerivedData", "xcuserdata", "Pods"};

void addTree(zip_t* archive, const fs::path& source, const std::string& prefix = "") {
    std::vector<fs::path> files;
    for (auto& p : fs::recursive_directory_iterator(source)) {
        files.push_back(p.path());
    }
    std::sort(files.begin(), files.end());

    for (const auto& path : files) {
        if (!fs::is_regular_file(path)) continue;
        
        bool exclude = false;
        for (const auto& part : path) {
            if (EXCLUDED_PARTS.find(part.string()) != EXCLUDED_PARTS.end()) {
                exclude = true;
                break;
            }
        }
        if (exclude) continue;
        
        std::string ext = path.extension().string();
        if (ext == ".pyc" || ext == ".aar") continue;
        
        fs::path relative = fs::relative(path, source);
        std::string archivePath = (fs::path(prefix) / relative).generic_string();
        
        struct zip_source* source_ptr = zip_source_file(archive, path.string().c_str(), 0, -1);
        if (!source_ptr) {
            throw std::runtime_error("Failed to create zip source");
        }
        
        zip_int64_t index = zip_add(archive, archivePath.c_str(), source_ptr);
        if (index == -1) {
            zip_source_free(source_ptr);
            throw std::runtime_error("Failed to add file to zip");
        }
        
        struct zip_stat st;
        zip_stat_init(&st);
        st.valid |= ZIP_STAT_COMP_METHOD | ZIP_STAT_MTIME;
        st.comp_method = ZIP_CM_DEFLATE;
        st.mtime = 315532800; // 1980-01-01 00:00:00
        
        if (zip_file_set_encryption(archive, index, ZIP_EM_TRAD_PKWARE, nullptr) < 0) {
            throw std::runtime_error("Failed to set encryption");
        }
        
        zip_file_set_mtime(archive, index, st.mtime, 0);
    }
}

std::string calculateSHA256(const fs::path& filepath) {
    std::ifstream file(filepath, std::ios::binary);
    if (!file) {
        throw std::runtime_error("Cannot open file: " + filepath.string());
    }
    
    SHA256_CTX sha256;
    SHA256_Init(&sha256);
    
    char buffer[8192];
    while (file.read(buffer, sizeof(buffer))) {
        SHA256_Update(&sha256, buffer, file.gcount());
    }
    SHA256_Update(&sha256, buffer, file.gcount());
    
    unsigned char hash[SHA256_DIGEST_LENGTH];
    SHA256_Final(hash, &sha256);
    
    std::stringstream ss;
    for(int i = 0; i < SHA256_DIGEST_LENGTH; i++) {
        ss << std::hex << std::setw(2) << std::setfill('0') << (int)hash[i];
    }
    return ss.str();
}

std::string readFile(const fs::path& filepath) {
    std::ifstream file(filepath);
    if (!file.is_open()) {
        throw std::runtime_error("Cannot read file: " + filepath.string());
    }
    return std::string((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
}

void copyDirectory(const fs::path& src, const fs::path& dst) {
    fs::create_directories(dst);
    for (const auto& entry : fs::recursive_directory_iterator(src)) {
        const auto& srcPath = entry.path();
        auto relPath = fs::relative(srcPath, src);
        auto dstPath = dst / relPath;
        
        if (entry.is_regular_file()) {
            fs::create_directories(dstPath.parent_path());
            fs::copy_file(srcPath, dstPath, fs::copy_options::overwrite_existing);
        }
    }
}

void writeFile(const fs::path& filepath, const std::string& content) {
    std::ofstream file(filepath);
    if (!file.is_open()) {
        throw std::runtime_error("Cannot write file: " + filepath.string());
    }
    file << content;
}

int main(int argc, char* argv[]) {
    try {
        fs::path outputDir;
        fs::path androidApk;
        fs::path androidSourceArg;
        fs::path iosSourceArg;
        fs::path nativeSharedSourceArg;
        
        for (int i = 1; i < argc; ++i) {
            std::string arg = argv[i];
            if (arg == "--output-dir" && i + 1 < argc) {
                outputDir = fs::absolute(argv[++i]);
            } else if (arg == "--android-apk" && i + 1 < argc) {
                androidApk = fs::absolute(argv[++i]);
            } else if (arg == "--android-source" && i + 1 < argc) {
                androidSourceArg = fs::absolute(argv[++i]);
            } else if (arg == "--ios-source" && i + 1 < argc) {
                iosSourceArg = fs::absolute(argv[++i]);
            } else if (arg == "--native-shared-source" && i + 1 < argc) {
                nativeSharedSourceArg = fs::absolute(argv[++i]);
            }
        }
        
        if (outputDir.empty()) {
            std::cerr << "Error: --output-dir is required\n";
            return 1;
        }
        
        fs::create_directories(outputDir);
        
        fs::path currentPath = fs::current_path(); // Simplified assumption about script location
        fs::path root = currentPath.parent_path().parent_path();
        fs::path projectRoot = root.parent_path();
        
        if (androidSourceArg.empty()) androidSourceArg = projectRoot / "mobile" / "android";
        if (iosSourceArg.empty()) iosSourceArg = projectRoot / "mobile" / "ios";
        if (nativeSharedSourceArg.empty()) nativeSharedSourceArg = projectRoot / "mobile" / "shared";
        
        std::string manifestContent = readFile(root / "browser-extension" / "manifest.json");
        json manifest = json::parse(manifestContent);
        std::string version = manifest["version"];
        
        fs::path extensionZip = outputDir / ("tiktok-live-companion-extension-" + version + ".zip");
        fs::path pluginZip = outputDir / ("tiktok-live-companion-plugin-" + version + ".zip");
        fs::path serviceZip = outputDir / ("tiktok-live-companion-service-" + version + ".zip");
        fs::path iosSourceZip = outputDir / ("tiktok-live-companion-ios-" + version + "-source.zip");
        fs::path androidSourceZip = outputDir / ("tiktok-live-companion-android-" + version + "-source.zip");
        fs::path androidApkOutput = outputDir / ("tiktok-live-companion-android-" + version + ".apk");
        fs::path extensionDir = outputDir / ("tiktok-live-companion-extension-" + version);
        fs::path checksumFile = outputDir / ("tiktok-live-companion-" + version + "-SHA256.txt");
        
        if (extensionDir.parent_path() != outputDir) {
            throw std::runtime_error("Refusing to package outside the requested output directory");
        }
        
        if (fs::exists(extensionDir)) {
            fs::remove_all(extensionDir);
        }
        
        copyDirectory(root / "browser-extension", extensionDir);
        copyDirectory(root / "companion-service", extensionDir / "companion-service");
        
        writeFile(extensionDir / "Sprachdienst-reparieren.cmd", 
                  "@echo off\r\ncall \"%~dp0companion-service\\Sprachdienst-reparieren.cmd\"\r\n");
        
        json packageJson = {
            {"name", "tiktok-live-companion-extension-package"},
            {"private", true},
            {"version", version},
            {"scripts", {
                {"setup", "npm --prefix companion-service run setup --"},
                {"start", "npm --prefix companion-service start"},
                {"test", "npm --prefix companion-service test"}
            }}
        };
        writeFile(extensionDir / "package.json", packageJson.dump(2) + "\n");
        
        {
            int errorp;
            zip_t* archive = zip_open(extensionZip.string().c_str(), ZIP_CREATE | ZIP_TRUNCATE, &errorp);
            if (!archive) {
                throw std::runtime_error("Failed to create extension zip");
            }
            addTree(archive, extensionDir);
            zip_close(archive);
        }
        
        {
            int errorp;
            zip_t* archive = zip_open(pluginZip.string().c_str(), ZIP_CREATE | ZIP_TRUNCATE, &errorp);
            if (!archive) {
                throw std::runtime_error("Failed to create plugin zip");
            }
            addTree(archive, root, "tiktok-live-companion");
            zip_close(archive);
        }
        
        {
            int errorp;
            zip_t* archive = zip_open(serviceZip.string().c_str(), ZIP_CREATE | ZIP_TRUNCATE, &errorp);
            if (!archive) {
                throw std::runtime_error("Failed to create service zip");
            }
            addTree(archive, root / "companion-service");
            zip_close(archive);
        }
        
        fs::path iosSource = fs::absolute(iosSourceArg);
        fs::path androidSource = fs::absolute(androidSourceArg);
        if (!fs::is_directory(iosSource) || !fs::is_directory(androidSource)) {
            throw std::runtime_error("--ios-source and --android-source must point to existing source directories");
        }
        
        fs::path nativeShared = fs::absolute(nativeSharedSourceArg);
        if (!fs::is_regular_file(nativeShared / "native" / "tlc_peak_limiter.h")) {
            throw std::runtime_error("Shared native limiter source is required for both mobile source packages");
        }
        
        {
            int errorp;
            zip_t* archive = zip_open(iosSourceZip.string().c_str(), ZIP_CREATE | ZIP_TRUNCATE, &errorp);
            if (!archive) {
                throw std::runtime_error("Failed to create iOS source zip");
            }
            addTree(archive, iosSource, "TikTokLiveCompanion-iOS");
            addTree(archive, nativeShared, "shared");
            zip_close(archive);
        }
        
        {
            int errorp;
            zip_t* archive = zip_open(androidSourceZip.string().c_str(), ZIP_CREATE | ZIP_TRUNCATE, &errorp);
            if (!archive) {
                throw std::runtime_error("Failed to create Android source zip");
            }
            addTree(archive, androidSource, "TikTokLiveCompanion-Android");
            addTree(archive, nativeShared, "shared");
            zip_close(archive);
        }
        
        if (!androidApk.empty()) {
            if (!fs::is_regular_file(androidApk) || androidApk.extension() != ".apk") {
                throw std::runtime_error("--android-apk must point to an existing APK");
            }
            if (fs::absolute(androidApk) != fs::absolute(androidApkOutput)) {
                fs::copy_file(androidApk, androidApkOutput, fs::copy_options::overwrite_existing);
            }
        }
        
        std::vector<fs::path> artifacts = {extensionZip, pluginZip, serviceZip, iosSourceZip, androidSourceZip};
        if (fs::exists(androidApkOutput)) {
            artifacts.push_back(androidApkOutput);
        }
        
        std::vector<std::string> checksums;
        for (const auto& artifact : artifacts) {
            std::string digest = calculateSHA256(artifact);
            checksums.push_back(digest + "  " + artifact.filename().string());
        }
        
        std::ofstream checksumFileStream(checksumFile);
        for (const auto& line : checksums) {
            checksumFileStream << line << "\n";
        }
        
        json result = {
            {"extension_dir", fs::absolute(extensionDir).string()},
            {"extension_zip", fs::absolute(extensionZip).string()},
            {"plugin_zip", fs::absolute(pluginZip).string()},
            {"service_zip", fs::absolute(serviceZip).string()},
            {"ios_source_zip", fs::absolute(iosSourceZip).string()},
            {"android_source_zip", fs::absolute(androidSourceZip).string()},
            {"android_apk", fs::exists(androidApkOutput) ? fs::absolute(androidApkOutput).string() : nullptr},
            {"checksum_file", fs::absolute(checksumFile).string()},
            {"version", version}
        };
        
        std::cout << result.dump() << std::endl;
        
    } catch (const std::exception& e) {
        std::cerr << "Error: " << e.what() << std::endl;
        return 1;
    }
    
    return 0;
}
