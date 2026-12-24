// abstraction-provenance: {"artifact_sha256": "ee5ecb87e3a602751ffae154d789689968f5f5841e92907d91418a962f3da568", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "c"}
// index.css — portiert nach c
// Quelle: css, Projects@abstractions:css/index.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    const char *property;
    const char *value;
} Declaration;

typedef struct {
    const char *selector;
    const Declaration *declarations;
    size_t declaration_count;
} Rule;

#define DECL(property, value) { property, value }
#define RULE(selector, declarations) \
    { selector, declarations, sizeof(declarations) / sizeof((declarations)[0]) }

static const Declaration body_declarations[] = {
    DECL("font-family", "Arial, sans-serif"),
    DECL("margin", "0"),
    DECL("padding", "0"),
    DECL("background-color", "#f8f8f8"),
    DECL("color", "#333")
};

static const Declaration header_wrapper_declarations[] = {
    DECL("background-color", "#333"),
    DECL("color", "white"),
    DECL("padding", "10px 20px"),
    DECL("box-shadow", "0 2px 4px rgba(0,0,0,0.1)")
};

static const Declaration header_declarations[] = {
    DECL("display", "flex"),
    DECL("justify-content", "space-between"),
    DECL("align-items", "center"),
    DECL("max-width", "1200px"),
    DECL("margin", "0 auto")
};

static const Declaration headertitle_link_declarations[] = {
    DECL("color", "white"),
    DECL("text-decoration", "none"),
    DECL("font-size", "1.5em"),
    DECL("font-weight", "bold")
};

static const Declaration rel_link_declarations[] = {
    DECL("color", "white"),
    DECL("text-decoration", "none"),
    DECL("padding", "5px 10px"),
    DECL("border", "1px solid #555"),
    DECL("border-radius", "3px"),
    DECL("transition", "background-color 0.3s")
};

static const Declaration rel_link_hover_declarations[] = {
    DECL("background-color", "#555")
};

static const Declaration content_wrapper_declarations[] = {
    DECL("max-width", "1200px"),
    DECL("margin", "20px auto"),
    DECL("padding", "0 20px"),
    DECL("display", "flex"),
    DECL("gap", "20px")
};

static const Declaration sidebar_declarations[] = {
    DECL("width", "250px"),
    DECL("background-color", "#fff"),
    DECL("padding", "15px"),
    DECL("border-radius", "5px"),
    DECL("box-shadow", "0 1px 3px rgba(0,0,0,0.1)"),
    DECL("height", "fit-content")
};

static const Declaration sidebar_h3_declarations[] = {
    DECL("margin-top", "0"),
    DECL("color", "#333"),
    DECL("border-bottom", "1px solid #eee"),
    DECL("padding-bottom", "5px")
};

static const Declaration sidebar_ul_declarations[] = {
    DECL("list-style-type", "none"),
    DECL("padding-left", "0")
};

static const Declaration sidebar_li_declarations[] = {
    DECL("margin", "5px 0")
};

static const Declaration sidebar_link_declarations[] = {
    DECL("text-decoration", "none"),
    DECL("color", "#0066cc")
};

static const Declaration sidebar_link_hover_declarations[] = {
    DECL("text-decoration", "underline")
};

static const Declaration sidebar_caption_declarations[] = {
    DECL("font-weight", "bold"),
    DECL("margin-top", "20px")
};

static const Declaration document_declarations[] = {
    DECL("flex", "1"),
    DECL("background-color", "#fff"),
    DECL("padding", "20px"),
    DECL("border-radius", "5px"),
    DECL("box-shadow", "0 1px 3px rgba(0,0,0,0.1)")
};

static const Declaration document_headings_declarations[] = {
    DECL("color", "#333")
};

static const Declaration document_text_declarations[] = {
    DECL("line-height", "1.6")
};

static const Declaration document_link_declarations[] = {
    DECL("color", "#0066cc"),
    DECL("text-decoration", "none")
};

static const Declaration document_link_hover_declarations[] = {
    DECL("text-decoration", "underline")
};

static const Declaration document_headerlink_declarations[] = {
    DECL("visibility", "hidden"),
    DECL("font-size", "0.8em"),
    DECL("margin-left", "5px")
};

static const Declaration document_headerlink_hover_declarations[] = {
    DECL("visibility", "visible")
};

static const Declaration sidebar_search_declarations[] = {
    DECL("margin-top", "20px")
};

static const Declaration search_text_input_declarations[] = {
    DECL("width", "100%"),
    DECL("padding", "8px"),
    DECL("margin-top", "5px"),
    DECL("box-sizing", "border-box"),
    DECL("border", "1px solid #ccc"),
    DECL("border-radius", "3px")
};

static const Declaration search_submit_input_declarations[] = {
    DECL("width", "100%"),
    DECL("padding", "8px"),
    DECL("margin-top", "10px"),
    DECL("background-color", "#0066cc"),
    DECL("color", "white"),
    DECL("border", "none"),
    DECL("border-radius", "3px"),
    DECL("cursor", "pointer")
};

static const Declaration search_submit_hover_declarations[] = {
    DECL("background-color", "#0052a3")
};

static const Declaration footer_wrapper_declarations[] = {
    DECL("background-color", "#333"),
    DECL("color", "white"),
    DECL("padding", "20px 0"),
    DECL("margin-top", "40px")
};

static const Declaration footer_declarations[] = {
    DECL("max-width", "1200px"),
    DECL("margin", "0 auto"),
    DECL("padding", "0 20px"),
    DECL("display", "flex"),
    DECL("justify-content", "space-between"),
    DECL("align-items", "center")
};

static const Declaration footer_link_declarations[] = {
    DECL("color", "white"),
    DECL("text-decoration", "none")
};

static const Declaration footer_link_hover_declarations[] = {
    DECL("text-decoration", "underline")
};

static const Declaration responsive_content_wrapper_declarations[] = {
    DECL("flex-direction", "column")
};

static const Declaration responsive_sidebar_declarations[] = {
    DECL("width", "100%")
};

static const Declaration responsive_header_declarations[] = {
    DECL("flex-direction", "column"),
    DECL("text-align", "center")
};

static const Declaration responsive_rel_declarations[] = {
    DECL("margin-top", "10px")
};

static const Rule body_rule[] = {
    RULE("body", body_declarations)
};

static const Rule header_rules[] = {
    RULE(".header-wrapper", header_wrapper_declarations),
    RULE(".header", header_declarations),
    RULE(".headertitle a", headertitle_link_declarations),
    RULE(".rel a", rel_link_declarations),
    RULE(".rel a:hover", rel_link_hover_declarations)
};

static const Rule content_rules[] = {
    RULE(".content-wrapper", content_wrapper_declarations),
    RULE(".sidebar", sidebar_declarations),
    RULE(".sidebar h3", sidebar_h3_declarations),
    RULE(".sidebar ul", sidebar_ul_declarations),
    RULE(".sidebar li", sidebar_li_declarations),
    RULE(".sidebar a", sidebar_link_declarations),
    RULE(".sidebar a:hover", sidebar_link_hover_declarations),
    RULE(".sidebar .caption", sidebar_caption_declarations)
};

static const Rule document_rules[] = {
    RULE(".document", document_declarations),
    RULE(".document h1, .document h2, .document h3", document_headings_declarations),
    RULE(".document p", document_text_declarations),
    RULE(".document ul", document_text_declarations),
    RULE(".document a", document_link_declarations),
    RULE(".document a:hover", document_link_hover_declarations),
    RULE(".document .headerlink", document_headerlink_declarations),
    RULE(".document h1:hover .headerlink,\n.document h2:hover .headerlink,\n.document h3:hover .headerlink",
         document_headerlink_hover_declarations)
};

static const Rule search_rules[] = {
    RULE(".sidebar .search", sidebar_search_declarations),
    RULE(".sidebar .search input[type=\"text\"]", search_text_input_declarations),
    RULE(".sidebar .search input[type=\"submit\"]", search_submit_input_declarations),
    RULE(".sidebar .search input[type=\"submit\"]:hover", search_submit_hover_declarations)
};

static const Rule footer_rules[] = {
    RULE(".footer-wrapper", footer_wrapper_declarations),
    RULE(".footer", footer_declarations),
    RULE(".footer a", footer_link_declarations),
    RULE(".footer a:hover", footer_link_hover_declarations)
};

static const Rule responsive_rules[] = {
    RULE(".content-wrapper", responsive_content_wrapper_declarations),
    RULE(".sidebar", responsive_sidebar_declarations),
    RULE(".header", responsive_header_declarations),
    RULE(".rel", responsive_rel_declarations)
};

static void write_indent(FILE *file, unsigned int level)
{
    unsigned int i;

    for (i = 0; i < level * 2; ++i) {
        fputc(' ', file);
    }
}

static void write_comment(FILE *file, const char *text)
{
    fprintf(file, "/* %s */\n\n", text);
}

static void write_rule(FILE *file, const Rule *rule, unsigned int level)
{
    size_t i;

    write_indent(file, level);
    fprintf(file, "%s {\n", rule->selector);

    for (i = 0; i < rule->declaration_count; ++i) {
        write_indent(file, level + 1);
        fprintf(file, "%s: %s;\n",
                rule->declarations[i].property,
                rule->declarations[i].value);
    }

    write_indent(file, level);
    fputs("}\n\n", file);
}

static void write_rules(FILE *file, const Rule *rules, size_t count,
                        unsigned int level)
{
    size_t i;

    for (i = 0; i < count; ++i) {
        write_rule(file, &rules[i], level);
    }
}

int main(int argc, char *argv[])
{
    FILE *output;

    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <Ausgabedatei>\n", argv[0]);
        return EXIT_FAILURE;
    }

    output = fopen(argv[1], "w");
    if (output == NULL) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    write_comment(output,
        "abstraction-provenance: {\"artifact_sha256\": \"1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257\", \"source_sha256\": \"e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613\", \"target_language\": \"css\"}");
    write_comment(output, "index.html — portiert nach css");
    write_comment(output,
        "Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html");
    write_comment(output,
        "auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html");
    write_comment(output, "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py");

    write_comment(output, "Allgemeine Stilrichtlinien");
    write_rules(output, body_rule, sizeof(body_rule) / sizeof(body_rule[0]), 0);

    write_comment(output, "Header-Bereich");
    write_rules(output, header_rules,
                sizeof(header_rules) / sizeof(header_rules[0]), 0);

    write_comment(output, "Hauptinhalt");
    write_rules(output, content_rules,
                sizeof(content_rules) / sizeof(content_rules[0]), 0);

    write_comment(output, "Dokumentenbereich");
    write_rules(output, document_rules,
                sizeof(document_rules) / sizeof(document_rules[0]), 0);

    write_comment(output, "Suchbereich in der Sidebar");
    write_rules(output, search_rules,
                sizeof(search_rules) / sizeof(search_rules[0]), 0);

    write_comment(output, "Footer-Bereich");
    write_rules(output, footer_rules,
                sizeof(footer_rules) / sizeof(footer_rules[0]), 0);

    write_comment(output, "Responsive Design");
    fputs("@media (max-width: 768px) {\n", output);
    write_rules(output, responsive_rules,
                sizeof(responsive_rules) / sizeof(responsive_rules[0]), 1);
    fputs("}\n", output);

    if (ferror(output)) {
        fprintf(stderr, "Fehler beim Schreiben nach %s\n", argv[1]);
        fclose(output);
        return EXIT_FAILURE;
    }

    if (fclose(output) != 0) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
