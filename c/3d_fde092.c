// abstraction-provenance: {"artifact_sha256": "2bef3a456f05970766ee3050308b9bed4a6d0a69719de6ccd79956216b365c1c", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "c"}
// 3d_fde092.css — portiert nach c
// Quelle: css, Projects@abstractions:css/3d_fde092.css
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

/* Erzeugt 3d_fde092.css — Portierung des CSS-Dokuments nach C.
   Die Struktur wird aus Regel-/Deklarationsdaten aufgebaut und
   ueber den Aufrufparameter in eine Datei geschrieben. */

#include <stdio.h>
#include <stdlib.h>

typedef struct { const char *prop; const char *val; } Decl;
typedef struct { const char *sel; const Decl *decls; size_t n; } Rule;
typedef struct { const char *media; const Rule *rules; size_t n; } Block;

#define N(a) (sizeof(a) / sizeof((a)[0]))
#define RULE(sel, arr) { sel, arr, N(arr) }
#define BLOCK(media, arr) { media, arr, N(arr) }

/* ---------- Ausgabe ---------- */

static void emit_decls(FILE *f, const Decl *d, size_t n, const char *indent)
{
    size_t i;
    for (i = 0; i < n; i++)
        fprintf(f, "%s%s:%s;\n", indent, d[i].prop, d[i].val);
}

static void emit_rule(FILE *f, const Rule *r, const char *indent)
{
    char inner[64];
    fprintf(f, "%s%s{\n", indent, r->sel);
    snprintf(inner, sizeof inner, "%s  ", indent);
    emit_decls(f, r->decls, r->n, inner);
    fprintf(f, "%s}\n", indent);
}

static void emit_block(FILE *f, const Block *b)
{
    size_t i;
    if (b->media) {
        fprintf(f, "@media %s{\n", b->media);
        for (i = 0; i < b->n; i++)
            emit_rule(f, &b->rules[i], "  ");
        fprintf(f, "}\n");
    } else {
        for (i = 0; i < b->n; i++)
            emit_rule(f, &b->rules[i], "");
    }
}

/* ---------- Deklarationen ---------- */

static const Decl root_hell[] = {
    { "--bg", "#fbfaf7" },
    { "--panel", "#fff" },
    { "--line", "#e6e3dc" },
    { "--text", "#16191d" },
    { "--muted", "#5f6773" },
    { "--ac", "#5b5bd6" },
    { "--buehne", "#0e1420" },
    { "--buehne-line", "#1d2739" },
    { "color-scheme", "light" }
};

static const Decl root_dunkel[] = {
    { "--bg", "#0f1115" },
    { "--panel", "#171a21" },
    { "--line", "#262b36" },
    { "--text", "#f2f4f8" },
    { "--muted", "#9aa3b2" },
    { "color-scheme", "dark" }
};

static const Decl stern[] = {
    { "box-sizing", "border-box" }
};

static const Decl body[] = {
    { "margin", "0" },
    { "background", "var(--bg)" },
    { "color", "var(--text)" },
    { "font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif" }
};

static const Decl wrap[] = {
    { "max-width", "1240px" },
    { "margin", "0 auto" },
    { "padding", "34px 22px 60px" }
};

static const Decl technik[] = {
    { "font-size", "12px" },
    { "font-weight", "700" },
    { "letter-spacing", ".1em" },
    { "text-transform", "uppercase" },
    { "color", "var(--ac)" },
    { "margin", "0 0 10px" }
};

static const Decl h1[] = {
    { "font-size", "clamp(30px,5vw,52px)" },
    { "line-height", "1.05" },
    { "margin", "0 0 14px" },
    { "letter-spacing", "-.03em" }
};

static const Decl lede[] = {
    { "font-size", "16.5px" },
    { "color", "var(--muted)" },
    { "max-width", "62ch" },
    { "margin", "0 0 26px" }
};

static const Decl raster[] = {
    { "display", "grid" },
    { "grid-template-columns", "minmax(0,1fr) 288px" },
    { "gap", "18px" },
    { "align-items", "start" }
};

static const Decl raster_eng[] = {
    { "grid-template-columns", "1fr" }
};

static const Decl buehne[] = {
    { "position", "relative" },
    { "background", "var(--buehne)" },
    { "border-radius", "14px" },
    { "overflow", "hidden" },
    { "min-height", "520px" },
    { "aspect-ratio", "16/11" }
};

static const Decl buehne_canvas[] = {
    { "display", "block" },
    { "width", "100%" },
    { "height", "100%" }
};

static const Decl knoepfe[] = {
    { "position", "absolute" },
    { "top", "14px" },
    { "right", "14px" },
    { "display", "flex" },
    { "gap", "8px" },
    { "z-index", "2" }
};

static const Decl button[] = {
    { "font", "inherit" },
    { "font-size", "14px" },
    { "font-weight", "650" },
    { "padding", "9px 14px" },
    { "border-radius", "9px" },
    { "border", "1px solid var(--line)" },
    { "background", "var(--panel)" },
    { "color", "var(--text)" },
    { "cursor", "pointer" }
};

static const Decl button_hover[] = {
    { "border-color", "var(--ac)" }
};

static const Decl button_gedrueckt[] = {
    { "background", "var(--ac)" },
    { "border-color", "var(--ac)" },
    { "color", "#fff" }
};

static const Decl karte[] = {
    { "background", "var(--panel)" },
    { "border", "1px solid var(--line)" },
    { "border-radius", "14px" },
    { "padding", "20px" }
};

static const Decl karte_h2[] = {
    { "font-size", "11px" },
    { "font-weight", "700" },
    { "letter-spacing", ".09em" },
    { "text-transform", "uppercase" },
    { "color", "var(--muted)" },
    { "margin", "0 0 12px" }
};

static const Decl karte_h3[] = {
    { "font-size", "23px" },
    { "margin", "0 0 4px" },
    { "letter-spacing", "-.02em" }
};

static const Decl karte_sub[] = {
    { "color", "var(--muted)" },
    { "margin", "0 0 18px" },
    { "font-size", "14.5px" }
};

static const Decl feld[] = {
    { "border-top", "1px solid var(--line)" },
    { "padding", "12px 0 0" },
    { "margin", "0 0 12px" }
};

static const Decl feld_dt[] = {
    { "font-size", "11px" },
    { "font-weight", "700" },
    { "letter-spacing", ".08em" },
    { "text-transform", "uppercase" },
    { "color", "var(--muted)" },
    { "margin", "0 0 3px" }
};

static const Decl feld_dd[] = {
    { "margin", "0" },
    { "font-weight", "650" }
};

static const Decl blaettern[] = {
    { "display", "flex" },
    { "gap", "8px" },
    { "margin-top", "16px" }
};

static const Decl blaettern_button[] = {
    { "flex", "1" },
    { "text-align", "center" },
    { "line-height", "1.25" },
    { "padding", "11px 8px" }
};

static const Decl legende[] = {
    { "display", "flex" },
    { "gap", "22px" },
    { "flex-wrap", "wrap" },
    { "margin", "16px 0 0" },
    { "font-size", "13.5px" },
    { "color", "var(--muted)" }
};

static const Decl legende_span[] = {
    { "display", "inline-flex" },
    { "align-items", "center" },
    { "gap", "9px" }
};

static const Decl strich[] = {
    { "width", "30px" },
    { "height", "0" },
    { "border-top-width", "3px" },
    { "border-top-style", "solid" },
    { "display", "inline-block" }
};

static const Decl fuss[] = {
    { "margin", "14px 0 0" },
    { "font-size", "13px" },
    { "color", "var(--muted)" },
    { "max-width", "80ch" }
};

static const Decl fehler[] = {
    { "padding", "40px" },
    { "text-align", "center" },
    { "color", "var(--muted)" }
};

static const Decl anker[] = {
    { "color", "var(--ac)" }
};

/* ---------- Regelgruppen ---------- */

static const Rule regeln_start[] = {
    RULE(":root", root_hell)
};

static const Rule regeln_dunkel[] = {
    RULE(":root", root_dunkel)
};

static const Rule regeln_mitte[] = {
    RULE("*", stern),
    RULE("body", body),
    RULE(".wrap", wrap),
    RULE(".technik", technik),
    RULE("h1", h1),
    RULE(".lede", lede),
    RULE(".raster", raster)
};

static const Rule regeln_eng[] = {
    RULE(".raster", raster_eng)
};

static const Rule regeln_rest[] = {
    RULE(".buehne", buehne),
    RULE(".buehne canvas", buehne_canvas),
    RULE(".knoepfe", knoepfe),
    RULE("button", button),
    RULE("button:hover", button_hover),
    RULE("button[aria-pressed=\"true\"]", button_gedrueckt),
    RULE(".karte", karte),
    RULE(".karte h2", karte_h2),
    RULE(".karte h3", karte_h3),
    RULE(".karte .sub", karte_sub),
    RULE(".feld", feld),
    RULE(".feld dt", feld_dt),
    RULE(".feld dd", feld_dd),
    RULE(".blaettern", blaettern),
    RULE(".blaettern button", blaettern_button),
    RULE(".legende", legende),
    RULE(".legende span", legende_span),
    RULE(".strich", strich),
    RULE(".fuss", fuss),
    RULE(".fehler", fehler),
    RULE("a", anker)
};

static const Block bloecke[] = {
    BLOCK(NULL, regeln_start),
    BLOCK("(prefers-color-scheme: dark)", regeln_dunkel),
    BLOCK(NULL, regeln_mitte),
    BLOCK("(max-width:880px)", regeln_eng),
    BLOCK(NULL, regeln_rest)
};

/* ---------- Hauptprogramm ---------- */

int main(int argc, char **argv)
{
    const char *pfad;
    FILE *f;
    size_t i;

    if (argc < 2) {
        fprintf(stderr, "Aufruf: %s <ausgabedatei>\n", argv[0]);
        return 1;
    }
    pfad = argv[1];

    f = fopen(pfad, "w");
    if (!f) {
        fprintf(stderr, "Kann '%s' nicht schreiben.\n", pfad);
        return 1;
    }

    fputs("/* abstraction-provenance: {\"artifact_sha256\": "
          "\"2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057\", "
          "\"source_sha256\": "
          "\"fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4\", "
          "\"target_language\": \"css\"} */\n", f);
    fputs("/* 3d.html — portiert nach css */\n", f);
    fputs("/* Quelle: html, Projects@secret-vault-public:public/3d.html */\n", f);
    fputs("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n", f);

    for (i = 0; i < N(bloecke); i++)
        emit_block(f, &bloecke[i]);

    fclose(f);
    return 0;
}
