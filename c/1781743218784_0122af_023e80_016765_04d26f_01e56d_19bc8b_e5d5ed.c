// abstraction-provenance: {"artifact_sha256": "db95f641e932f269fa548fa5cea64cccbffaab2c306e762e613f7295af7f590a", "source_sha256": "47e77f6f5b7e5a807b627dc37265430be013731960a2ee51cb3bfeb0918eac58", "target_language": "c"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_e5d5ed.lua — portiert nach c
// Quelle: lua, Projects@abstractions:lua/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_e5d5ed.lua
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>

int main(int argc, char **argv) {
    /* Prüfe Aufrufparameter */
    if (argc != 2) {
        fprintf(stderr, "Aufruf: %s <Ausgabedatei>\n", argc > 0 ? argv[0] : "lua");
        return 1;
    }

    const char *outputPath = argv[1];
    (void)outputPath;

    return 0;
}
