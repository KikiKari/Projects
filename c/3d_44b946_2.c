// abstraction-provenance: {"artifact_sha256": "3aab19a90bd9ed8aa546f452ee377b192825fde3fea332744a26b914ea79ad56", "source_sha256": "44b94693f002cdbf68dac4e3bb32cff2600b7ff9320fbd036ebc07aa0df7f30a", "target_language": "c"}
// 3d.html — portiert nach c
// Quelle: html, Projects@Vision-Check:public/3d.html
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

/*
 * 3d.c — erzeugt das Dokument "3d.html" (Vision-Check, three.js r128).
 * Das Dokument wird nicht als eine einzige Zeichenkette abgelegt, sondern
 * aus einem Datenmodell (Schichten, Bloecke, Kanten, Kantenarten) und
 * Abschnitts-Funktionen (Kopf, Stil, Rumpf, Skript) zusammengesetzt.
 *
 * Aufruf: ./3d <zieldatei>
 */

#include <stdio.h>
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>

/* ------------------------------------------------ Datenmodell der SPEC --- */

typedef struct {
    const char *id;
    const char *name;
    const char *untertitel;
} Block;

typedef struct {
    const char *name;
    const char *farbe;
    const Block *blocks;
    int n_blocks;
} Schicht;

typedef struct {
    const char *von;
    const char *nach;
    const char *art;
} Kante;

typedef struct {
    const char *art;
    const char *farbe;
    const char *stil;
    const char *text;
} Kantenart;

static const Block bl_erfassung[] = {
    {"getusermedia",     "getUserMedia",        "MediaStream"},
    {"4k-auswahl",      "4K-Auswahl",          "3840x2160"},
    {"geraete-dropdown", "Geraete-Dropdown",    "mehrere Kameras"}
};
static const Block bl_ondevice[] = {
    {"tensorflow-js", "TensorFlow.js", "im Browser"},
    {"coco-ssd-v2",  "COCO-SSD v2",   "80 Klassen"},
    {"webgl",        "WebGL",         "bald WebGPU"}
};
static const Block bl_bild[] = {
    {"clahe-4x",             "CLAHE 4x",           "Kontrast"},
    {"unsharp-mask",         "Unsharp-Mask",       "5 Stufen"},
    {"helligkeit-saettigung","Helligkeit/Saettigung","Gegenlicht"}
};
static const Block bl_cloud[] = {
    {"gpt-4o",       "GPT-4o",       "detail:high"},
    {"gemini-2-5",   "Gemini 2.5",   "Bounding-Box"},
    {"claude",       "Claude",       "Domaenenwissen"},
    {"worker-proxy", "Worker-Proxy", "CORS fuer Claude"}
};
static const Block bl_ausgabe[] = {
    {"pixel-inspektor", "Pixel-Inspektor", "8x-Lupe"},
    {"overlay",         "Overlay",         "Echtzeit"},
    {"pwa",             "PWA",             "Service Worker"}
};

static const Schicht schichten[] = {
    {"Erfassung",        "#5f6773", bl_erfassung, 3},
    {"On-Device-KI",     "#2481cc", bl_ondevice,  3},
    {"Bildverbesserung", "#6d5bd0", bl_bild,      3},
    {"Cloud Vision",     "#b45309", bl_cloud,     4},
    {"Ausgabe",          "#0f766e", bl_ausgabe,   3}
};
static const int n_schichten = (int)(sizeof schichten / sizeof *schichten);

static const Kante kanten[] = {
    {"getusermedia",           "tensorflow-js",         "fluss"},
    {"4k-auswahl",             "coco-ssd-v2",           "fluss"},
    {"geraete-dropdown",       "webgl",                 "fluss"},
    {"tensorflow-js",         "clahe-4x",              "fluss"},
    {"coco-ssd-v2",            "unsharp-mask",          "fluss"},
    {"webgl",                  "helligkeit-saettigung", "fluss"},
    {"clahe-4x",               "gpt-4o",                "fluss"},
    {"unsharp-mask",           "gemini-2-5",            "fluss"},
    {"helligkeit-saettigung",  "claude",                "fluss"},
    {"gpt-4o",                 "pixel-inspektor",       "fluss"},
    {"gemini-2-5",             "overlay",               "fluss"},
    {"claude",                 "pwa",                   "fluss"},
    {"worker-proxy",           "pixel-inspektor",       "fluss"}
};
