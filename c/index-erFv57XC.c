// abstraction-provenance: {"artifact_sha256": "37181d19bacbd18bf341d0b6f4f45b8ee10d4b4e31ff1443004102ef8cc38943", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "c"}
// index-erFv57XC.css — portiert nach c
// Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
// Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

/*
 * index-erFv57XC.css – Erzeugung des kompilierten Stylesheets in C.
 *
 * Aufruf:  ./index-erFv57XC <Ausgabedatei>
 *
 * Das Stylesheet wird nicht als monolithischer String abgelegt,
 * sondern strukturiert erzeugt: At-Import, Regelgruppen
 * (Selektor + Deklarationen), Keyframes, Media-Queries und die
 * Variablen des :root-Wurzelblocks werden als Daten modelliert
 * und von kleinen Emittern Byte fuer Byte in der Originalform
 * (minifiziert) herausgeschrieben.
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ------------------------------------------------------------------ */
/* Datenmodell                                                         */
/* ------------------------------------------------------------------ */

/* Eine gewoehnliche Regel: Selektor und Deklarationsliste. */
struct css_rule {
    const char *selector;
    const char *declarations;
};

/* Ein @keyframes-Block: Name und die Einzelframes ("50%{...}"). */
struct css_keyframes {
    const char *name;
    const char *frames;
};

/* Ein Media-Block: Query und die darin gueltigen Regeln. */
struct css_media {
    const char *query;
    const struct css_rule *rules;
    size_t rule_count;
};

/* Eine custom property im :root-Wurzelblock. */
struct css_var {
    const char *name;
    const char *value;
};

/* ------------------------------------------------------------------ */
/* Bausteine, die im Dokument mehrfach vorkommen                       */
/* ------------------------------------------------------------------ */

/* Die Tailwind-Grundvariablen, die auf *,:before,:after und ::backdrop
 * definiert werden. */
#define TW_VARS \
    "--tw-border-spacing-x: 0;" \
    "--tw-border-spacing-y: 0;" \
    "--tw-translate-x: 0;" \
    "--tw-translate-y: 0;" \
    "--tw-rotate: 0;" \
    "--tw-skew-x: 0;" \
    "--tw-skew-y: 0;" \
    "--tw-scale-x: 1;" \
    "--tw-scale-y: 1;" \
    "--tw-pan-x: ;" \
    "--tw-pan-y: ;" \
    "--tw-pinch-zoom: ;" \
    "--tw-scroll-snap-strictness: proximity;" \
    "--tw-gradient-from-position: ;" \
    "--tw-gradient-via-position: ;" \
    "--tw-gradient-to-position: ;" \
    "--tw-ordinal: ;" \
    "--tw-slashed-zero: ;" \
    "--tw-numeric-figure: ;" \
    "--tw-numeric-spacing: ;" \
    "--tw-numeric-fraction: ;" \
    "--tw-ring-inset: ;" \
    "--tw-ring-offset-width: 0px;" \
    "--tw-ring-offset-color: #fff;" \
    "--tw-ring-color: rgb(59 130 246 / .5);" \
    "--tw-ring-offset-shadow: 0 0 #0000;" \
    "--tw-ring-shadow: 0 0 #0000;" \
    "--tw-shadow: 0 0 #0000;" \
    "--tw-shadow-colored: 0 0 #0000;" \
    "--tw-blur: ;" \
    "--tw-brightness: ;" \
    "--tw-contrast: ;" \
    "--tw-grayscale: ;" \
    "--tw-hue-rotate: ;" \
    "--tw-invert: ;" \
    "--tw-saturate: ;" \
    "--tw-sepia: ;" \
    "--tw-drop-shadow: ;" \
    "--tw-backdrop-blur: ;" \
    "--tw-backdrop-brightness: ;" \
    "--tw-backdrop-contrast: ;" \
    "--tw-backdrop-grayscale: ;" \
    "--tw-backdrop-hue-rotate: ;" \
    "--tw-backdrop-invert: ;" \
    "--tw-backdrop-opacity: ;" \
    "--tw-backdrop-saturate: ;" \
    "--tw-backdrop-sepia: ;" \
    "--tw-contain-size: ;" \
    "--tw-contain-layout: ;" \
    "--tw-contain-paint: ;" \
    "--tw-contain-style: "

/* Der transform-Grundstock, den translate/rotate/scale-Klassen
 * gemeinsam benutzen. */
#define TW_XFORM \
    "transform:translate(var(--tw-translate-x),var(--tw-translate-y)) " \
    "rotate(var(--tw-rotate)) skew(var(--tw-skew-x)) " \
    "
