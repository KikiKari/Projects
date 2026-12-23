// abstraction-provenance: {"artifact_sha256": "fe7c96532fba2c68710cbf676d658b650f73c39a388c2e7dd3af5d3fc18c37fb", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "cpp"}
// test_background_runtime.cjs — portiert nach cpp
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <cstdlib>
#include <filesystem>
#include <iostream>
#include <string>

#ifdef _WIN32
#include <windows.h>
#endif

namespace {

std::string quoteArgument(const std::string& value) {
#ifdef _WIN32
    std::string quoted = "\"";
    for (char ch : value) {
        if (ch == '"') {
            quoted += "\\\"";
        } else {
            quoted += ch;
        }
    }
    quoted += '"';
    return quoted;
#else
    std::string quoted = "'";
    for (char ch : value) {
        if (ch == '\'') {
            quoted += "'\\''";
        } else {
            quoted += ch;
        }
    }
    quoted += '\'';
    return quoted;
#endif
}

} // namespace

int main() {
    const auto sourceFile =
        std::filesystem::absolute(std::filesystem::path(__FILE__))
            .parent_path() / "test_background_runtime.cjs";

    if (!std::filesystem::exists(sourceFile)) {
        std::cerr << "Cannot find test source: " << sourceFile.string() << '\n';
        return 1;
    }

    const std::string command =
        "node --test " + quoteArgument(sourceFile.string());

    const int result = std::system(command.c_str());
    if (result == -1) {
        std::cerr << "Failed to start Node.js\n";
        return 1;
    }

#ifdef _WIN32
    return result;
#else
    if (WIFEXITED(result)) {
        return WEXITSTATUS(result);
    }
    if (WIFSIGNALED(result)) {
        return 128 + WTERMSIG(result);
    }
    return 1;
#endif
}
