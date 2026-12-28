// abstraction-provenance: {"artifact_sha256": "d2f7c4546e25c430bcb84b17df17d240a08fb86f9a0e7a5aa98167d9c9456120", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "cpp"}
// 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach cpp
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
// Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <filesystem>

namespace fs = std::filesystem;

int main(int argc, char* argv[]) {
    // Prüfe Aufrufparameter
    if (argc != 2) {
        std::cerr << "Aufruf: " << (argc > 0 ? argv[0] : "program") << " <Ausgabedatei>" << std::endl;
        return 1;
    }

    // Lies den eingebetteten HTML-Inhalt aus diesem Skript.
    std::string scriptPath = argv[0];
    std::ifstream scriptFile(scriptPath, std::ios::in | std::ios::binary);
    if (!scriptFile) {
        std::cerr << "Fehler beim Öffnen der Skriptdatei: " << scriptPath << std::endl;
        return 1;
    }

    std::string scriptText;
    scriptFile.seekg(0, std::ios::end);
    scriptText.resize(scriptFile.tellg());
    scriptFile.seekg(0, std::ios::beg);
    scriptFile.read(&scriptText[0], scriptText.size());
    scriptFile.close();

    std::vector<std::string> htmlLines;
    bool inHtml = false;

    // Zerlege den Skriptinhalt in Zeilen
    size_t pos = 0;
    size_t lineStart = 0;
    while (pos <= scriptText.size()) {
        if (pos == scriptText.size() || scriptText[pos] == '\n') {
            std::string line = scriptText.substr(lineStart, pos - lineStart);
            
            if (!inHtml) {
                if (line == "#|<!DOCTYPE html>") {
                    inHtml = true;
                    htmlLines.push_back(line.substr(2));
                }
            } else {
                if (line == "#|</html>") {
                    htmlLines.push_back(line.substr(2));
                    break;
                } else {
                    htmlLines.push_back(line.substr(2));
                }
            }
            
            lineStart = pos + 1;
        }
        pos++;
    }

    // Füge die HTML-Zeilen zu einem einzigen String zusammen
    std::string htmlContent;
    for (size_t i = 0; i < htmlLines.size(); ++i) {
        htmlContent += htmlLines[i];
        if (i < htmlLines.size() - 1) {
            htmlContent += "\n";
        }
    }

    // Schreibe den HTML-Inhalt in die Ausgabedatei
    std::string outputPath = argv[1];
    std::ofstream outputFile(outputPath, std::ios::out | std::ios::binary | std::ios::trunc);
    if (!outputFile) {
        std::cerr << "Fehler beim Schreiben der Datei " << outputPath << std::endl;
        return 1;
    }

    outputFile << htmlContent;
    outputFile.close();

    return 0;
}
