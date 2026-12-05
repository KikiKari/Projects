// abstraction-provenance: {"artifact_sha256": "2e3bd99a6280d34f9901357bbefb566b3ea3f21598513cf4a9ae83a0f115a271", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "c"}
// firstscript.css — portiert nach c
// Quelle: css, Projects@abstractions:css/firstscript.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

typedef struct {
    const char *prop;
    const char *value;
} Decl;

typedef struct {
    const char *selector;
    const Decl *decls;
    size_t count;
} Rule;

#define COUNT(a) (sizeof(a) / sizeof((a)[0]))

static const Decl decls_body[] = {
    { "margin", "0" },
    { "padding", "0" },
    { "font-family", "sans-serif" }
};

static const Decl decls_header_wrapper[] = {
    { "role", "banner" }
};

static const Decl decls_header[] = {
    { "display", "flex" },
    { "justify-content", "space-between" },
    { "align-items", "center" },
    { "padding", "10px" }
};

static const Decl decls_headertitle_a[] = {
    { "text-decoration", "none" },
    { "color", "inherit" }
};

static const Decl decls_rel[] = {
    { "role", "navigation" },
    { "aria-label", "related navigation" }
};

static const Decl decls_content_wrapper[] = {
    { "display", "flex" }
};

static const Decl decls_content[] = {
    { "display", "flex" }
};

static const Decl decls_sidebar[] = {
    { "width", "250px" },
    { "padding", "20px" }
};

static const Decl decls_sidebar_h3[] = {
    { "margin-top", "1.5em" }
};

static const Decl decls_sidebar_ul[] = {
    { "list-style-type", "none" },
    { "padding-left", "0" }
};

static const Decl decls_sidebar_li[] = {
    { "margin-bottom", "5px" }
};

static const Decl decls_sidebar_toctree_a[] = {
    { "text-decoration", "none" }
};

static const Decl decls_sidebar_toctree_current_a[] = {
    { "font-weight", "bold" }
};

static const Decl decls_sidebar_caption[] = {
    { "role", "heading" },
    { "font-weight", "bold" },
    { "margin-top", "20px" }
};

static const Decl decls_search[] = {
    { "margin-top", "10px" }
};

static const Decl decls_search_input[] = {
    { "width", "100%" },
    { "box-sizing", "border-box" }
};

static const Decl decls_document[] = {
    { "flex-grow", "1" },
    { "padding", "20px" }
};

static const Decl decls_documentwrapper[] = {
    { "display", "flex" }
};

static const Decl decls_bodywrapper[] = {
    { "flex-grow", "1" }
};

static const Decl decls_body_rule[] = {
    { "role", "main" }
};

static const Decl decls_section[] = {
    { "margin-bottom", "30px" }
};

static const Decl decls_section_h1[] = {
    { "border-bottom", "1px solid #ccc" },
    { "padding-bottom", "10px" }
};

static const Decl decls_highlight_default[] = {
    { "background-color", "#f5f5f5" },
    { "padding", "10px" },
    { "overflow-x", "auto" }
};

static const Decl decls_highlight_pre[] = {
    { "margin", "0" },
    { "white-space", "pre" }
};

static const Decl decls_footer_wrapper[] = {
    { "clear", "both" }
};

static const Decl decls_footer[] = {
    { "display", "flex" },
    { "justify-content", "space-between" },
    { "align-items", "center" },
    { "padding", "10px" },
    { "border-top", "1px solid #ccc" }
};

static const Decl decls_footer_left[] = {
    { "flex", "1" }
};

static const Decl decls_footer_right[] = {
    { "flex", "1" },
    { "text-align", "right" }
};

static const Decl decls_clearer[] = {
    { "clear", "both" }
};

static const Rule rules[] = {
    { "body", decls_body, COUNT(decls_body) },
    { ".header-wrapper", decls_header_wrapper, COUNT(decls_header_wrapper) },
    { ".header", decls_header, COUNT(decls_header) },
    { ".headertitle a", decls_headertitle_a, COUNT(decls_headertitle_a) },
    { ".rel", decls_rel, COUNT(decls_rel) },
    { ".content-wrapper", decls_content_wrapper, COUNT(decls_content_wrapper) },
    { ".content", decls_content, COUNT(decls_content) },
    { ".sidebar", decls_sidebar, COUNT(decls_sidebar) },
    { ".sidebar h3", decls_sidebar_h3, COUNT(decls_sidebar_h3) },
    { ".sidebar ul", decls_sidebar_ul, COUNT(decls_sidebar_ul) },
    { ".sidebar li", decls_sidebar_li, COUNT(decls_sidebar_li) },
    { ".sidebar .toctree-l1 a", decls_sidebar_toctree_a, COUNT(decls_sidebar_toctree_a) },
    { ".sidebar .toctree-l1.current a", decls_sidebar_toctree_current_a, COUNT(decls_sidebar_toctree_current_a) },
    { ".sidebar .caption", decls_sidebar_caption, COUNT(decls_sidebar_caption) },
    { ".search", decls_search, COUNT(decls_search) },
    { ".search input[type=\"text\"]", decls_search_input, COUNT(decls_search_input) },
    { ".document", decls_document, COUNT(decls_document) },
    { ".documentwrapper", decls_documentwrapper, COUNT(decls_documentwrapper) },
    { ".bodywrapper", decls_bodywrapper, COUNT(decls_bodywrapper) },
    { ".body", decls_body_rule, COUNT(decls_body_rule) },
    { ".section", decls_section, COUNT(decls_section) },
    { ".section h1", decls_section_h1, COUNT(decls_section_h1) },
    { ".highlight-default", decls_highlight_default, COUNT(decls_highlight_default) },
    { ".highlight pre", decls_highlight_pre, COUNT(decls_highlight_pre) },
    { ".footer-wrapper", decls_footer_wrapper, COUNT(decls_footer_wrapper) },
    { ".footer", decls_footer, COUNT(decls_footer) },
    { ".footer .left", decls_footer_left, COUNT(decls_footer_left) },
    { ".footer .right", decls_footer_right, COUNT(decls_footer_right) },
    { ".clearer", decls_clearer, COUNT(decls_clearer) }
};

static const char *const header_comments[] = {
    "abstraction-provenance: {\"artifact_sha256\": \"96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db\", \"source_sha256\": \"4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2\", \"target_language\": \"css\"}",
    "firstscript.html \xe2\x80\x94 portiert nach css",
    "Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html",
    "auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html",
    "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"
};

static void emit_comment(FILE *out, const char *text)
{
    fprintf(out, "/* %s */\n", text);
}

static void emit_rule(FILE *out, const Rule *rule)
{
    size_t i;

    fprintf(out, "%s {\n", rule->selector);
    for (i = 0; i < rule->count; i++) {
        fprintf(out, "  %s: %s;\n", rule->decls[i].prop, rule->decls[i].value);
    }
    fputs("}\n", out);
}

int main(int argc, char **argv)
{
    FILE *out;
    size_t i;

    if (argc != 2) {
        fprintf(stderr, "Aufruf: %s <ausgabedatei>\n", argv[0]);
        return EXIT_FAILURE;
    }

    out = fopen(argv[1], "w");
    if (out == NULL) {
        fprintf(stderr, "Fehler: konnte '%s' nicht zum Schreiben oeffnen\n", argv[1]);
        return EXIT_FAILURE;
    }

    for (i = 0; i < COUNT(header_comments); i++) {
        emit_comment(out, header_comments[i]);
    }

    for (i = 0; i < COUNT(rules); i++) {
        fputc('\n', out);
        emit_rule(out, &rules[i]);
    }

    if (fclose(out) != 0) {
        fprintf(stderr, "Fehler: konnte '%s' nicht ordnungsgemaess schliessen\n", argv[1]);
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
