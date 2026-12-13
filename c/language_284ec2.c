// abstraction-provenance: {"artifact_sha256": "da3c73a01fdcf59dd4364e45fc17753bdd59f9045c586857dcdcf561c0b16719", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "c"}
// language.css — portiert nach c
// Quelle: css, Projects@abstractions:css/language.css
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Hilfsfunktion zum Schreiben von CSS-Regeln
void write_css_rule(FILE *fp, const char *selector, const char *properties) {
    fprintf(fp, "%s {\n%s}\n\n", selector, properties);
}

// Hilfsfunktion zum Schreiben von CSS-Regeln mit mehreren Zeilen
void write_css_block(FILE *fp, const char *selector, const char *lines[], size_t count) {
    fprintf(fp, "%s {\n", selector);
    for (size_t i = 0; i < count; i++) {
        fprintf(fp, "    %s\n", lines[i]);
    }
    fprintf(fp, "}\n\n");
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Verwendung: %s <output.css>\n", argv[0]);
        return 1;
    }

    FILE *fp = fopen(argv[1], "w");
    if (!fp) {
        perror("Fehler beim Öffnen der Ausgabedatei");
        return 1;
    }

    // Header-Kommentare
    fprintf(fp, "/* abstraction-provenance: {\"artifact_sha256\": \"b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634\", \"source_sha256\": \"0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6\", \"target_language\": \"css\" */\n");
    fprintf(fp, "/* language.html — portiert nach css */\n");
    fprintf(fp, "/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html */\n");
    fprintf(fp, "/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html */\n");
    fprintf(fp, "/* Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py */\n\n");

    // html
    const char *html_props[] = {
        "scroll-padding-top: 60px;"
    };
    write_css_block(fp, "html", html_props, 1);

    // body
    const char *body_props[] = {
        "font-family: Arial, sans-serif;",
        "margin: 0;",
        "padding: 0;",
        "background-color: #fff;",
        "color: #333;"
    };
    write_css_block(fp, "body", body_props, 5);

    // .navbar
    const char *navbar_props[] = {
        "position: fixed;",
        "top: 0;",
        "width: 100%;",
        "background-color: #333;",
        "z-index: 1000;",
        "display: flex;",
        "flex-wrap: wrap;",
        "align-items: center;",
        "justify-content: space-between;"
    };
    write_css_block(fp, ".navbar", navbar_props, 9);

    // .navbar-item
    const char *navbar_item_props[] = {
        "padding: 0.5rem 1rem;"
    };
    write_css_block(fp, ".navbar-item", navbar_item_props, 1);

    // .navbar-logo
    const char *navbar_logo_props[] = {
        "display: flex;",
        "align-items: center;"
    };
    write_css_block(fp, ".navbar-logo", navbar_logo_props, 2);

    // .navbar-logo img
    const char *navbar_logo_img_props[] = {
        "height: 38px;",
        "width: 52.83px;"
    };
    write_css_block(fp, ".navbar-logo img", navbar_logo_img_props, 2);

    // .navbar-logo-tm
    const char *navbar_logo_tm_props[] = {
        "font-size: 0.8rem;",
        "margin-left: 0.5rem;",
        "color: #fff;"
    };
    write_css_block(fp, ".navbar-logo-tm", navbar_logo_tm_props, 3);

    // .navbar-menu
    const char *navbar_menu_props[] = {
        "display: flex;",
        "flex-grow: 1;",
        "justify-content: space-between;"
    };
    write_css_block(fp, ".navbar-menu", navbar_menu_props, 3);

    // .navbar-start, .navbar-end
    const char *navbar_start_end_props[] = {
        "display: flex;",
        "align-items: center;"
    };
    write_css_block(fp, ".navbar-start, .navbar-end", navbar_start_end_props, 2);

    // .navbar-dropdown
    const char *navbar_dropdown_props[] = {
        "background-color: #333;",
        "border-radius: 4px;",
        "display: none;",
        "min-width: 160px;",
        "position: absolute;",
        "z-index: 1;"
    };
    write_css_block(fp, ".navbar-dropdown", navbar_dropdown_props, 6);

    // .navbar-dropdown.is-right
    const char *navbar_dropdown_right_props[] = {
        "right: 0;"
    };
    write_css_block(fp, ".navbar-dropdown.is-right", navbar_dropdown_right_props, 1);

    // .navbar-dropdown.is-rounded
    const char *navbar_dropdown_rounded_props[] = {
        "border-radius: 4px;"
    };
    write_css_block(fp, ".navbar-dropdown.is-rounded", navbar_dropdown_rounded_props, 1);

    // .navbar-link:hover + .navbar-dropdown, .navbar-dropdown:hover
    const char *navbar_dropdown_hover_props[] = {
        "display: block;"
    };
    write_css_block(fp, ".navbar-link:hover + .navbar-dropdown,\n.navbar-dropdown:hover", navbar_dropdown_hover_props, 1);

    // .navbar-divider
    const char *navbar_divider_props[] = {
        "background-color: #666;",
        "border: none;",
        "height: 1px;",
        "margin: 0.5rem 0;"
    };
    write_css_block(fp, ".navbar-divider", navbar_divider_props, 4);

    // .navbar-item.has-dropdown
    const char *navbar_item_has_dropdown_props[] = {
        "position: relative;"
    };
    write_css_block(fp, ".navbar-item.has-dropdown", navbar_item_has_dropdown_props, 1);

    // .navbar-item.has-dropdown:hover .navbar-dropdown
    const char *navbar_item_has_dropdown_hover_props[] = {
        "display: block;"
    };
    write_css_block(fp, ".navbar-item.has-dropdown:hover .navbar-dropdown", navbar_item_has_dropdown_hover_props, 1);

    // .field.has-addons
    const char *field_has_addons_props[] = {
        "display: flex;"
    };
    write_css_block(fp, ".field.has-addons", field_has_addons_props, 1);

    // .control
    const char *control_props[] = {
        "position: relative;"
    };
    write_css_block(fp, ".control", control_props, 1);

    // .input
    const char *input_props[] = {
        "padding: 0.5rem;",
        "border: 1px solid #ccc;",
        "border-radius: 4px;"
    };
    write_css_block(fp, ".input", input_props, 3);

    // .button
    const char *button_props[] = {
        "padding: 0.5rem 1rem;",
        "background-color: #007bff;",
        "color: white;",
        "border: none;",
        "border-radius: 4px;",
        "cursor: pointer;"
    };
    write_css_block(fp, ".button", button_props, 6);

    // .button:hover
    const char *button_hover_props[] = {
        "background-color: #0056b3;"
    };
    write_css_block(fp, ".button:hover", button_hover_props, 1);

    // .modal
    const char *modal_props[] = {
        "display: none;",
        "position: fixed;",
        "z-index: 1001;",
        "left: 0;",
        "top: 0;",
        "width: 100%;",
        "height: 100%;",
        "overflow: auto;",
        "background-color: rgba(0,0,0,0.4);"
    };
    write_css_block(fp, ".modal", modal_props, 9);

    // .modal-background
    const char *modal_background_props[] = {
        "position: fixed;",
        "top: 0;",
        "left: 0;",
        "width: 100%;",
        "height: 100%;",
        "background-color: rgba(0,0,0,0.4);"
    };
    write_css_block(fp, ".modal-background", modal_background_props, 6);

    // .modal-content
    const char *modal_content_props[] = {
        "background-color: #fefefe;",
        "margin: 15% auto;",
        "padding: 20px;",
        "border: 1px solid #888;",
        "width: 80%;",
        "max-width: 600px;",
        "border-radius: 4px;"
    };
    write_css_block(fp, ".modal-content", modal_content_props, 7);

    // .modal-close
    const char *modal_close_props[] = {
        "color: #aaa;",
        "float: right;",
        "font-size: 28px;",
        "font-weight: bold;",
        "cursor: pointer;"
    };
    write_css_block(fp, ".modal-close", modal_close_props, 5);

    // .modal-close:hover, .modal-close:focus
    const char *modal_close_hover_props[] = {
        "color: black;"
    };
    write_css_block(fp, ".modal-close:hover,\n.modal-close:focus", modal_close_hover_props, 1);

    // .tile
    const char *tile_props[] = {
        "display: flex;",
        "flex-wrap: wrap;"
    };
    write_css_block(fp, ".tile", tile_props, 2);

    // .tile.is-ancestor
    const char *tile_ancestor_props[] = {
        "margin: 0 -0.75rem;"
    };
    write_css_block(fp, ".tile.is-ancestor", tile_ancestor_props, 1);

    // .tile.is-parent
    const char *tile_parent_props[] = {
        "padding: 0.75rem;"
    };
    write_css_block(fp, ".tile.is-parent", tile_parent_props, 1);

    // .tile.is-2
    const char *tile_is_2_props[] = {
        "flex: none;",
        "width: 16.66667%;"
    };
    write_css_block(fp, ".tile.is-2", tile_is_2_props, 2);

    // .tile.is-hidden
    const char *tile_is_hidden_props[] = {
        "display: none;"
    };
    write_css_block(fp, ".tile.is-hidden", tile_is_hidden_props, 1);

    // .section
    const char *section_props[] = {
        "padding: 3rem 0;"
    };
    write_css_block(fp, ".section", section_props, 1);

    // .container
    const char *container_props[] = {
        "max-width: 1200px;",
        "margin: 0 auto;",
        "padding: 0 1rem;"
    };
    write_css_block(fp, ".container", container_props, 3);

    // .columns
    const char *columns_props[] = {
        "display: flex;",
        "flex-wrap: wrap;"
    };
    write_css_block(fp, ".columns", columns_props, 2);

    // .one-col
    const char *one_col_props[] = {
        "width: 100%;"
    };
    write_css_block(fp, ".one-col", one_col_props, 1);

    // .page-header
    const char *page_header_props[] = {
        "text-align: center;",
        "padding: 2rem 0;"
    };
    write_css_block(fp, ".page-header", page_header_props, 2);

    // .page-title
    const char *page_title_props[] = {
        "font-size: 2.5rem;",
        "font-weight: bold;",
        "margin-bottom: 1rem;"
    };
    write_css_block(fp, ".page-title", page_title_props, 3);

    // .page-subtitle
    const char *page_subtitle_props[] = {
        "font-size: 1.2rem;",
        "color: #666;"
    };
    write_css_block(fp, ".page-subtitle", page_subtitle_props, 2);

    // .camelia
    const char *camelia_props[] = {
        "display: block;",
        "margin: 2rem auto;",
        "max-width: 300px;",
        "height: auto;"
    };
    write_css_block(fp, ".camelia", camelia_props, 4);

    // .raku-h2
    const char *raku_h2_props[] = {
        "font-size: 2rem;",
        "margin: 2rem 0 1rem 0;",
        "color: #333;"
    };
    write_css_block(fp, ".raku-h2", raku_h2_props, 3);

    // .raku-anchor
    const char *raku_anchor_props[] = {
        "text-decoration: none;",
        "color: #007bff;",
        "margin-left: 0.5rem;"
    };
    write_css_block(fp, ".raku-anchor", raku_anchor_props, 3);

    // .raku-anchor:hover
    const char *raku_anchor_hover_props[] = {
        "text-decoration: underline;"
    };
    write_css_block(fp, ".raku-anchor:hover", raku_anchor_hover_props, 1);

    // .footer
    const char *footer_props[] = {
        "background-color: #f8f9fa;",
        "padding: 2rem 0;",
        "border-top: 1px solid #dee2e6;"
    };
    write_css_block(fp, ".footer", footer_props, 3);

    // .level
    const char *level_props[] = {
        "display: flex;",
        "justify-content: space-between;",
        "align-items: center;"
    };
    write_css_block(fp, ".level", level_props, 3);

    // .level-left, .level-right
    const char *level_left_right_props[] = {
        "display: flex;",
        "align-items: center;"
    };
    write_css_block(fp, ".level-left, .level-right", level_left_right_props, 2);

    // .level-item
    const char *level_item_props[] = {
        "margin: 0 1rem;"
    };
    write_css_block(fp, ".level-item", level_item_props, 1);

    // .chyronToggle, .centreToggle
    const char *toggle_props[] = {
        "display: inline-block;",
        "position: relative;",
        "width: var(--switch-width, 8em);",
        "height: 2em;",
        "background-color: #ddd;",
        "border-radius: 1em;",
        "cursor: pointer;"
    };
    write_css_block(fp, ".chyronToggle, .centreToggle", toggle_props, 7);

    // .chyronToggle input, .centreToggle input
    const char *toggle_input_props[] = {
        "opacity: 0;",
        "width: 0;",
        "height: 0;"
    };
    write_css_block(fp, ".chyronToggle input, .centreToggle input", toggle_input_props, 3);

    // .chyronToggle .text, .centreToggle .text
    const char *toggle_text_props[] = {
        "position: absolute;",
        "top: 50%;",
        "left: 50%;",
        "transform: translate(-50%, -50%);",
        "font-size: 0.8rem;",
        "font-weight: bold;",
        "color: #333;"
    };
    write_css_block(fp, ".chyronToggle .text, .centreToggle .text", toggle_text_props, 7);

    // .chyronToggle .on, .chyronToggle .off, .centreToggle .on, .centreToggle .off
    const char *toggle_on_off_props[] = {
        "position: absolute;",
        "top: 50%;",
        "transform: translateY(-50%);",
        "font-size: 0.7rem;",
        "color: #666;"
    };
    write_css_block(fp, ".chyronToggle .on, .chyronToggle .off,\n.centreToggle .on, .centreToggle .off", toggle_on_off_props, 5);

    // .chyronToggle .on, .centreToggle .on
    const char *toggle_on_props[] = {
        "left: 0.5em;"
    };
    write_css_block(fp, ".chyronToggle .on, .centreToggle .on", toggle_on_props, 1);

    // .chyronToggle .off, .centreToggle .off
    const char *toggle_off_props[] = {
        "right: 0.5em;"
    };
    write_css_block(fp, ".chyronToggle .off, .centreToggle .off", toggle_off_props, 1);

    // .autoComplete_options
    const char *autocomplete_props[] = {
        "position: relative;"
    };
    write_css_block(fp, ".autoComplete_options", autocomplete_props, 1);

    // .ss-selected
    const char *ss_selected_props[] = {
        "font-weight: bold;",
        "color: #007bff;"
    };
    write_css_block(fp, ".ss-selected", ss_selected_props, 2);

    // .options-search-controls
    const char *options_search_controls_props[] = {
        "display: flex;",
        "flex-direction: column;",
        "gap: 1rem;"
    };
    write_css_block(fp, ".options-search-controls", options_search_controls_props, 3);

    // .page-edit
    const char *page_edit_props[] = {
        "position: absolute;",
        "top: 1rem;",
        "right: 1rem;",
        "z-index: 100;"
    };
    write_css_block(fp, ".page-edit", page_edit_props, 4);

    // .page-edit-button
    const char *page_edit_button_props[] = {
        "background-color: #007bff;",
        "color: white;",
        "border: none;",
        "border-radius: 4px;",
        "padding: 0.5rem;",
        "cursor: pointer;",
        "text-decoration: none;",
        "display: inline-block;"
    };
    write_css_block(fp, ".page-edit-button", page_edit_button_props, 8);

    // .page-edit-button:hover
    const char *page_edit_button_hover_props[] = {
        "background-color: #0056b3;"
    };
    write_css_block(fp, ".page-edit-button:hover", page_edit_button_hover_props, 1);

    // .icon
    const char *icon_props[] = {
        "display: inline-block;"
    };
    write_css_block(fp, ".icon", icon_props, 1);

    // Responsive Media Query
    fprintf(fp, "@media screen and (max-width: 768px) {\n");
    fprintf(fp, "    .navbar-menu {\n");
    fprintf(fp, "        flex-direction: column;\n");
    fprintf(fp, "    }\n\n");
    fprintf(fp, "    .navbar-start, .navbar-end {\n");
    fprintf(fp, "        flex-direction: column;\n");
    fprintf(fp, "        align-items: flex-start;\n");
    fprintf(fp, "    }\n\n");
    fprintf(fp, "    .tile.is-2 {\n");
    fprintf(fp, "        width: 100%;\n");
    fprintf(fp, "    }\n");
    fprintf(fp, "}\n");

    fclose(fp);
    return 0;
}
