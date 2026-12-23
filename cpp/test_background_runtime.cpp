// abstraction-provenance: {"artifact_sha256": "4592726c10150b61d6581308ea414c9f386c60fe787a233d238f57d6db3599f1", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "cpp"}
// test_background_runtime.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
// auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <cstdlib>
#include <iostream>
#include <string>

int main(int argc, char* argv[]) {
    const std::string testFile =
        argc > 1 ? argv[1] : "test_background_runtime.cjs";

    std::string command = "node --test '";
    for (char c : testFile) {
        if (c == '\'') {
            command += "'\\''";
        } else {
            command += c;
        }
    }
    command += "'";

    const int result = std::system(command.c_str());
    if (result == -1) {
        std::cerr << "Failed to start Node.js test runner\n";
        return 1;
    }

    return WIFEXITED(result) ? WEXITSTATUS(result) : 1;
}
