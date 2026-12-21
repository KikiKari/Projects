// abstraction-provenance: {"artifact_sha256": "e9b6261c562dff4c88e52b0f7fbe58453440b1fbec1cdf2880814997870b8056", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "c"}
// wavespeed-image.js — portiert nach c
// Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:wavespeed-image.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char *API_BASE = "https://api.wavespeed.ai/v1";
static const int MAX_IMAGES = 7;
static const double PRICE_PER_IMAGE = 0.14;

static void showUsage(void) {
    printf("\n"
           "Usage: wavespeed-image <command> [options]\n"
           "\n"
           "Commands:\n"
           "  analyze <image...>    Analyze one or more images\n"
           "\n"
           "Options:\n"
           "  --prompt <text>       Analysis prompt (required)\n"
           "  --dry-run             Show cost without executing\n"
           "  -h, --help            Show this help\n"
           "\n"
           "Examples:\n"
           "  wavespeed-image analyze photo.jpg --prompt \"What's in this image?\"\n"
           "  wavespeed-image analyze img1.jpg img2.jpg --prompt \"Compare these\"\n"
           "\n");
}

static void showCostWarning(size_t imageCount) {
    char totalCost[32];
    char countText[32];
    char priceText[32];

    snprintf(totalCost, sizeof(totalCost), "%.2f",
             (double)imageCount * PRICE_PER_IMAGE);
    snprintf(countText, sizeof(countText), "%zu", imageCount);
    snprintf(priceText, sizeof(priceText), "%.2f", PRICE_PER_IMAGE);

    printf("\n"
           "╔════════════════════════════════════════════════════════════╗\n"
           "║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║\n"
           "╠════════════════════════════════════════════════════════════╣\n"
           "║  Anzahl Bilder: %-44s║\n"
           "║  Preis pro Bild: $%-43s║\n"
           "║  Gesamtkosten: ~$%-44s║\n"
           "╠════════════════════════════════════════════════════════════╣\n"
           "║  Abrechnung über dein WaveSpeed Guthaben                   ║\n"
           "║  https://wavespeed.ai/account/billing                      ║\n"
           "╚════════════════════════════════════════════════════════════╝\n"
           "\n",
           countText, priceText, totalCost);
}

/* In OpenClaw context, this would be handled by the system.
   For CLI: require explicit --confirm flag. */
static int confirmExecution(int argc, char **argv) {
    for (int i = 0; i < argc; i++) {
        if (strcmp(argv[i], "--confirm") == 0) {
            return 1;
        }
    }
    return 0;
}

static int hasArgument(int argc, char **argv, const char *value) {
    for (int i = 0; i < argc; i++) {
        if (strcmp(argv[i], value) == 0) {
            return 1;
        }
    }
    return 0;
}

static const char *baseName(const char *path) {
    size_t len = strlen(path);

    while (len > 0 && path[len - 1] == '/') {
        len--;
    }

    if (len == 0) {
        return path;
    }

    const char *end = path + len;
    const char *slash = end;
    while (slash > path && slash[-1] != '/') {
        slash--;
    }

    return slash;
}

static void analyzeImages(char **imagePaths, size_t imageCount,
                          const char *prompt) {
    printf("\n🖼️  Analysiere %zu Bilder...\n", imageCount);
    printf("📝 Prompt: \"%s\"\n", prompt);
    printf("\n⏳ Anfrage wird gesendet...\n\n");

    /* Simulierte Antwort, wie im ursprünglichen Skript. */
    for (size_t i = 0; i < imageCount; i++) {
        const char *file = baseName(imagePaths[i]);
        printf("📄 %s:\n", file);
        printf("   [Analyse-Ergebnis für %s würde hier stehen]\n\n", file);
    }
}

int main(int argc, char **argv) {
    (void)API_BASE;

    int argCount = argc - 1;
    char **args = argv + 1;

    if (argCount == 0 || hasArgument(argCount, args, "-h") ||
        hasArgument(argCount, args, "--help")) {
        showUsage();
        return 0;
    }

    const char *bananaToken = getenv("BANANA_TOKEN");
    if (bananaToken == NULL || bananaToken[0] == '\0') {
        fprintf(stderr, "❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env\n");
        return 1;
    }

    const char *command = args[0];

    if (strcmp(command, "analyze") == 0) {
        char **imagePaths = malloc((size_t)argCount * sizeof(char *));
        if (imagePaths == NULL) {
            fprintf(stderr, "❌ Fehler: Speicher konnte nicht zugewiesen werden\n");
            return 1;
        }

        size_t imageCount = 0;
        const char *prompt = "";
        int i = 1;

        while (i < argCount) {
            if (strcmp(args[i], "--prompt") == 0) {
                i++;
                prompt = i < argCount ? args[i] : "";
            } else if (strcmp(args[i], "--dry-run") == 0 ||
                       strcmp(args[i], "--confirm") == 0) {
                /* Option wird später global ausgewertet. */
            } else if (strncmp(args[i], "--", 2) != 0) {
                imagePaths[imageCount++] = args[i];
            }
            i++;
        }

        if (imageCount == 0) {
            fprintf(stderr, "❌ Fehler: Mindestens ein Bild-Pfad erforderlich\n");
            free(imagePaths);
            return 1;
        }

        if (imageCount > (size_t)MAX_IMAGES) {
            fprintf(stderr, "❌ Fehler: Maximum %d Bilder erlaubt\n", MAX_IMAGES);
            free(imagePaths);
            return 1;
        }

        if (prompt[0] == '\0') {
            fprintf(stderr, "❌ Fehler: --prompt erforderlich\n");
            free(imagePaths);
            return 1;
        }

        for (size_t j = 0; j < imageCount; j++) {
            if (access(imagePaths[j], F_OK) != 0) {
                fprintf(stderr, "❌ Fehler: Datei nicht gefunden: %s\n",
                        imagePaths[j]);
                free(imagePaths);
                return 1;
            }
        }

        showCostWarning(imageCount);

        if (hasArgument(argCount, args, "--dry-run")) {
            printf("✅ Dry-run: Keine API-Anfrage gesendet\n\n");
            free(imagePaths);
            return 0;
        }

        if (!confirmExecution(argCount, args)) {
            printf("\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen\n");
            printf("   Befehl: wavespeed-image analyze");
            for (size_t j = 0; j < imageCount; j++) {
                printf(" %s", imagePaths[j]);
            }
            printf(" --prompt \"%s\" --confirm\n\n", prompt);
            free(imagePaths);
            return 0;
        }

        analyzeImages(imagePaths, imageCount, prompt);
        free(imagePaths);
        return 0;
    }

    fprintf(stderr, "❌ Unbekannter Befehl: %s\n", command);
    showUsage();
    return 1;
}
