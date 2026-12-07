// abstraction-provenance: {"artifact_sha256": "033d845ca72df84780112085d5d0611f20316d601275284e69761491b4be3d27", "source_sha256": "6c96e7ad1a6ca874e4275960d91310fba6a26e0d0c81e9c52d12845975f76525", "target_language": "cpp"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_95454d.js — portiert nach cpp
// Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_95454d.js
// Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

// Prüfe Aufrufparameter
int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::fputs("Aufruf: node SecretVaultGenerator.js <Ausgabedatei>\n", stderr);
        return 1;
    }

    const std::string outputPath = argv[1];

    // Versuche, die HTML-Datei zu schreiben
    std::ofstream out(outputPath, std::ios::out | std::ios::binary);
    if (!out || !(out << htmlContent)) {
        std::fprintf(stderr, "Fehler beim Schreiben der Datei %s\n", outputPath.c_str());
        return 1;
    }
    return 0;
}
