// abstraction-provenance: {"artifact_sha256": "d7c850d979d69573b7f096d7eefc4c3a60923e641067a58fe26cbe54224520e1", "source_sha256": "16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "c"}
// artifact_template.html — portiert nach c
// Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

static int copy_document(FILE *source, FILE *destination)
{
    char buffer[8192];
    size_t count;

    while ((count = fread(buffer, 1, sizeof buffer, source)) != 0) {
        if (fwrite(buffer, 1, count, destination) != count) {
            return -1;
        }
    }

    return ferror(source) ? -1 : 0;
}

int main(int argc, char **argv)
{
    FILE *source;
    FILE *destination;
    int result;

    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s AUSGABEDATEI\n", argv[0]);
        return EXIT_FAILURE;
    }

    source = fopen("artifact_template.html", "rb");
    if (source == NULL) {
        perror("artifact_template.html");
        return EXIT_FAILURE;
    }

    destination = fopen(argv[1], "wb");
    if (destination == NULL) {
        perror(argv[1]);
        fclose(source);
        return EXIT_FAILURE;
    }

    result = copy_document(source, destination);

    if (fclose(source) != 0) {
        perror("artifact_template.html");
        result = -1;
    }
    if (fclose(destination) != 0) {
        perror(argv[1]);
        result = -1;
    }

    return result == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
