// abstraction-provenance: {"artifact_sha256": "79572497f50421d18f5c40b41ea86c5f2341ce05cd00cfcd0f98642db0305b66", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "c"}
// viewer_5570a0.css — portiert nach c
// Quelle: css, Projects@abstractions:css/viewer_5570a0.css
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    const char *name;
    const char *value;
} css_var_t;

typedef struct {
    const char *selector;
    const char **properties;
    size_t prop_count;
} css_rule_t;

static void write_var(FILE *f, const char *name, const char *value) {
    fprintf(f, "  --%s:%s;\n", name, value);
}

static void write_rule(FILE *f, const char *selector, const char **props, size_t count) {
    fprintf(f, "%s{\n", selector);
    for (size_t i = 0; i < count; i++) {
        fprintf(f, "  %s\n", props[i]);
    }
    fprintf(f, "}\n\n");
}

static void write_media_rule(FILE *f, const char *condition, const char *selector, const char **props, size_t count) {
    fprintf(f, "@media %s{\n", condition);
    write_rule(f, selector, props, count);
    fprintf(f, "}\n\n");
}

static void write_keyframes(FILE *f, const char *name, const char **steps, size_t count) {
    fprintf(f, "@keyframes %s{\n", name);
    for (size_t i = 0; i < count; i++) {
        fprintf(f, "  %s\n", steps[i]);
    }
    fprintf(f, "}\n\n");
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output.css>\n", argv[0]);
        return 1;
    }

    FILE *f = fopen(argv[1], "w");
    if (!f) {
        perror("fopen");
        return 1;
    }

    fprintf(f, "/* abstraction-provenance: {\"artifact_sha256\": \"c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320\", \"source_sha256\": \"5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14\", \"target_language\": \"css\"} */\n");
    fprintf(f, "/* viewer.html — portiert nach css */\n");
    fprintf(f, "/* Quelle: html, Projects@Telegram-Monitor:public/viewer.html */\n");
    fprintf(f, "/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */\n\n");

    const char *root_props[] = {
        "--bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;",
        "--tt:#fe2c55; --ok:#22c55e; --warn:#f59e0b;",
        "color-scheme: dark;"
    };
    write_rule(f, ":root", root_props, 3);

    const char *light_root_props[] = {
        "--bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280;"
    };
    write_media_rule(f, "(prefers-color-scheme: light)", ":root", light_root_props, 1);

    const char *universal_props[] = { "box-sizing:border-box" };
    write_rule(f, "*", universal_props, 1);

    const char *body_props[] = {
        "margin:0;",
        "background:var(--bg);",
        "color:var(--text);",
        "font:15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
    };
    write_rule(f, "body", body_props, 4);

    const char *wrap_props[] = {
        "max-width:1180px;",
        "margin:0 auto;",
        "padding:16px"
    };
    write_rule(f, ".wrap", wrap_props, 3);

    const char *header_props[] = {
        "display:flex;",
        "gap:12px;",
        "align-items:center;",
        "flex-wrap:wrap;",
        "margin-bottom:12px"
    };
    write_rule(f, "header", header_props, 5);

    const char *h1_props[] = {
        "font-size:17px;",
        "margin:0;",
        "font-weight:650"
    };
    write_rule(f, "h1", h1_props, 3);

    const char *badge_props[] = {
        "display:inline-flex;",
        "align-items:center;",
        "gap:6px;",
        "font-size:11.5px;",
        "font-weight:700;",
        "padding:3px 10px;",
        "border-radius:99px;",
        "background:#2a2f3a;",
        "color:var(--muted)"
    };
    write_rule(f, ".badge", badge_props, 9);

    const char *badge_live_props[] = {
        "background:var(--tt);",
        "color:#fff"
    };
    write_rule(f, ".badge.live", badge_live_props, 2);

    const char *badge_dot_props[] = {
        "width:6px;",
        "height:6px;",
        "border-radius:50%;",
        "background:currentColor"
    };
    write_rule(f, ".badge .dot", badge_dot_props, 4);

    const char *badge_live_dot_props[] = {
        "animation:pulse 1.6s infinite"
    };
    write_rule(f, ".badge.live .dot", badge_live_dot_props, 1);

    const char *pulse_steps[] = {
        "0%,100%{opacity:1}",
        "50%{opacity:.25}"
    };
    write_keyframes(f, "pulse", pulse_steps, 2);

    const char *input_select_button_props[] = {
        "font:inherit;",
        "border-radius:8px;",
        "border:1px solid var(--line);",
        "background:var(--card);",
        "color:var(--text);",
        "padding:9px 12px"
    };
    write_rule(f, "input,select,button", input_select_button_props, 6);

    const char *input_props[] = { "min-width:220px" };
    write_rule(f, "input", input_props, 1);

    const char *button_props[] = {
        "cursor:pointer;",
        "font-weight:600"
    };
    write_rule(f, "button", button_props, 2);

    const char *button_primary_props[] = {
        "background:var(--tt);",
        "border-color:var(--tt);",
        "color:#fff"
    };
    write_rule(f, "button.primary", button_primary_props, 3);

    const char *row_props[] = {
        "display:flex;",
        "gap:8px;",
        "flex-wrap:wrap;",
        "align-items:center;",
        "margin-bottom:10px"
    };
    write_rule(f, ".row", row_props, 5);

    const char *grid_props[] = {
        "display:grid;",
        "grid-template-columns:minmax(0,2fr) minmax(280px,1fr);",
        "gap:14px"
    };
    write_rule(f, ".grid", grid_props, 3);

    const char *grid_media_props[] = {
        "grid-template-columns:1fr"
    };
    write_media_rule(f, "(max-width:900px)", ".grid", grid_media_props, 1);

    const char *card_props[] = {
        "background:var(--card);",
        "border:1px solid var(--line);",
        "border-radius:12px;",
        "padding:14px"
    };
    write_rule(f, ".card", card_props, 4);

    const char *player_props[] = {
        "position:relative;",
        "width:100%;",
        "aspect-ratio:9/16;",
        "max-height:80vh;",
        "background:#000;",
        "border-radius:12px;",
        "overflow:hidden;",
        "border:1px solid var(--line)"
    };
    write_rule(f, ".player", player_props, 8);

    const char *player_iframe_props[] = {
        "position:absolute;",
        "inset:0;",
        "width:100%;",
        "height:100%;",
        "border:0"
    };
    write_rule(f, ".player iframe", player_iframe_props, 5);

    const char *ph_props[] = {
        "position:absolute;",
        "inset:0;",
        "display:flex;",
        "flex-direction:column;",
        "gap:10px;",
        "align-items:center;",
        "justify-content:center;",
        "color:var(--muted);",
        "text-align:center;",
        "padding:26px"
    };
    write_rule(f, ".ph", ph_props, 10);

    const char *h2_props[] = {
        "font-size:11.5px;",
        "text-transform:uppercase;",
        "letter-spacing:.05em;",
        "color:var(--muted);",
        "margin:0 0 8px;",
        "font-weight:650"
    };
    write_rule(f, "h2", h2_props, 6);

    const char *meta_props[] = {
        "color:var(--muted);",
        "font-size:13px"
    };
    write_rule(f, ".meta", meta_props, 2);

    const char *strong_props[] = {
        "color:var(--text);",
        "font-weight:600"
    };
    write_rule(f, ".strong", strong_props, 2);

    const char *stream_props[] = {
        "display:flex;",
        "gap:10px;",
        "padding:6px 0;",
        "border-bottom:1px solid var(--line);",
        "font-size:13px"
    };
    write_rule(f, ".stream", stream_props, 5);

    const char *stream_last_props[] = { "border-bottom:0" };
    write_rule(f, ".stream:last-child", stream_last_props, 1);

    const char *stream_when_props[] = {
        "color:var(--muted);",
        "white-space:nowrap;",
        "font-variant-numeric:tabular-nums"
    };
    write_rule(f, ".stream .when", stream_when_props, 3);

    const char *stream_t_props[] = {
        "flex:1;",
        "min-width:0;",
        "overflow:hidden;",
        "text-overflow:ellipsis;",
        "white-space:nowrap"
    };
    write_rule(f, ".stream .t", stream_t_props, 5);

    const char *stream_now_props[] = {
        "color:var(--tt);",
        "font-weight:650"
    };
    write_rule(f, ".stream.now", stream_now_props, 2);

    const char *hint_props[] = {
        "font-size:12.5px;",
        "color:var(--muted);",
        "line-height:1.45;",
        "margin-top:10px"
    };
    write_rule(f, ".hint", hint_props, 4);

    const char *a_props[] = { "color:var(--tt)" };
    write_rule(f, "a", a_props, 1);

    const char *a_hover_props[] = { "text-decoration:underline" };
    write_rule(f, "a:hover", a_hover_props, 1);

    const char *code_props[] = {
        "background:rgba(127,127,127,.15);",
        "padding:1px 5px;",
        "border-radius:4px;",
        "font-size:12.5px;",
        "font-family:ui-monospace,SFMono-Regular,Menlo,monospace"
    };
    write_rule(f, "code", code_props, 5);

    fclose(f);
    return 0;
}
