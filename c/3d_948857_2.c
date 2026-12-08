// abstraction-provenance: {"artifact_sha256": "f6e2a1aad7e331694a0740f7d9f9c57c918ad4d1ba7355b634c2f9792e05ea97", "source_sha256": "94885729e4ba377ddf2cb9714fce69ca5f9b052fac60946fde97fad90b92060b", "target_language": "c"}
// 3d.html — portiert nach c
// Quelle: html, Projects@tiktok-monitor:public/3d.html
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

/*
 * 3d.c — erzeugt das Dokument 3d.html.
 *
 * Aufruf: 3d <Ausgabedatei>
 *
 * Das Programm baut das Dokument in seiner Struktur auf:
 * Kopf (Metadaten), Stilblock, Rumpf (Buehne, Karten, Legende)
 * sowie den Skriptbereich, dessen Architektur-Spezifikation
 * aus den unten modellierten Daten strukturiert als JSON
 * geschrieben wird.
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ------------------------------------------------------------ Datenmodell -- */

typedef struct {
    const char *id;        /* Block-Kennung oder NULL           */
    const char *name;      /* Anzeigename                       */
    const char *untertitel;/* Untertitel oder leerer Text       */
} Block;

typedef struct {
    const char *name;
    const char *farbe;
    const Block *blocks;
    size_t       anzahl;
} Schicht;

typedef struct {
    const char *von;
    const char *nach;
    const char *art;
} Kante;

typedef struct {
    const char *art;
    const char *farbe;
    const char *stil;      /* "voll" oder "gestrichelt"         */
    const char *text;
} Kantenart;

/* Schicht 1: Quellen */
static const Block B_quellen[] = {
    {"tiktok-com-user", "tiktok.com/@user", "oeffentlich"},
    {"room-id",          "room_id",          "aufgeloest"},
    {"m3u8",             "m3u8",             "Stream-URL"}
};

/* Schicht 2: Werkzeuge */
static const Block B_werkzeuge[] = {
    {"get-room-id-py", "get_room_id.py", "handle -> id"},
    {"check-alive-py", "check_alive.py", "live ja/nein"},
    {"tt-live-py",     "tt_live.py",     "alles plus Daemon"}
};

/* Schicht 3: Einstieg */
static const Block B_einstieg[] = {
    {"tt-live-sh",   "tt-live.sh",   "Einstieg"},
    {"tt-live-json", "tt-live.json", "Aufrufe"}
};

/* Schicht 4: Daemon */
static const Block B_daemon[] = {
    {"zeitfenster",       "Zeitfenster",     "Dauer + Abstand"},
    {"zustandsspeicher",  "Zustandsspeicher", "letzter Stand"},
    {"abstand",           "Abstand",          "Takt"}
};

/* Schicht 5: Ereignisse */
static const Block B_ereignisse[] = {
    {"go-live",          "go_live",          "Wechsel"},
    {"go-offline",       "go_offline",       "Wechsel"},
    {"rename-detected",  "rename_detected",  "Namenswechsel"}
};

static const Schicht SCHICHTEN[] = {
    {"Quellen",     "#5f6773", B_quellen,     3},
    {"Werkzeuge",   "#2481cc", B_werkzeuge,   3},
    {"Einstieg",   "#6d5bd0", B_einstieg,    2},
    {"Daemon",      "#b45309", B_daemon,      3},
    {"Ereignisse",  "#fe2c55", B_ereignisse,  3}
};

static const Kante KANTEN[] = {
    {"tiktok-com-user",     "get-room-id-py",    "fluss"},
    {"room-id",             "check-alive-py",    "fluss"},
    {"m3u8",                "tt-live-py",         "fluss"},
    {"get-room-id-py",      "tt-live-sh",        "fluss"},
    {"check-alive-py",      "tt-live-json",      "fluss"},
    {"tt-live-py",          "tt-live-sh",        "fluss"},
    {"tt-live-sh",          "zeitfenster",       "fluss"},
    {"tt-live-json",        "zustandsspeicher",  "fluss"},
    {"zeitfenster",         "go-live",           "fluss"},
    {"zustandsspeicher",    "go-offline",        "fluss"},
    {"abstand",             "rename-detected",   "fluss"}
};

static const Kantenart KANTENARTEN[] = {
    {"fluss", "#fe2c55", "voll", "Fluss von unten nach oben"}
};
