// abstraction-provenance: {"artifact_sha256": "fa75642833c8d4aed5a1b69a9a5ec38c5af38180d687a9438b439f02290cc800", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "c"}
// TikTok-Live-Viewer.css — portiert nach c
// Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

typedef struct {
    const char *name;
    const char *value;
} Declaration;

typedef enum {
    RULE,
    CONTAINER
} NodeType;

typedef struct Node {
    NodeType type;
    const char *prelude;
    const Declaration *declarations;
    size_t declaration_count;
    const struct Node *children;
    size_t child_count;
} Node;

#define DECLARATIONS(name, ...) \
    static const Declaration name[] = { __VA_ARGS__ }

#define D(name, value) { name, value }
#define RULE_NODE(selector, decls) \
    { RULE, selector, decls, sizeof(decls) / sizeof((decls)[0]), NULL, 0 }
#define CONTAINER_NODE(prelude_, nodes) \
    { CONTAINER, prelude_, NULL, 0, nodes, sizeof(nodes) / sizeof((nodes)[0]) }

DECLARATIONS(root_dark,
    D("--bg", "#0f1115"),
    D("--card", "#171a21"),
    D("--line", "#262b36"),
    D("--text", "#f2f4f8"),
    D("--muted", "#9aa3b2"),
    D("--tt", "#fe2c55"),
    D("--ok", "#22c55e"),
    D("--warn", "#f59e0b"),
    D("color-scheme", "dark")
);

DECLARATIONS(root_light,
    D("--bg", "#f6f7f9"),
    D("--card", "#fff"),
    D("--line", "#e3e6ea"),
    D("--text", "#16191d"),
    D("--muted", "#6b7280")
);

DECLARATIONS(box_sizing, D("box-sizing", "border-box"));

DECLARATIONS(body_style,
    D("margin", "0"),
    D("background", "var(--bg)"),
    D("color", "var(--text)"),
    D("font", "15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif")
);

DECLARATIONS(wrap_style,
    D("max-width", "1180px"),
    D("margin", "0 auto"),
    D("padding", "16px")
);

DECLARATIONS(header_style,
    D("display", "flex"),
    D("gap", "12px"),
    D("align-items", "center"),
    D("flex-wrap", "wrap"),
    D("margin-bottom", "12px")
);

DECLARATIONS(h1_style,
    D("font-size", "17px"),
    D("margin", "0"),
    D("font-weight", "650")
);

DECLARATIONS(badge_style,
    D("display", "inline-flex"),
    D("align-items", "center"),
    D("gap", "6px"),
    D("font-size", "11.5px"),
    D("font-weight", "700"),
    D("padding", "3px 10px"),
    D("border-radius", "99px"),
    D("background", "#2a2f3a"),
    D("color", "var(--muted)")
);

DECLARATIONS(badge_live_style,
    D("background", "var(--tt)"),
    D("color", "#fff")
);

DECLARATIONS(badge_dot_style,
    D("width", "6px"),
    D("height", "6px"),
    D("border-radius", "50%"),
    D("background", "currentColor")
);

DECLARATIONS(badge_live_dot_style, D("animation", "pulse 1.6s infinite"));

DECLARATIONS(pulse_start_end, D("opacity", "1"));
DECLARATIONS(pulse_middle, D("opacity", ".25"));

DECLARATIONS(form_controls_style,
    D("font", "inherit"),
    D("border-radius", "8px"),
    D("border", "1px solid var(--line)"),
    D("background", "var(--card)"),
    D("color", "var(--text)"),
    D("padding", "9px 12px")
);

DECLARATIONS(input_style, D("min-width", "220px"));

DECLARATIONS(button_style,
    D("cursor", "pointer"),
    D("font-weight", "600")
);

DECLARATIONS(button_primary_style,
    D("background", "var(--tt)"),
    D("border-color", "var(--tt)"),
    D("color", "#fff")
);

DECLARATIONS(row_style,
    D("display", "flex"),
    D("gap", "8px"),
    D("flex-wrap", "wrap"),
    D("align-items", "center"),
    D("margin-bottom", "10px")
);

DECLARATIONS(grid_style,
    D("display", "grid"),
    D("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)"),
    D("gap", "14px")
);

DECLARATIONS(grid_narrow_style, D("grid-template-columns", "1fr"));

DECLARATIONS(card_style,
    D("background", "var(--card)"),
    D("border", "1px solid var(--line)"),
    D("border-radius", "12px"),
    D("padding", "14px")
);

DECLARATIONS(player_style,
    D("position", "relative"),
    D("width", "100%"),
    D("aspect-ratio", "9/16"),
    D("max-height", "80vh"),
    D("background", "#000"),
    D("border-radius", "12px"),
    D("overflow", "hidden"),
    D("border", "1px solid var(--line)")
);

DECLARATIONS(player_iframe_style,
    D("position", "absolute"),
    D("inset", "0"),
    D("width", "100%"),
    D("height", "100%"),
    D("border", "0")
);

DECLARATIONS(ph_style,
    D("position", "absolute"),
    D("inset", "0"),
    D("display", "flex"),
    D("flex-direction", "column"),
    D("gap", "10px"),
    D("align-items", "center"),
    D("justify-content", "center"),
    D("color", "var(--muted)"),
    D("text-align", "center"),
    D("padding", "26px")
);

DECLARATIONS(h2_style,
    D("font-size", "11.5px"),
    D("text-transform", "uppercase"),
    D("letter-spacing", ".05em"),
    D("color", "var(--muted)"),
    D("margin", "0 0 8px"),
    D("font-weight", "650")
);

DECLARATIONS(meta_style,
    D("color", "var(--muted)"),
    D("font-size", "13px")
);

DECLARATIONS(strong_style,
    D("color", "var(--text)"),
    D("font-weight", "600")
);

DECLARATIONS(stream_style,
    D("display", "flex"),
    D("gap", "10px"),
    D("padding", "6px 0"),
    D("border-bottom", "1px solid var(--line)"),
    D("font-size", "13px")
);

DECLARATIONS(stream_last_style, D("border-bottom", "0"));

DECLARATIONS(stream_when_style,
    D("color", "var(--muted)"),
    D("white-space", "nowrap"),
    D("font-variant-numeric", "tabular-nums")
);

DECLARATIONS(stream_t_style,
    D("flex", "1"),
    D("min-width", "0"),
    D("overflow", "hidden"),
    D("text-overflow", "ellipsis"),
    D("white-space", "nowrap")
);

DECLARATIONS(stream_now_style,
    D("color", "var(--tt)"),
    D("font-weight", "650")
);

DECLARATIONS(hint_style,
    D("font-size", "12.5px"),
    D("color", "var(--muted)"),
    D("line-height", "1.45"),
    D("margin-top", "10px")
);

DECLARATIONS(link_style, D("color", "var(--tt)"));
DECLARATIONS(link_hover_style, D("text-decoration", "underline"));

DECLARATIONS(code_style,
    D("background", "rgba(127, 127, 127, .15)"),
    D("padding", "1px 5px"),
    D("border-radius", "4px"),
    D("font-size", "12.5px"),
    D("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace")
);

static const Node light_scheme_nodes[] = {
    RULE_NODE(":root", root_light)
};

static const Node pulse_nodes[] = {
    RULE_NODE("0%, 100%", pulse_start_end),
    RULE_NODE("50%", pulse_middle)
};

static const Node narrow_nodes[] = {
    RULE_NODE(".grid", grid_narrow_style)
};

static const Node stylesheet[] = {
    RULE_NODE(":root", root_dark),
    CONTAINER_NODE("@media (prefers-color-scheme: light)", light_scheme_nodes),
    RULE_NODE("*", box_sizing),
    RULE_NODE("body", body_style),
    RULE_NODE(".wrap", wrap_style),
    RULE_NODE("header", header_style),
    RULE_NODE("h1", h1_style),
    RULE_NODE(".badge", badge_style),
    RULE_NODE(".badge.live", badge_live_style),
    RULE_NODE(".badge .dot", badge_dot_style),
    RULE_NODE(".badge.live .dot", badge_live_dot_style),
    CONTAINER_NODE("@keyframes pulse", pulse_nodes),
    RULE_NODE("input, select, button", form_controls_style),
    RULE_NODE("input", input_style),
    RULE_NODE("button", button_style),
    RULE_NODE("button.primary", button_primary_style),
    RULE_NODE(".row", row_style),
    RULE_NODE(".grid", grid_style),
    CONTAINER_NODE("@media (max-width: 900px)", narrow_nodes),
    RULE_NODE(".card", card_style),
    RULE_NODE(".player", player_style),
    RULE_NODE(".player iframe", player_iframe_style),
    RULE_NODE(".ph", ph_style),
    RULE_NODE("h2", h2_style),
    RULE_NODE(".meta", meta_style),
    RULE_NODE(".strong", strong_style),
    RULE_NODE(".stream", stream_style),
    RULE_NODE(".stream:last-child", stream_last_style),
    RULE_NODE(".stream .when", stream_when_style),
    RULE_NODE(".stream .t", stream_t_style),
    RULE_NODE(".stream.now", stream_now_style),
    RULE_NODE(".hint", hint_style),
    RULE_NODE("a", link_style),
    RULE_NODE("a:hover", link_hover_style),
    RULE_NODE("code", code_style)
};

static void write_indent(FILE *output, unsigned int indent)
{
    for (unsigned int i = 0; i < indent; ++i) {
        fputc(' ', output);
    }
}

static int write_nodes(FILE *output, const Node *nodes, size_t count,
                       unsigned int indent)
{
    for (size_t i = 0; i < count; ++i) {
        const Node *node = &nodes[i];

        write_indent(output, indent);
        fprintf(output, "%s {\n", node->prelude);

        if (node->type == RULE) {
            for (size_t j = 0; j < node->declaration_count; ++j) {
                write_indent(output, indent + 2);
                fprintf(output, "%s: %s;\n",
                        node->declarations[j].name,
                        node->declarations[j].value);
            }
        } else if (!write_nodes(output, node->children,
                                node->child_count, indent + 2)) {
            return 0;
        }

        write_indent(output, indent);
        fputs("}\n", output);

        if (ferror(output)) {
            return 0;
        }
    }

    return !ferror(output);
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <Ausgabedatei>\n", argv[0]);
        return EXIT_FAILURE;
    }

    FILE *output = fopen(argv[1], "w");
    if (output == NULL) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    fputs("/* abstraction-provenance: {\"artifact_sha256\": \"70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf\", \"source_sha256\": \"83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a\", \"target_language\": \"css\"} */\n"
          "/* TikTok-Live-Viewer.html — portiert nach css */\n"
          "/* Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html */\n"
          "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n",
          output);

    int success = !ferror(output) &&
                  write_nodes(output, stylesheet,
                              sizeof(stylesheet) / sizeof(stylesheet[0]), 0);

    if (fclose(output) != 0) {
        success = 0;
    }

    if (!success) {
        fprintf(stderr, "Fehler beim Schreiben der Ausgabedatei.\n");
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
