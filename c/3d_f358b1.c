// abstraction-provenance: {"artifact_sha256": "9e8c14a8331860e0c9f5cf3c0b283cccbe112e06942014ea368ea1f0dc5496b6", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "c"}
// 3d_f358b1.css — portiert nach c
// Quelle: css, Projects@abstractions:css/3d_f358b1.css
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

typedef struct {
    const char *property;
    const char *value;
} Declaration;

typedef struct {
    const char *selector;
    const Declaration *declarations;
    size_t declaration_count;
} Rule;

#define DECLARATION_COUNT(array) (sizeof(array) / sizeof((array)[0]))

static void emit_indent(FILE *output, unsigned int level)
{
    while (level-- > 0) {
        fputs("  ", output);
    }
}

static void emit_rule(FILE *output, const Rule *rule, unsigned int indent)
{
    emit_indent(output, indent);
    fprintf(output, "%s{\n", rule->selector);

    for (size_t i = 0; i < rule->declaration_count; ++i) {
        emit_indent(output, indent + 1);
        fprintf(output, "%s:%s;\n",
                rule->declarations[i].property,
                rule->declarations[i].value);
    }

    emit_indent(output, indent);
    fputs("}\n", output);
}

int main(int argc, char *argv[])
{
    if (argc != 2) {
        fprintf(stderr, "Usage: %s output.css\n", argv[0]);
        return 1;
    }

    FILE *output = fopen(argv[1], "w");
    if (output == NULL) {
        perror(argv[1]);
        return 1;
    }

    static const Declaration root_declarations[] = {
        {"--bg", "#fbfaf7"},
        {"--panel", "#fff"},
        {"--line", "#e6e3dc"},
        {"--text", "#16191d"},
        {"--muted", "#5f6773"},
        {"--ac", "#2481cc"},
        {"--buehne", "#0e1420"},
        {"--buehne-line", "#1d2739"},
        {"color-scheme", "light"}
    };

    static const Declaration dark_root_declarations[] = {
        {"--bg", "#0f1115"},
        {"--panel", "#171a21"},
        {"--line", "#262b36"},
        {"--text", "#f2f4f8"},
        {"--muted", "#9aa3b2"},
        {"color-scheme", "dark"}
    };

    static const Declaration universal_declarations[] = {
        {"box-sizing", "border-box"}
    };

    static const Declaration body_declarations[] = {
        {"margin", "0"},
        {"background", "var(--bg)"},
        {"color", "var(--text)"},
        {"font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"}
    };

    static const Declaration wrap_declarations[] = {
        {"max-width", "1240px"},
        {"margin", "0 auto"},
        {"padding", "34px 22px 60px"}
    };

    static const Declaration technik_declarations[] = {
        {"font-size", "12px"},
        {"font-weight", "700"},
        {"letter-spacing", ".1em"},
        {"text-transform", "uppercase"},
        {"color", "var(--ac)"},
        {"margin", "0 0 10px"}
    };

    static const Declaration h1_declarations[] = {
        {"font-size", "clamp(30px,5vw,52px)"},
        {"line-height", "1.05"},
        {"margin", "0 0 14px"},
        {"letter-spacing", "-.03em"}
    };

    static const Declaration lede_declarations[] = {
        {"font-size", "16.5px"},
        {"color", "var(--muted)"},
        {"max-width", "62ch"},
        {"margin", "0 0 26px"}
    };

    static const Declaration raster_declarations[] = {
        {"display", "grid"},
        {"grid-template-columns", "minmax(0,1fr) 288px"},
        {"gap", "18px"},
        {"align-items", "start"}
    };

    static const Declaration raster_small_declarations[] = {
        {"grid-template-columns", "1fr"}
    };

    static const Declaration buehne_declarations[] = {
        {"position", "relative"},
        {"background", "var(--buehne)"},
        {"border-radius", "14px"},
        {"overflow", "hidden"},
        {"min-height", "520px"},
        {"aspect-ratio", "16/11"}
    };

    static const Declaration canvas_declarations[] = {
        {"display", "block"},
        {"width", "100%"},
        {"height", "100%"}
    };

    static const Declaration knoepfe_declarations[] = {
        {"position", "absolute"},
        {"top", "14px"},
        {"right", "14px"},
        {"display", "flex"},
        {"gap", "8px"},
        {"z-index", "2"}
    };

    static const Declaration button_declarations[] = {
        {"font", "inherit"},
        {"font-size", "14px"},
        {"font-weight", "650"},
        {"padding", "9px 14px"},
        {"border-radius", "9px"},
        {"border", "1px solid var(--line)"},
        {"background", "var(--panel)"},
        {"color", "var(--text)"},
        {"cursor", "pointer"}
    };

    static const Declaration button_hover_declarations[] = {
        {"border-color", "var(--ac)"}
    };

    static const Declaration button_pressed_declarations[] = {
        {"background", "var(--ac)"},
        {"border-color", "var(--ac)"},
        {"color", "#fff"}
    };

    static const Declaration karte_declarations[] = {
        {"background", "var(--panel)"},
        {"border", "1px solid var(--line)"},
        {"border-radius", "14px"},
        {"padding", "20px"}
    };

    static const Declaration karte_h2_declarations[] = {
        {"font-size", "11px"},
        {"font-weight", "700"},
        {"letter-spacing", ".09em"},
        {"text-transform", "uppercase"},
        {"color", "var(--muted)"},
        {"margin", "0 0 12px"}
    };

    static const Declaration karte_h3_declarations[] = {
        {"font-size", "23px"},
        {"margin", "0 0 4px"},
        {"letter-spacing", "-.02em"}
    };

    static const Declaration karte_sub_declarations[] = {
        {"color", "var(--muted)"},
        {"margin", "0 0 18px"},
        {"font-size", "14.5px"}
    };

    static const Declaration feld_declarations[] = {
        {"border-top", "1px solid var(--line)"},
        {"padding", "12px 0 0"},
        {"margin", "0 0 12px"}
    };

    static const Declaration feld_dt_declarations[] = {
        {"font-size", "11px"},
        {"font-weight", "700"},
        {"letter-spacing", ".08em"},
        {"text-transform", "uppercase"},
        {"color", "var(--muted)"},
        {"margin", "0 0 3px"}
    };

    static const Declaration feld_dd_declarations[] = {
        {"margin", "0"},
        {"font-weight", "650"}
    };

    static const Declaration blaettern_declarations[] = {
        {"display", "flex"},
        {"gap", "8px"},
        {"margin-top", "16px"}
    };

    static const Declaration blaettern_button_declarations[] = {
        {"flex", "1"},
        {"text-align", "center"},
        {"line-height", "1.25"},
        {"padding", "11px 8px"}
    };

    static const Declaration legende_declarations[] = {
        {"display", "flex"},
        {"gap", "22px"},
        {"flex-wrap", "wrap"},
        {"margin", "16px 0 0"},
        {"font-size", "13.5px"},
        {"color", "var(--muted)"}
    };

    static const Declaration legende_span_declarations[] = {
        {"display", "inline-flex"},
        {"align-items", "center"},
        {"gap", "9px"}
    };

    static const Declaration strich_declarations[] = {
        {"width", "30px"},
        {"height", "0"},
        {"border-top-width", "3px"},
        {"border-top-style", "solid"},
        {"display", "inline-block"}
    };

    static const Declaration fuss_declarations[] = {
        {"margin", "14px 0 0"},
        {"font-size", "13px"},
        {"color", "var(--muted)"},
        {"max-width", "80ch"}
    };

    static const Declaration fehler_declarations[] = {
        {"padding", "40px"},
        {"text-align", "center"},
        {"color", "var(--muted)"}
    };

    static const Declaration a_declarations[] = {
        {"color", "var(--ac)"}
    };

    static const Rule main_rules[] = {
        {":root", root_declarations, DECLARATION_COUNT(root_declarations)},
        {"*", universal_declarations, DECLARATION_COUNT(universal_declarations)},
        {"body", body_declarations, DECLARATION_COUNT(body_declarations)},
        {".wrap", wrap_declarations, DECLARATION_COUNT(wrap_declarations)},
        {".technik", technik_declarations, DECLARATION_COUNT(technik_declarations)},
        {"h1", h1_declarations, DECLARATION_COUNT(h1_declarations)},
        {".lede", lede_declarations, DECLARATION_COUNT(lede_declarations)},
        {".raster", raster_declarations, DECLARATION_COUNT(raster_declarations)},
        {".buehne", buehne_declarations, DECLARATION_COUNT(buehne_declarations)},
        {".buehne canvas", canvas_declarations, DECLARATION_COUNT(canvas_declarations)},
        {".knoepfe", knoepfe_declarations, DECLARATION_COUNT(knoepfe_declarations)},
        {"button", button_declarations, DECLARATION_COUNT(button_declarations)},
        {"button:hover", button_hover_declarations, DECLARATION_COUNT(button_hover_declarations)},
        {"button[aria-pressed=\"true\"]", button_pressed_declarations, DECLARATION_COUNT(button_pressed_declarations)},
        {".karte", karte_declarations, DECLARATION_COUNT(karte_declarations)},
        {".karte h2", karte_h2_declarations, DECLARATION_COUNT(karte_h2_declarations)},
        {".karte h3", karte_h3_declarations, DECLARATION_COUNT(karte_h3_declarations)},
        {".karte .sub", karte_sub_declarations, DECLARATION_COUNT(karte_sub_declarations)},
        {".feld", feld_declarations, DECLARATION_COUNT(feld_declarations)},
        {".feld dt", feld_dt_declarations, DECLARATION_COUNT(feld_dt_declarations)},
        {".feld dd", feld_dd_declarations, DECLARATION_COUNT(feld_dd_declarations)},
        {".blaettern", blaettern_declarations, DECLARATION_COUNT(blaettern_declarations)},
        {".blaettern button", blaettern_button_declarations, DECLARATION_COUNT(blaettern_button_declarations)},
        {".legende", legende_declarations, DECLARATION_COUNT(legende_declarations)},
        {".legende span", legende_span_declarations, DECLARATION_COUNT(legende_span_declarations)},
        {".strich", strich_declarations, DECLARATION_COUNT(strich_declarations)},
        {".fuss", fuss_declarations, DECLARATION_COUNT(fuss_declarations)},
        {".fehler", fehler_declarations, DECLARATION_COUNT(fehler_declarations)},
        {"a", a_declarations, DECLARATION_COUNT(a_declarations)}
    };

    fputs("/* abstraction-provenance: {\"artifact_sha256\": \"b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6\", \"source_sha256\": \"f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9\", \"target_language\": \"css\"} */\n"
          "/* 3d.html — portiert nach css */\n"
          "/* Quelle: html, Projects@Telegram-Monitor:public/3d.html */\n"
          "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n",
          output);

    for (size_t i = 0; i < 8; ++i) {
        emit_rule(output, &main_rules[i], 0);
        fputc('\n', output);
    }

    fputs("@media (prefers-color-scheme: dark){\n", output);
    Rule dark_root = {":root", dark_root_declarations,
                      DECLARATION_COUNT(dark_root_declarations)};
    emit_rule(output, &dark_root, 1);
    fputs("}\n\n", output);

    for (size_t i = 8; i < DECLARATION_COUNT(main_rules); ++i) {
        emit_rule(output, &main_rules[i], 0);
        fputc('\n', output);
    }

    fputs("@media (max-width:880px){\n", output);
    Rule small_raster = {".raster", raster_small_declarations,
                         DECLARATION_COUNT(raster_small_declarations)};
    emit_rule(output, &small_raster, 1);
    fputs("}\n", output);

    if (ferror(output)) {
        fprintf(stderr, "Error writing to %s\n", argv[1]);
        fclose(output);
        return 1;
    }

    if (fclose(output) != 0) {
        perror(argv[1]);
        return 1;
    }

    return 0;
}
