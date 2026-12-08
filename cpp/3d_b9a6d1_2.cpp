// abstraction-provenance: {"artifact_sha256": "ec1f89ef434d04697d32bae43ebc272f02b726de3d8b1489719fc28d8f5cd143", "source_sha256": "b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3", "target_language": "cpp"}
// 3d.html — portiert nach cpp
// Quelle: html, Projects@clawhub:public/3d.html
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

// 3d.cpp — ClawHub-Git-Sync: Interaktive Architektur (three.js r128).
//
// Erzeugt die vollständige Datei 3d.html und schreibt sie in den als
// ersten Parameter übergebenen Pfad (Vorgabe: "3d.html"). Kopf, Stil-
// regeln, Bedienelemente und das Szenenskript werden dabei aus den
// Datenstrukturen am Dateianfang zusammengesetzt.

#include <cstdio>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

// ------------------------------------------------------------------ Daten ---

struct Block {
    std::string id;
    std::string name;
    std::string untertitel;
};

struct Schicht {
    std::string name;
    std::string farbe;
    std::vector<Block> blocks;
};

struct Kante {
    std::string von;
    std::string nach;
    std::string art;
};

struct Kantenart {
    std::string art;
    std::string farbe;
    std::string stil;
    std::string text;
};

static const std::vector<Schicht> SCHICHTEN = {
    {"Seiten", "#5f6773",
     {{"workspace-skills", "workspace/skills", "ClawHub-Seite"},
      {"workspace-git-skills", "workspace/git/skills", "Git-Seite"}}},
    {"Vergleich", "#2481cc",
     {{"zeitstempel", "Zeitstempel", "welche Seite neuer"},
      {"hash", "Hash", "ob geaendert"},
      {"konfliktfall", "Konfliktfall", "melden statt raten"}}},
    {"Absicherung", "#6d5bd0",
     {{"backup", "Backup", "vor jeder Aenderung"},
      {"dry-run", "Dry-Run", "Plan zeigen"},
      {"freigabe", "Freigabe", "manuell"}}},
    {"Uebertragung", "#b45309",
     {{"sync-agent-py", "sync_agent.py", "der Abgleich"},
      {"git-commit", "git commit", "Historie"},
      {"clawhub-publish", "clawhub publish", "Veroeffentlichung"}}},
    {"Takt", "#f5654a",
     {{"cron-alle-12-h", "Cron alle 12 h", "unbeaufsichtigt"},
      {"gateway-skripte", "Gateway-Skripte", "mit Sperre"}}},
};

static const std::vector<Kante> KANTEN = {
    {"workspace-skills", "zeitstempel", "fluss"},
    {"workspace-git-skills", "hash", "fluss"},
    {"zeitstempel", "backup", "fluss"},
    {"hash", "dry-run", "fluss"},
    {"konfliktfall", "freigabe", "fluss"},
    {"backup", "sync-agent-py", "fluss"},
    {"dry-run", "git-commit", "fluss"},
    {"freigabe", "clawhub-publish", "fluss"},
    {"sync-agent-py", "cron-alle-12-h", "fluss"},
    {"git-commit", "gateway-skripte", "fluss"},
    {"clawhub-publish", "cron-alle-12-h", "fluss"},
};

static const std::vector<Kantenart> KANTENARTEN = {
    {"fluss", "#f5654a", "voll", "Fluss von unten nach oben"},
};

// --------------------------------------------------------- JSON-Ausgabe ---

static std::string json_string(const std::string& s)
{
    std::string r;
    r += '"';
    for (unsigned char c : s) {
        switch (c) {
        case '"':  r += "\\\"";  break;
        case '\\': r += "\\\\";  break;
        case '\b': r += "\\b";   break;
        case '\f': r += "\\f";   break;
        case '\n': r += "\\n";   break;
        case '\r': r += "\\r";   break;
        case '\t': r += "\\t";   break;
        default:
            if (c < 0x20) {                    // Steuerzeichen escapen
                char p[8];
                std::snprintf(p, sizeof p, "\\u%04x", (unsigned)c);
                r += p;
            } else {
                r += static_cast<char>(c);
            }
        }
    }
    r += '"';
    return r;
}

// Baut SPEC als eine JSON-Zeile, genau wie im Handskript
