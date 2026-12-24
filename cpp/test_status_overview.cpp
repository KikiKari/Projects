// abstraction-provenance: {"artifact_sha256": "f31b65f34acbdd13aab16264221b2cd81efb67c83c626788b4836c76ef74a539", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "cpp"}
// test_status_overview.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <cstdlib>
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>

namespace {

std::string shellQuote(const std::string& value) {
    std::string quoted = "'";
    for (char ch : value) {
        if (ch == '\'') {
            quoted += "'\\''";
        } else {
            quoted += ch;
        }
    }
    quoted += "'";
    return quoted;
}

std::filesystem::path findTestFile() {
    if (const char* configured = std::getenv("TEST_STATUS_OVERVIEW_CJS")) {
        std::filesystem::path path(configured);
        if (std::filesystem::is_regular_file(path)) {
            return std::filesystem::absolute(path);
        }
    }

    std::error_code error;
    const auto sourcePath = std::filesystem::absolute(__FILE__, error);
    if (!error) {
        auto sibling = sourcePath;
        sibling.replace_extension(".cjs");
        if (std::filesystem::is_regular_file(sibling)) {
            return sibling;
        }
    }

    const auto currentPath = std::filesystem::current_path() / "test_status_overview.cjs";
    if (std::filesystem::is_regular_file(currentPath)) {
        return currentPath;
    }

    return {};
}

} // namespace

int main() {
    const auto testFile = findTestFile();
    if (testFile.empty()) {
        std::cerr << "Cannot find test_status_overview.cjs. Set TEST_STATUS_OVERVIEW_CJS to its path.\n";
        return 2;
    }

    const std::string command = "node --test " + shellQuote(testFile.string());
    const int result = std::system(command.c_str());

    if (result == -1) {
        std::cerr << "Failed to start Node.js.\n";
        return 127;
    }

    return result;
}
