// abstraction-provenance: {"artifact_sha256": "c28c3a6ce4bf9523cad30b583c950f9e044cec0e835c36f6e19d43a87746c633", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "c"}
// artifact_template.css — portiert nach c
// Quelle: css, Projects@abstractions:css/artifact_template.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

typedef struct {
    const char *name;
    const char *value;
} Declaration;

typedef struct Block Block;

struct Block {
    const char *selector;
    const Declaration *declarations;
    size_t declaration_count;
    const Block *children;
    size_t child_count;
};

#define D(name, value) { name, value }
#define DECLS(array) array, sizeof(array) / sizeof((array)[0])
#define BLOCK(selector, array) { selector, DECLS(array), NULL, 0 }
#define GROUP(selector, array) { selector, NULL, 0, array, sizeof(array) / sizeof((array)[0]) }

static const Declaration root_declarations[] = {
    D("--bg", "#ffffff"),
    D("--soft", "#f6f7f9"),
    D("--line", "#e3e6ea"),
    D("--text", "#16191d"),
    D("--muted", "#6b7280"),
    D("--accent", "#2481cc"),
    D("--accent-soft", "#e8f2fb"),
    D("--discord", "#5865f2"),
    D("--discord-soft", "#eceefe"),
    D("--ok", "#15803d"),
    D("--ok-soft", "#e7f6ec"),
    D("--err", "#b91c1c"),
    D("--err-soft", "#fdeceb"),
    D("--warn", "#b45309"),
    D("--warn-soft", "#fdf3e3"),
    D("color-scheme", "light")
};

static const Declaration universal_declarations[] = {
    D("box-sizing", "border-box")
};

static const Declaration body_declarations[] = {
    D("margin", "0"),
    D("background", "var(--bg)"),
    D("color", "var(--text)"),
    D("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
};

static const Declaration wrap_declarations[] = {
    D("max-width", "940px"),
    D("margin", "0 auto"),
    D("padding", "4px 2px 40px")
};

static const Declaration h1_declarations[] = {
    D("font-size", "20px"),
    D("margin", "0 0 4px")
};

static const Declaration h2_declarations[] = {
    D("font-size", "14px"),
    D("margin", "26px 0 10px"),
    D("text-transform", "uppercase"),
    D("letter-spacing", ".05em"),
    D("color", "var(--muted)"),
    D("font-weight", "650")
};

static const Declaration sub_declarations[] = {
    D("color", "var(--muted)"),
    D("font-size", "13px"),
    D("margin", "0 0 12px")
};

static const Declaration bar_declarations[] = {
    D("display", "flex"),
    D("gap", "8px"),
    D("flex-wrap", "wrap"),
    D("align-items", "center"),
    D("margin", "12px 0 6px")
};

static const Declaration select_input_declarations[] = {
    D("font", "inherit"),
    D("border", "1px solid var(--line)"),
    D("border-radius", "8px"),
    D("padding", "7px 10px"),
    D("background", "var(--bg)"),
    D("color", "var(--text)")
};

static const Declaration button_declarations[] = {
    D("font", "inherit"),
    D("font-weight", "600"),
    D("border", "1px solid var(--line)"),
    D("background", "var(--bg)"),
    D("color", "var(--text)"),
    D("border-radius", "8px"),
    D("padding", "7px 13px"),
    D("cursor", "pointer")
};

static const Declaration button_primary_declarations[] = {
    D("background", "var(--accent)"),
    D("border-color", "var(--accent)"),
    D("color", "#fff")
};

static const Declaration button_disabled_declarations[] = {
    D("opacity", ".55"),
    D("cursor", "default")
};

static const Declaration live_declarations[] = {
    D("display", "inline-flex"),
    D("align-items", "center"),
    D("gap", "7px"),
    D("font-size", "12.5px"),
    D("color", "var(--muted)"),
    D("font-weight", "600")
};

static const Declaration dot_declarations[] = {
    D("width", "9px"),
    D("height", "9px"),
    D("border-radius", "50%"),
    D("background", "var(--ok)"),
    D("animation", "pulse 1.8s infinite")
};

static const Declaration dot_paused_declarations[] = {
    D("background", "var(--muted)"),
    D("animation", "none")
};

static const Declaration dot_err_declarations[] = {
    D("background", "var(--err)"),
    D("animation", "none")
};

static const Declaration pulse_start_declarations[] = {
    D("opacity", "1")
};

static const Declaration pulse_middle_declarations[] = {
    D("opacity", ".3")
};

static const Block pulse_start_blocks[] = {
    BLOCK("0%,100%", pulse_start_declarations)
};

static const Block pulse_middle_blocks[] = {
    BLOCK("50%", pulse_middle_declarations)
};

static const Declaration chips_declarations[] = {
    D("display", "flex"),
    D("gap", "6px"),
    D("flex-wrap", "wrap"),
    D("margin", "8px 0 4px")
};

static const Declaration chip_declarations[] = {
    D("font-size", "11.5px"),
    D("padding", "3px 9px"),
    D("border-radius", "99px"),
    D("background", "var(--ok-soft)"),
    D("color", "var(--ok)"),
    D("font-weight", "650")
};

static const Declaration chip_off_declarations[] = {
    D("background", "var(--soft)"),
    D("color", "var(--muted)")
};

static const Declaration chip_mode_declarations[] = {
    D("background", "var(--accent-soft)"),
    D("color", "var(--accent)")
};

static const Declaration chip_warn_declarations[] = {
    D("background", "var(--warn-soft)"),
    D("color", "var(--warn)")
};

static const Declaration card_declarations[] = {
    D("border", "1px solid var(--line)"),
    D("border-radius", "12px"),
    D("padding", "14px 16px"),
    D("margin-bottom", "10px")
};

static const Declaration head_declarations[] = {
    D("display", "flex"),
    D("gap", "11px"),
    D("align-items", "flex-start")
};

static const Declaration avatar_declarations[] = {
    D("width", "38px"),
    D("height", "38px"),
    D("border-radius", "50%"),
    D("object-fit", "cover"),
    D("background", "var(--soft)"),
    D("flex", "none")
};

static const Declaration title_declarations[] = {
    D("font-weight", "650"),
    D("font-size", "15px"),
    D("display", "flex"),
    D("gap", "7px"),
    D("align-items", "center"),
    D("flex-wrap", "wrap")
};

static const Declaration meta_declarations[] = {
    D("color", "var(--muted)"),
    D("font-size", "12.5px"),
    D("margin-top", "2px")
};

static const Declaration desc_declarations[] = {
    D("font-size", "13.5px"),
    D("margin-top", "7px"),
    D("white-space", "pre-wrap")
};

static const Declaration tag_declarations[] = {
    D("font-size", "11px"),
    D("padding", "2px 7px"),
    D("border-radius", "5px"),
    D("background", "var(--soft)"),
    D("color", "var(--muted)"),
    D("font-weight", "650")
};

static const Declaration tag_tg_declarations[] = {
    D("background", "var(--accent-soft)"),
    D("color", "var(--accent)")
};

static const Declaration tag_dc_declarations[] = {
    D("background", "var(--discord-soft)"),
    D("color", "var(--discord)")
};

static const Declaration tag_ok_declarations[] = {
    D("background", "var(--ok-soft)"),
    D("color", "var(--ok)")
};

static const Declaration tag_no_declarations[] = {
    D("background", "var(--err-soft)"),
    D("color", "var(--err)")
};

static const Declaration score_declarations[] = {
    D("font-variant-numeric", "tabular-nums"),
    D("font-size", "11.5px"),
    D("color", "var(--muted)"),
    D("border", "1px solid var(--line)"),
    D("border-radius", "5px"),
    D("padding", "1px 6px")
};

static const Declaration stream_declarations[] = {
    D("max-height", "430px"),
    D("overflow", "auto"),
    D("border", "1px solid var(--line)"),
    D("border-radius", "10px"),
    D("padding", "4px 12px"),
    D("margin-top", "11px"),
    D("background", "var(--soft)")
};

static const Declaration post_declarations[] = {
    D("border-left", "3px solid var(--accent-soft)"),
    D("padding", "6px 0 6px 11px"),
    D("margin", "9px 0"),
    D("background", "var(--bg)"),
    D("border-radius", "0 6px 6px 0"),
    D("padding-right", "8px")
};

static const Declaration post_fresh_declarations[] = {
    D("border-left-color", "var(--ok)"),
    D("background", "#f3fbf5")
};

static const Declaration when_declarations[] = {
    D("color", "var(--muted)"),
    D("font-size", "12px")
};

static const Declaration txt_declarations[] = {
    D("font-size", "13.5px"),
    D("white-space", "pre-wrap"),
    D("margin-top", "3px"),
    D("word-break", "break-word")
};

static const Declaration reac_declarations[] = {
    D("font-size", "12px"),
    D("color", "var(--muted)"),
    D("margin-top", "4px")
};

static const Declaration new_badge_declarations[] = {
    D("background", "var(--ok)"),
    D("color", "#fff"),
    D("font-size", "10.5px"),
    D("font-weight", "700"),
    D("padding", "1px 6px"),
    D("border-radius", "4px"),
    D("margin-left", "6px")
};

static const Declaration empty_declarations[] = {
    D("color", "var(--muted)"),
    D("border", "1px dashed var(--line)"),
    D("border-radius", "10px"),
    D("padding", "16px"),
    D("text-align", "center"),
    D("font-size", "13.5px")
};

static const Declaration errbox_declarations[] = {
    D("background", "var(--err-soft)"),
    D("border", "1px solid #f5c6c2"),
    D("color", "var(--err)"),
    D("padding", "9px 12px"),
    D("border-radius", "8px"),
    D("font-size", "13px"),
    D("margin-top", "8px")
};

static const Declaration note_declarations[] = {
    D("background", "var(--soft)"),
    D("border", "1px solid var(--line)"),
    D("border-radius", "10px"),
    D("padding", "12px 14px"),
    D("font-size", "13.5px"),
    D("color", "var(--muted)"),
    D("margin-top", "18px")
};

static const Declaration note_b_declarations[] = {
    D("color", "var(--text)")
};

static const Declaration code_declarations[] = {
    D("background", "var(--soft)"),
    D("padding", "1px 5px"),
    D("border-radius", "4px"),
    D("font-size", "12.5px"),
    D("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace")
};

static const Declaration a_declarations[] = {
    D("color", "var(--accent)"),
    D("text-decoration", "none")
};

static const Declaration a_hover_declarations[] = {
    D("text-decoration", "underline")
};

static const Declaration details_declarations[] = {
    D("margin-top", "20px"),
    D("border", "1px solid var(--line)"),
    D("border-radius", "12px"),
    D("padding", "12px 14px")
};

static const Declaration summary_declarations[] = {
    D("cursor", "pointer"),
    D("font-weight", "650"),
    D("font-size", "14px")
};

static const Block keyframe_blocks[] = {
    BLOCK("0%,100%", pulse_start_declarations),
    BLOCK("50%", pulse_middle_declarations)
};

static const Block stylesheet[] = {
    BLOCK(":root", root_declarations),
    BLOCK("*", universal_declarations),
    BLOCK("body", body_declarations),
    BLOCK(".wrap", wrap_declarations),
    BLOCK("h1", h1_declarations),
    BLOCK("h2", h2_declarations),
    BLOCK(".sub", sub_declarations),
    BLOCK(".bar", bar_declarations),
    BLOCK("select,input", select_input_declarations),
    BLOCK("button", button_declarations),
    BLOCK("button.primary", button_primary_declarations),
    BLOCK("button:disabled", button_disabled_declarations),
    BLOCK(".live", live_declarations),
    BLOCK(".dot", dot_declarations),
    BLOCK(".dot.paused", dot_paused_declarations),
    BLOCK(".dot.err", dot_err_declarations),
    GROUP("@keyframes pulse", keyframe_blocks),
    BLOCK(".chips", chips_declarations),
    BLOCK(".chip", chip_declarations),
    BLOCK(".chip.off", chip_off_declarations),
    BLOCK(".chip.mode", chip_mode_declarations),
    BLOCK(".chip.warn", chip_warn_declarations),
    BLOCK(".card", card_declarations),
    BLOCK(".head", head_declarations),
    BLOCK(".avatar", avatar_declarations),
    BLOCK(".title", title_declarations),
    BLOCK(".meta", meta_declarations),
    BLOCK(".desc", desc_declarations),
    BLOCK(".tag", tag_declarations),
    BLOCK(".tag.tg", tag_tg_declarations),
    BLOCK(".tag.dc", tag_dc_declarations),
    BLOCK(".tag.ok", tag_ok_declarations),
    BLOCK(".tag.no", tag_no_declarations),
    BLOCK(".score", score_declarations),
    BLOCK(".stream", stream_declarations),
    BLOCK(".post", post_declarations),
    BLOCK(".post.fresh", post_fresh_declarations),
    BLOCK(".when", when_declarations),
    BLOCK(".txt", txt_declarations),
    BLOCK(".reac", reac_declarations),
    BLOCK(".new-badge", new_badge_declarations),
    BLOCK(".empty", empty_declarations),
    BLOCK(".errbox", errbox_declarations),
    BLOCK(".note", note_declarations),
    BLOCK(".note b", note_b_declarations),
    BLOCK("code", code_declarations),
    BLOCK("a", a_declarations),
    BLOCK("a:hover", a_hover_declarations),
    BLOCK("details", details_declarations),
    BLOCK("summary", summary_declarations)
};

static int write_indent(FILE *out, unsigned int depth)
{
    for (unsigned int i = 0; i < depth * 2; ++i) {
        if (fputc(' ', out) == EOF) {
            return -1;
        }
    }
    return 0;
}

static int write_block(FILE *out, const Block *block, unsigned int depth)
{
    if (write_indent(out, depth) != 0 ||
        fprintf(out, "%s{\n", block->selector) < 0) {
        return -1;
    }

    for (size_t i = 0; i < block->declaration_count; ++i) {
        const Declaration *declaration = &block->declarations[i];
        if (write_indent(out, depth + 1) != 0 ||
            fprintf(out, "%s:%s;\n", declaration->name, declaration->value) < 0) {
            return -1;
        }
    }

    for (size_t i = 0; i < block->child_count; ++i) {
        if (write_block(out, &block->children[i], depth + 1) != 0) {
            return -1;
        }
    }

    if (write_indent(out, depth) != 0 || fputs("}\n", out) == EOF) {
        return -1;
    }

    return 0;
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output-file>\n", argv[0]);
        return EXIT_FAILURE;
    }

    FILE *out = fopen(argv[1], "wb");
    if (out == NULL) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    int failed = fputs(
        "/* abstraction-provenance: {\"artifact_sha256\": "
        "\"52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba\", "
        "\"source_sha256\": "
        "\"16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0\", "
        "\"target_language\": \"css\"} */\n"
        "/* artifact_template.html — portiert nach css */\n"
        "/* Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html */\n"
        "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n",
        out) == EOF;

    for (size_t i = 0; !failed && i < sizeof(stylesheet) / sizeof(stylesheet[0]); ++i) {
        if (write_block(out, &stylesheet[i], 0) != 0) {
            failed = 1;
        }
    }

    if (fclose(out) != 0) {
        failed = 1;
    }

    if (failed) {
        fprintf(stderr, "Error writing output file: %s\n", argv[1]);
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
