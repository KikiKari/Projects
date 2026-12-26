// abstraction-provenance: {"artifact_sha256": "be564d40fcbd9b2f24545ddbd26b96e53631ad9d736a09e473d80bed35c5f3c2", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "cpp"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach cpp
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>
#include <cstdlib>

namespace fs = std::filesystem;

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Aufruf: " << (argc > 0 ? argv[0] : "program") << " <Ausgabedatei>" << std::endl;
        return 1;
    }

    std::string outputPath = argv[1];

    // Ermittle den Pfad zur ausführbaren Datei (ähnlich [info script] in Tcl)
    fs::path scriptPath = fs::canonical(argv[0]).parent_path() / fs::path(argv[0]).filename();
    if (!fs::exists(scriptPath)) {
        // Fallback: versuche, das aktuelle Verzeichnis als Skriptpfad zu nutzen
        scriptPath = fs::current_path() / fs::path(argv[0]).filename();
    }

    std::ifstream sourceFile(scriptPath, std::ios::in | std::ios::binary);
    if (!sourceFile.is_open()) {
        std::cerr << "Fehler beim Öffnen der Quelldatei " << scriptPath.string() << std::endl;
        return 1;
    }

    std::string sourceText;
    sourceFile.seekg(0, std::ios::end);
    sourceText.resize(sourceFile.tellg());
    sourceFile.seekg(0, std::ios::beg);
    sourceFile.read(&sourceText[0], sourceText.size());
    sourceFile.close();

    std::vector<std::string> htmlLines;
    bool inHtml = false;

    size_t pos = 0;
    size_t lineStart = 0;
    while (pos <= sourceText.size()) {
        size_t lineEnd = sourceText.find('\n', pos);
        if (lineEnd == std::string::npos) {
            lineEnd = sourceText.size();
        }
        std::string line = sourceText.substr(lineStart, lineEnd - lineStart);

        if (line == "#|__END_HTML__") {
            break;
        }
        if (inHtml) {
            if (line.size() > 2 && line.substr(0, 2) == "#|") {
                htmlLines.push_back(line.substr(2));
            }
        } else if (line.size() > 14 && line.substr(0, 14) == "#|<!DOCTYPE html>") {
            inHtml = true;
            if (line.size() > 14) {
                htmlLines.push_back(line.substr(14));
            }
        }

        lineStart = lineEnd + 1;
        pos = lineStart;
    }

    std::string htmlContent;
    for (const auto& line : htmlLines) {
        htmlContent += line + "\n";
    }

    std::ofstream outputFile(outputPath, std::ios::out | std::ios::binary | std::ios::trunc);
    if (!outputFile.is_open()) {
        std::cerr << "Fehler beim Schreiben der Datei " << outputPath << std::endl;
        return 1;
    }

    outputFile << htmlContent;
    outputFile.close();

    return 0;
}
