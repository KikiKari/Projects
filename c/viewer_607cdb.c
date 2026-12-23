// abstraction-provenance: {"artifact_sha256": "f3484007d1f142df456b53cb5469b4ab917357670efaa501214ebf14d6040cee", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "c"}
// viewer.css — portiert nach c
// Quelle: css, Projects@abstractions:css/viewer.css
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    FILE *fp;
    int indent;
} CSSWriter;

static void css_init(CSSWriter *w, FILE *fp) {
    w->fp = fp;
    w->indent = 0;
}

static void css_indent(CSSWriter *w) {
    for (int i = 0; i < w->indent; i++) fprintf(w->fp, "  ");
}

static void css_write_rule(CSSWriter *w, const char *selector, const char *declarations) {
    css_indent(w);
    fprintf(w->fp, "%s {\n", selector);
    w->indent++;
    css_indent(w);
    fprintf(w->fp, "%s\n", declarations);
    w->indent--;
    css_indent(w);
    fprintf(w->fp, "}\n\n");
}

static void css_write_at_rule(CSSWriter *w, const char *at_rule, const char *body) {
    css_indent(w);
    fprintf(w->fp, "%s {\n", at_rule);
    w->indent++;
    css_indent(w);
    fprintf(w->fp, "%s\n", body);
    w->indent--;
    css_indent(w);
    fprintf(w->fp, "}\n\n");
}

static void css_write_keyframes(CSSWriter *w, const char *name, const char *frames) {
    css_indent(w);
    fprintf(w->fp, "@keyframes %s {\n", name);
    w->indent++;
    css_indent(w);
    fprintf(w->fp, "%s\n", frames);
    w->indent--;
    css_indent(w);
    fprintf(w->fp, "}\n\n");
}

static void css_write_media(CSSWriter *w, const char *condition, const char *content) {
    css_indent(w);
    fprintf(w->fp, "@media %s {\n", condition);
    w->indent++;
    fprintf(w->fp, "%s", content);
    w->indent--;
    css_indent(w);
    fprintf(w->fp, "}\n\n");
}

static char* join_decls(const char **decls, size_t count) {
    size_t total = 1;
    for (size_t i = 0; i < count; i++) total += strlen(decls[i]) + 1;
    char *buf = malloc(total);
    buf[0] = '\0';
    for (size_t i = 0; i < count; i++) {
        strcat(buf, decls[i]);
        if (i + 1 < count) strcat(buf, "\n");
    }
    return buf;
}

static void write_root_vars(CSSWriter *w) {
    const char *decls[] = {
        "--bg: #0f1115;",
        "--card: #171a21;",
        "--line: #262b36;",
        "--text: #f2f4f8;",
        "--muted: #9aa3b2;",
        "--tt: #fe2c55;",
        "--ok: #22c55e;",
        "--warn: #f59e0b;",
        "color-scheme: dark;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ":root", joined);
    free(joined);
}

static void write_media_light(CSSWriter *w) {
    const char *decls[] = {
        "--bg: #f6f7f9;",
        "--card: #fff;",
        "--line: #e3e6ea;",
        "--text: #16191d;",
        "--muted: #6b7280;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_media(w, "(prefers-color-scheme: light)", joined);
    free(joined);
}

static void write_universal(CSSWriter *w) {
    css_write_rule(w, "*", "box-sizing: border-box;");
}

static void write_body(CSSWriter *w) {
    const char *decls[] = {
        "margin: 0;",
        "background: var(--bg);",
        "color: var(--text);",
        "font: 15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "body", joined);
    free(joined);
}

static void write_wrap(CSSWriter *w) {
    const char *decls[] = {
        "max-width: 1180px;",
        "margin: 0 auto;",
        "padding: 16px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".wrap", joined);
    free(joined);
}

static void write_header(CSSWriter *w) {
    const char *decls[] = {
        "display: flex;",
        "gap: 12px;",
        "align-items: center;",
        "flex-wrap: wrap;",
        "margin-bottom: 12px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "header", joined);
    free(joined);
}

static void write_h1(CSSWriter *w) {
    const char *decls[] = {
        "font-size: 17px;",
        "margin: 0;",
        "font-weight: 650;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "h1", joined);
    free(joined);
}

static void write_badge(CSSWriter *w) {
    const char *decls[] = {
        "display: inline-flex;",
        "align-items: center;",
        "gap: 6px;",
        "font-size: 11.5px;",
        "font-weight: 700;",
        "padding: 3px 10px;",
        "border-radius: 99px;",
        "background: #2a2f3a;",
        "color: var(--muted);"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".badge", joined);
    free(joined);
}

static void write_badge_live(CSSWriter *w) {
    const char *decls[] = {
        "background: var(--tt);",
        "color: #fff;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".badge.live", joined);
    free(joined);
}

static void write_badge_dot(CSSWriter *w) {
    const char *decls[] = {
        "width: 6px;",
        "height: 6px;",
        "border-radius: 50%;",
        "background: currentColor;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".badge .dot", joined);
    free(joined);
}

static void write_badge_live_dot(CSSWriter *w) {
    css_write_rule(w, ".badge.live .dot", "animation: pulse 1.6s infinite;");
}

static void write_keyframes_pulse(CSSWriter *w) {
    const char *frames = "0%, 100% {\n    opacity: 1;\n  }\n  50% {\n    opacity: .25;\n  }";
    css_write_keyframes(w, "pulse", frames);
}

static void write_form_elements(CSSWriter *w) {
    const char *decls[] = {
        "font: inherit;",
        "border-radius: 8px;",
        "border: 1px solid var(--line);",
        "background: var(--card);",
        "color: var(--text);",
        "padding: 9px 12px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "input, select, button", joined);
    free(joined);
}

static void write_input(CSSWriter *w) {
    css_write_rule(w, "input", "min-width: 220px;");
}

static void write_button(CSSWriter *w) {
    const char *decls[] = {
        "cursor: pointer;",
        "font-weight: 600;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "button", joined);
    free(joined);
}

static void write_button_primary(CSSWriter *w) {
    const char *decls[] = {
        "background: var(--tt);",
        "border-color: var(--tt);",
        "color: #fff;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "button.primary", joined);
    free(joined);
}

static void write_row(CSSWriter *w) {
    const char *decls[] = {
        "display: flex;",
        "gap: 8px;",
        "flex-wrap: wrap;",
        "align-items: center;",
        "margin-bottom: 10px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".row", joined);
    free(joined);
}

static void write_grid(CSSWriter *w) {
    const char *decls[] = {
        "display: grid;",
        "grid-template-columns: minmax(0, 2fr) minmax(280px, 1fr);",
        "gap: 14px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".grid", joined);
    free(joined);
}

static void write_grid_media(CSSWriter *w) {
    css_write_media(w, "(max-width: 900px)", "  .grid {\n    grid-template-columns: 1fr;\n  }\n");
}

static void write_card(CSSWriter *w) {
    const char *decls[] = {
        "background: var(--card);",
        "border: 1px solid var(--line);",
        "border-radius: 12px;",
        "padding: 14px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".card", joined);
    free(joined);
}

static void write_player(CSSWriter *w) {
    const char *decls[] = {
        "position: relative;",
        "width: 100%;",
        "aspect-ratio: 9/16;",
        "max-height: 80vh;",
        "background: #000;",
        "border-radius: 12px;",
        "overflow: hidden;",
        "border: 1px solid var(--line);"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".player", joined);
    free(joined);
}

static void write_player_iframe(CSSWriter *w) {
    const char *decls[] = {
        "position: absolute;",
        "inset: 0;",
        "width: 100%;",
        "height: 100%;",
        "border: 0;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".player iframe", joined);
    free(joined);
}

static void write_ph(CSSWriter *w) {
    const char *decls[] = {
        "position: absolute;",
        "inset: 0;",
        "display: flex;",
        "flex-direction: column;",
        "gap: 10px;",
        "align-items: center;",
        "justify-content: center;",
        "color: var(--muted);",
        "text-align: center;",
        "padding: 26px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".ph", joined);
    free(joined);
}

static void write_h2(CSSWriter *w) {
    const char *decls[] = {
        "font-size: 11.5px;",
        "text-transform: uppercase;",
        "letter-spacing: .05em;",
        "color: var(--muted);",
        "margin: 0 0 8px;",
        "font-weight: 650;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "h2", joined);
    free(joined);
}

static void write_meta(CSSWriter *w) {
    const char *decls[] = {
        "color: var(--muted);",
        "font-size: 13px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".meta", joined);
    free(joined);
}

static void write_strong(CSSWriter *w) {
    const char *decls[] = {
        "color: var(--text);",
        "font-weight: 600;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".strong", joined);
    free(joined);
}

static void write_stream(CSSWriter *w) {
    const char *decls[] = {
        "display: flex;",
        "gap: 10px;",
        "padding: 6px 0;",
        "border-bottom: 1px solid var(--line);",
        "font-size: 13px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".stream", joined);
    free(joined);
}

static void write_stream_last(CSSWriter *w) {
    css_write_rule(w, ".stream:last-child", "border-bottom: 0;");
}

static void write_stream_when(CSSWriter *w) {
    const char *decls[] = {
        "color: var(--muted);",
        "white-space: nowrap;",
        "font-variant-numeric: tabular-nums;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".stream .when", joined);
    free(joined);
}

static void write_stream_t(CSSWriter *w) {
    const char *decls[] = {
        "flex: 1;",
        "min-width: 0;",
        "overflow: hidden;",
        "text-overflow: ellipsis;",
        "white-space: nowrap;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".stream .t", joined);
    free(joined);
}

static void write_stream_now(CSSWriter *w) {
    const char *decls[] = {
        "color: var(--tt);",
        "font-weight: 650;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".stream.now", joined);
    free(joined);
}

static void write_hint(CSSWriter *w) {
    const char *decls[] = {
        "font-size: 12.5px;",
        "color: var(--muted);",
        "line-height: 1.45;",
        "margin-top: 10px;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, ".hint", joined);
    free(joined);
}

static void write_a(CSSWriter *w) {
    css_write_rule(w, "a", "color: var(--tt);");
    css_write_rule(w, "a:hover", "text-decoration: underline;");
}

static void write_code(CSSWriter *w) {
    const char *decls[] = {
        "background: rgba(127, 127, 127, .15);",
        "padding: 1px 5px;",
        "border-radius: 4px;",
        "font-size: 12.5px;",
        "font-family: ui-monospace, SFMono-Regular, Menlo, monospace;"
    };
    char *joined = join_decls(decls, sizeof(decls)/sizeof(decls[0]));
    css_write_rule(w, "code", joined);
    free(joined);
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output.css>\n", argv[0]);
        return 1;
    }

    FILE *fp = fopen(argv[1], "w");
    if (!fp) {
        perror("fopen");
        return 1;
    }

    CSSWriter w;
    css_init(&w, fp);

    fprintf(fp, "/* abstraction-provenance: {\"artifact_sha256\": \"3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45\", \"source_sha256\": \"0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d\", \"target_language\": \"css\"} */\n");
    fprintf(fp, "/* viewer.html — portiert nach css */\n");
    fprintf(fp, "/* Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html */\n");
    fprintf(fp, "/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */\n\n");

    write_root_vars(&w);
    write_media_light(&w);
    write_universal(&w);
    write_body(&w);
    write_wrap(&w);
    write_header(&w);
    write_h1(&w);
    write_badge(&w);
    write_badge_live(&w);
    write_badge_dot(&w);
    write_badge_live_dot(&w);
    write_keyframes_pulse(&w);
    write_form_elements(&w);
    write_input(&w);
    write_button(&w);
    write_button_primary(&w);
    write_row(&w);
    write_grid(&w);
    write_grid_media(&w);
    write_card(&w);
    write_player(&w);
    write_player_iframe(&w);
    write_ph(&w);
    write_h2(&w);
    write_meta(&w);
    write_strong(&w);
    write_stream(&w);
    write_stream_last(&w);
    write_stream_when(&w);
    write_stream_t(&w);
    write_stream_now(&w);
    write_hint(&w);
    write_a(&w);
    write_code(&w);

    fclose(fp);
    return 0;
}
