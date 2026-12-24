// abstraction-provenance: {"artifact_sha256": "14306e948c5bdc160aef9657acb76f675f8b9198b4b940004a4c14e3bb9e6342", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "c"}
// test_status_overview.cjs — portiert nach c
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char *argv[])
{
    char **node_argv = calloc((size_t)argc + 3, sizeof(*node_argv));
    if (node_argv == NULL) {
        perror("calloc");
        return EXIT_FAILURE;
    }

    node_argv[0] = "node";
    node_argv[1] = "--test";

    if (argc > 1) {
        for (int i = 1; i < argc; ++i) {
            node_argv[i + 1] = argv[i];
        }
    } else {
        node_argv[2] = "test_status_overview.cjs";
    }

    execvp(node_argv[0], node_argv);
    perror("node");
    free(node_argv);
    return EXIT_FAILURE;
}
