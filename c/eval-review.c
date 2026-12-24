// abstraction-provenance: {"artifact_sha256": "f03dfd1837c3fe2bc5ebbd36570032f8eb70f5a32cfdf1aff702cbe571220278", "source_sha256": "63aefcaed5736baa675c1711ca9e943a6a6ab62c564c553403bbd1cca8a84a8a", "target_language": "c"}
// eval-review.css — portiert nach c
// Quelle: css, Projects@abstractions:css/eval-review.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>

typedef struct {
    const char *property;
    const char *value;
} Declaration;

typedef struct {
    const char *comment;
    const char *selector;
    const Declaration *declarations;
    size_t declaration_count;
} Rule;

#define D(property, value) { property, value }
#define RULE(comment, selector, declarations) \
    { comment, selector, declarations, sizeof(declarations) / sizeof((declarations)[0]) }

static const Declaration root[] = {
    D("--bg", "#faf9f5"),
    D("--surface", "#ffffff"),
    D("--border", "#e8e6dc"),
    D("--text", "#141413"),
    D("--text-muted", "#b0aea5"),
    D("--accent", "#d97757"),
    D("--accent-hover", "#c4613f"),
    D("--green", "#788c5d"),
    D("--green-bg", "#eef2e8"),
    D("--red", "#c44"),
    D("--red-bg", "#fceaea"),
    D("--header-bg", "#141413"),
    D("--header-text", "#faf9f5"),
    D("--radius", "6px")
};

static const Declaration universal[] = {
    D("box-sizing", "border-box"),
    D("margin", "0"),
    D("padding", "0")
};

static const Declaration body[] = {
    D("font-family", "'Lora', Georgia, serif"),
    D("background", "var(--bg)"),
    D("color", "var(--text)"),
    D("height", "100vh"),
    D("display", "flex"),
    D("flex-direction", "column")
};

static const Declaration header[] = {
    D("background", "var(--header-bg)"),
    D("color", "var(--header-text)"),
    D("padding", "1rem 2rem"),
    D("display", "flex"),
    D("justify-content", "space-between"),
    D("align-items", "center"),
    D("flex-shrink", "0")
};

static const Declaration header_h1[] = {
    D("font-family", "'Poppins', sans-serif"),
    D("font-size", "1.25rem"),
    D("font-weight", "600")
};

static const Declaration header_instructions[] = {
    D("font-size", "0.8rem"),
    D("opacity", "0.7"),
    D("margin-top", "0.25rem")
};

static const Declaration header_progress[] = {
    D("font-size", "0.875rem"),
    D("opacity", "0.8"),
    D("text-align", "right")
};

static const Declaration main_content[] = {
    D("flex", "1"),
    D("overflow-y", "auto"),
    D("padding", "1.5rem 2rem"),
    D("display", "flex"),
    D("flex-direction", "column"),
    D("gap", "1.25rem")
};

static const Declaration section[] = {
    D("background", "var(--surface)"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "var(--radius)"),
    D("flex-shrink", "0")
};

static const Declaration section_header[] = {
    D("font-family", "'Poppins', sans-serif"),
    D("padding", "0.75rem 1rem"),
    D("font-size", "0.75rem"),
    D("font-weight", "500"),
    D("text-transform", "uppercase"),
    D("letter-spacing", "0.05em"),
    D("color", "var(--text-muted)"),
    D("border-bottom", "1px solid var(--border)"),
    D("background", "var(--bg)")
};

static const Declaration section_body[] = {
    D("padding", "1rem")
};

static const Declaration config_badge[] = {
    D("display", "inline-block"),
    D("padding", "0.2rem 0.625rem"),
    D("border-radius", "9999px"),
    D("font-family", "'Poppins', sans-serif"),
    D("font-size", "0.6875rem"),
    D("font-weight", "600"),
    D("text-transform", "uppercase"),
    D("letter-spacing", "0.03em"),
    D("margin-left", "0.75rem"),
    D("vertical-align", "middle")
};

static const Declaration config_primary[] = {
    D("background", "rgba(33, 150, 243, 0.12)"),
    D("color", "#1976d2")
};

static const Declaration config_baseline[] = {
    D("background", "rgba(255, 193, 7, 0.15)"),
    D("color", "#f57f17")
};

static const Declaration prompt_text[] = {
    D("white-space", "pre-wrap"),
    D("font-size", "0.9375rem"),
    D("line-height", "1.6")
};

static const Declaration output_file[] = {
    D("border", "1px solid var(--border)"),
    D("border-radius", "var(--radius)"),
    D("overflow", "hidden")
};

static const Declaration output_file_adjacent[] = {
    D("margin-top", "1rem")
};

static const Declaration output_file_header[] = {
    D("padding", "0.5rem 0.75rem"),
    D("font-size", "0.8rem"),
    D("font-weight", "600"),
    D("color", "var(--text-muted)"),
    D("background", "var(--bg)"),
    D("border-bottom", "1px solid var(--border)"),
    D("font-family", "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace"),
    D("display", "flex"),
    D("justify-content", "space-between"),
    D("align-items", "center")
};

static const Declaration dl_button[] = {
    D("font-size", "0.7rem"),
    D("color", "var(--accent)"),
    D("text-decoration", "none"),
    D("cursor", "pointer"),
    D("font-family", "-apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif"),
    D("font-weight", "500"),
    D("opacity", "0.8")
};

static const Declaration dl_button_hover[] = {
    D("opacity", "1"),
    D("text-decoration", "underline")
};

static const Declaration output_file_content[] = {
    D("padding", "0.75rem"),
    D("overflow-x", "auto")
};

static const Declaration output_pre[] = {
    D("font-size", "0.8125rem"),
    D("line-height", "1.5"),
    D("white-space", "pre-wrap"),
    D("word-break", "break-word"),
    D("font-family", "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace")
};

static const Declaration output_img[] = {
    D("max-width", "100%"),
    D("height", "auto"),
    D("border-radius", "4px")
};

static const Declaration output_iframe[] = {
    D("width", "100%"),
    D("height", "600px"),
    D("border", "none")
};

static const Declaration output_table[] = {
    D("border-collapse", "collapse"),
    D("font-size", "0.8125rem"),
    D("width", "100%")
};

static const Declaration output_cells[] = {
    D("border", "1px solid var(--border)"),
    D("padding", "0.375rem 0.5rem"),
    D("text-align", "left")
};

static const Declaration output_th[] = {
    D("background", "var(--bg)"),
    D("font-weight", "600")
};

static const Declaration download_link[] = {
    D("display", "inline-flex"),
    D("align-items", "center"),
    D("gap", "0.5rem"),
    D("padding", "0.5rem 1rem"),
    D("background", "var(--bg)"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "4px"),
    D("color", "var(--accent)"),
    D("text-decoration", "none"),
    D("font-size", "0.875rem"),
    D("cursor", "pointer")
};

static const Declaration download_link_hover[] = {
    D("background", "var(--border)")
};

static const Declaration empty_state[] = {
    D("color", "var(--text-muted)"),
    D("font-style", "italic"),
    D("padding", "2rem"),
    D("text-align", "center")
};

static const Declaration prev_feedback[] = {
    D("background", "var(--bg)"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "4px"),
    D("padding", "0.625rem 0.75rem"),
    D("margin-top", "0.75rem"),
    D("font-size", "0.8125rem"),
    D("color", "var(--text-muted)"),
    D("line-height", "1.5")
};

static const Declaration prev_feedback_label[] = {
    D("font-size", "0.7rem"),
    D("font-weight", "600"),
    D("text-transform", "uppercase"),
    D("letter-spacing", "0.04em"),
    D("margin-bottom", "0.25rem"),
    D("color", "var(--text-muted)")
};

static const Declaration feedback_textarea[] = {
    D("width", "100%"),
    D("min-height", "100px"),
    D("padding", "0.75rem"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "4px"),
    D("font-family", "inherit"),
    D("font-size", "0.9375rem"),
    D("line-height", "1.5"),
    D("resize", "vertical"),
    D("color", "var(--text)")
};

static const Declaration feedback_focus[] = {
    D("outline", "none"),
    D("border-color", "var(--accent)"),
    D("box-shadow", "0 0 0 3px rgba(37, 99, 235, 0.1)")
};

static const Declaration feedback_status[] = {
    D("font-size", "0.75rem"),
    D("color", "var(--text-muted)"),
    D("margin-top", "0.5rem"),
    D("min-height", "1.1em")
};

static const Declaration grades_toggle[] = {
    D("display", "flex"),
    D("align-items", "center"),
    D("cursor", "pointer"),
    D("user-select", "none")
};

static const Declaration grades_toggle_hover[] = {
    D("color", "var(--accent)")
};

static const Declaration grades_arrow[] = {
    D("margin-right", "0.5rem"),
    D("transition", "transform 0.15s"),
    D("font-size", "0.75rem")
};

static const Declaration grades_arrow_open[] = {
    D("transform", "rotate(90deg)")
};

static const Declaration grades_content[] = {
    D("display", "none"),
    D("margin-top", "0.75rem")
};

static const Declaration grades_content_open[] = {
    D("display", "block")
};

static const Declaration grades_summary[] = {
    D("font-size", "0.875rem"),
    D("margin-bottom", "0.75rem"),
    D("display", "flex"),
    D("align-items", "center"),
    D("gap", "0.5rem")
};

static const Declaration grade_badge[] = {
    D("display", "inline-block"),
    D("padding", "0.125rem 0.5rem"),
    D("border-radius", "9999px"),
    D("font-size", "0.75rem"),
    D("font-weight", "600")
};

static const Declaration grade_pass[] = {
    D("background", "var(--green-bg)"),
    D("color", "var(--green)")
};

static const Declaration grade_fail[] = {
    D("background", "var(--red-bg)"),
    D("color", "var(--red)")
};

static const Declaration assertion_list[] = {
    D("list-style", "none")
};

static const Declaration assertion_item[] = {
    D("padding", "0.625rem 0"),
    D("border-bottom", "1px solid var(--border)"),
    D("font-size", "0.8125rem")
};

static const Declaration assertion_last[] = {
    D("border-bottom", "none")
};

static const Declaration assertion_status[] = {
    D("font-weight", "600"),
    D("margin-right", "0.5rem")
};

static const Declaration assertion_status_pass[] = {
    D("color", "var(--green)")
};

static const Declaration assertion_status_fail[] = {
    D("color", "var(--red)")
};

static const Declaration assertion_evidence[] = {
    D("color", "var(--text-muted)"),
    D("font-size", "0.75rem"),
    D("margin-top", "0.25rem"),
    D("padding-left", "1.5rem")
};

static const Declaration view_tabs[] = {
    D("display", "flex"),
    D("gap", "0"),
    D("padding", "0 2rem"),
    D("background", "var(--bg)"),
    D("border-bottom", "1px solid var(--border)"),
    D("flex-shrink", "0")
};

static const Declaration view_tab[] = {
    D("font-family", "'Poppins', sans-serif"),
    D("padding", "0.625rem 1.25rem"),
    D("font-size", "0.8125rem"),
    D("font-weight", "500"),
    D("cursor", "pointer"),
    D("border", "none"),
    D("background", "none"),
    D("color", "var(--text-muted)"),
    D("border-bottom", "2px solid transparent"),
    D("transition", "all 0.15s")
};

static const Declaration view_tab_hover[] = {
    D("color", "var(--text)")
};

static const Declaration view_tab_active[] = {
    D("color", "var(--accent)"),
    D("border-bottom-color", "var(--accent)")
};

static const Declaration view_panel[] = {
    D("display", "none")
};

static const Declaration view_panel_active[] = {
    D("display", "flex"),
    D("flex-direction", "column"),
    D("flex", "1"),
    D("overflow", "hidden")
};

static const Declaration benchmark_view[] = {
    D("padding", "1.5rem 2rem"),
    D("overflow-y", "auto"),
    D("flex", "1")
};

static const Declaration benchmark_table[] = {
    D("border-collapse", "collapse"),
    D("background", "var(--surface)"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "var(--radius)"),
    D("font-size", "0.8125rem"),
    D("width", "100%"),
    D("margin-bottom", "1.5rem")
};

static const Declaration benchmark_cells[] = {
    D("padding", "0.625rem 0.75rem"),
    D("text-align", "left"),
    D("border", "1px solid var(--border)")
};

static const Declaration benchmark_th[] = {
    D("font-family", "'Poppins', sans-serif"),
    D("background", "var(--header-bg)"),
    D("color", "var(--header-text)"),
    D("font-weight", "500"),
    D("font-size", "0.75rem"),
    D("text-transform", "uppercase"),
    D("letter-spacing", "0.04em")
};

static const Declaration benchmark_row_hover[] = {
    D("background", "var(--bg)")
};

static const Declaration benchmark_row_with[] = {
    D("background", "rgba(33, 150, 243, 0.06)")
};

static const Declaration benchmark_row_without[] = {
    D("background", "rgba(255, 193, 7, 0.06)")
};

static const Declaration benchmark_row_with_hover[] = {
    D("background", "rgba(33, 150, 243, 0.12)")
};

static const Declaration benchmark_row_without_hover[] = {
    D("background", "rgba(255, 193, 7, 0.12)")
};

static const Declaration benchmark_row_avg[] = {
    D("font-weight", "600"),
    D("border-top", "2px solid var(--border)")
};

static const Declaration benchmark_row_avg_with[] = {
    D("background", "rgba(33, 150, 243, 0.12)")
};

static const Declaration benchmark_row_avg_without[] = {
    D("background", "rgba(255, 193, 7, 0.12)")
};

static const Declaration benchmark_delta_positive[] = {
    D("color", "var(--green)"),
    D("font-weight", "600")
};

static const Declaration benchmark_delta_negative[] = {
    D("color", "var(--red)"),
    D("font-weight", "600")
};

static const Declaration benchmark_notes[] = {
    D("background", "var(--surface)"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "var(--radius)"),
    D("padding", "1rem")
};

static const Declaration benchmark_notes_h3[] = {
    D("font-family", "'Poppins', sans-serif"),
    D("font-size", "0.875rem"),
    D("margin-bottom", "0.75rem")
};

static const Declaration benchmark_notes_ul[] = {
    D("list-style", "disc"),
    D("padding-left", "1.25rem")
};

static const Declaration benchmark_notes_li[] = {
    D("font-size", "0.8125rem"),
    D("line-height", "1.6"),
    D("margin-bottom", "0.375rem")
};

static const Declaration benchmark_empty[] = {
    D("color", "var(--text-muted)"),
    D("font-style", "italic"),
    D("text-align", "center"),
    D("padding", "3rem")
};

static const Declaration nav[] = {
    D("display", "flex"),
    D("justify-content", "space-between"),
    D("align-items", "center"),
    D("padding", "1rem 2rem"),
    D("border-top", "1px solid var(--border)"),
    D("background", "var(--surface)"),
    D("flex-shrink", "0")
};

static const Declaration nav_button[] = {
    D("font-family", "'Poppins', sans-serif"),
    D("padding", "0.5rem 1.25rem"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "var(--radius)"),
    D("background", "var(--surface)"),
    D("cursor", "pointer"),
    D("font-size", "0.875rem"),
    D("font-weight", "500"),
    D("color", "var(--text)"),
    D("transition", "all 0.15s")
};

static const Declaration nav_button_hover[] = {
    D("background", "var(--bg)"),
    D("border-color", "var(--text-muted)")
};

static const Declaration nav_button_disabled[] = {
    D("opacity", "0.4"),
    D("cursor", "not-allowed")
};

static const Declaration done_button[] = {
    D("font-family", "'Poppins', sans-serif"),
    D("padding", "0.5rem 1.5rem"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "var(--radius)"),
    D("background", "var(--surface)"),
    D("color", "var(--text)"),
    D("cursor", "pointer"),
    D("font-size", "0.875rem"),
    D("font-weight", "500"),
    D("transition", "all 0.15s")
};

static const Declaration done_button_hover[] = {
    D("background", "var(--bg)"),
    D("border-color", "var(--text-muted)")
};

static const Declaration done_button_ready[] = {
    D("border", "none"),
    D("background", "var(--accent)"),
    D("color", "white"),
    D("font-weight", "600")
};

static const Declaration done_button_ready_hover[] = {
    D("background", "var(--accent-hover)")
};

static const Declaration done_overlay[] = {
    D("display", "none"),
    D("position", "fixed"),
    D("inset", "0"),
    D("background", "rgba(0, 0, 0, 0.5)"),
    D("z-index", "100"),
    D("justify-content", "center"),
    D("align-items", "center")
};

static const Declaration done_overlay_visible[] = {
    D("display", "flex")
};

static const Declaration done_card[] = {
    D("background", "var(--surface)"),
    D("border-radius", "12px"),
    D("padding", "2rem 3rem"),
    D("text-align", "center"),
    D("box-shadow", "0 20px 60px rgba(0, 0, 0, 0.3)"),
    D("max-width", "500px")
};

static const Declaration done_card_h2[] = {
    D("font-size", "1.5rem"),
    D("margin-bottom", "0.5rem")
};

static const Declaration done_card_p[] = {
    D("color", "var(--text-muted)"),
    D("margin-bottom", "1.5rem"),
    D("line-height", "1.5")
};

static const Declaration done_card_button_row[] = {
    D("display", "flex"),
    D("gap", "0.5rem"),
    D("justify-content", "center")
};

static const Declaration done_card_button[] = {
    D("padding", "0.5rem 1.25rem"),
    D("border", "1px solid var(--border)"),
    D("border-radius", "var(--radius)"),
    D("background", "var(--surface)"),
    D("cursor", "pointer"),
    D("font-size", "0.875rem")
};

static const Declaration done_card_button_hover[] = {
    D("background", "var(--bg)")
};

static const Declaration toast[] = {
    D("position", "fixed"),
    D("bottom", "5rem"),
    D("left", "50%"),
    D("transform", "translateX(-50%)"),
    D("background", "var(--header-bg)"),
    D("color", "var(--header-text)"),
    D("padding", "0.625rem 1.25rem"),
    D("border-radius", "var(--radius)"),
    D("font-size", "0.875rem"),
    D("opacity", "0"),
    D("transition", "opacity 0.3s"),
    D("pointer-events", "none"),
    D("z-index", "200")
};

static const Declaration toast_visible[] = {
    D("opacity", "1")
};

static const Rule rules[] = {
    RULE(NULL, ":root", root),
    RULE(NULL, "*", universal),
    RULE(NULL, "body", body),

    RULE("---- Header ----", ".header", header),
    RULE(NULL, ".header h1", header_h1),
    RULE(NULL, ".header .instructions", header_instructions),
    RULE(NULL, ".header .progress", header_progress),

    RULE("---- Main content ----", ".main", main_content),

    RULE("---- Sections ----", ".section", section),
    RULE(NULL, ".section-header", section_header),
    RULE(NULL, ".section-body", section_body),

    RULE("---- Config badge ----", ".config-badge", config_badge),
    RULE(NULL, ".config-badge.config-primary", config_primary),
    RULE(NULL, ".config-badge.config-baseline", config_baseline),

    RULE("---- Prompt ----", ".prompt-text", prompt_text),

    RULE("---- Outputs ----", ".output-file", output_file),
    RULE(NULL, ".output-file + .output-file", output_file_adjacent),
    RULE(NULL, ".output-file-header", output_file_header),
    RULE(NULL, ".output-file-header .dl-btn", dl_button),
    RULE(NULL, ".output-file-header .dl-btn:hover", dl_button_hover),
    RULE(NULL, ".output-file-content", output_file_content),
    RULE(NULL, ".output-file-content pre", output_pre),
    RULE(NULL, ".output-file-content img", output_img),
    RULE(NULL, ".output-file-content iframe", output_iframe),
    RULE(NULL, ".output-file-content table", output_table),
    RULE(NULL, ".output-file-content table td,\n.output-file-content table th", output_cells),
    RULE(NULL, ".output-file-content table th", output_th),
    RULE(NULL, ".output-file-content .download-link", download_link),
    RULE(NULL, ".output-file-content .download-link:hover", download_link_hover),
    RULE(NULL, ".empty-state", empty_state),

    RULE("---- Feedback ----", ".prev-feedback", prev_feedback),
    RULE(NULL, ".prev-feedback-label", prev_feedback_label),
    RULE(NULL, ".feedback-textarea", feedback_textarea),
    RULE(NULL, ".feedback-textarea:focus", feedback_focus),
    RULE(NULL, ".feedback-status", feedback_status),

    RULE("---- Grades (collapsible) ----", ".grades-toggle", grades_toggle),
    RULE(NULL, ".grades-toggle:hover", grades_toggle_hover),
    RULE(NULL, ".grades-toggle .arrow", grades_arrow),
    RULE(NULL, ".grades-toggle .arrow.open", grades_arrow_open),
    RULE(NULL, ".grades-content", grades_content),
    RULE(NULL, ".grades-content.open", grades_content_open),
    RULE(NULL, ".grades-summary", grades_summary),
    RULE(NULL, ".grade-badge", grade_badge),
    RULE(NULL, ".grade-pass", grade_pass),
    RULE(NULL, ".grade-fail", grade_fail),
    RULE(NULL, ".assertion-list", assertion_list),
    RULE(NULL, ".assertion-item", assertion_item),
    RULE(NULL, ".assertion-item:last-child", assertion_last),
    RULE(NULL, ".assertion-status", assertion_status),
    RULE(NULL, ".assertion-status.pass", assertion_status_pass),
    RULE(NULL, ".assertion-status.fail", assertion_status_fail),
    RULE(NULL, ".assertion-evidence", assertion_evidence),

    RULE("---- View tabs ----", ".view-tabs", view_tabs),
    RULE(NULL, ".view-tab", view_tab),
    RULE(NULL, ".view-tab:hover", view_tab_hover),
    RULE(NULL, ".view-tab.active", view_tab_active),
    RULE(NULL, ".view-panel", view_panel),
    RULE(NULL, ".view-panel.active", view_panel_active),

    RULE("---- Benchmark view ----", ".benchmark-view", benchmark_view),
    RULE(NULL, ".benchmark-table", benchmark_table),
    RULE(NULL, ".benchmark-table th,\n.benchmark-table td", benchmark_cells),
    RULE(NULL, ".benchmark-table th", benchmark_th),
    RULE(NULL, ".benchmark-table tr:hover", benchmark_row_hover),
    RULE(NULL, ".benchmark-table tr.benchmark-row-with", benchmark_row_with),
    RULE(NULL, ".benchmark-table tr.benchmark-row-without", benchmark_row_without),
    RULE(NULL, ".benchmark-table tr.benchmark-row-with:hover", benchmark_row_with_hover),
    RULE(NULL, ".benchmark-table tr.benchmark-row-without:hover", benchmark_row_without_hover),
    RULE(NULL, ".benchmark-table tr.benchmark-row-avg", benchmark_row_avg),
    RULE(NULL, ".benchmark-table tr.benchmark-row-avg.benchmark-row-with", benchmark_row_avg_with),
    RULE(NULL, ".benchmark-table tr.benchmark-row-avg.benchmark-row-without", benchmark_row_avg_without),
    RULE(NULL, ".benchmark-delta-positive", benchmark_delta_positive),
    RULE(NULL, ".benchmark-delta-negative", benchmark_delta_negative),
    RULE(NULL, ".benchmark-notes", benchmark_notes),
    RULE(NULL, ".benchmark-notes h3", benchmark_notes_h3),
    RULE(NULL, ".benchmark-notes ul", benchmark_notes_ul),
    RULE(NULL, ".benchmark-notes li", benchmark_notes_li),
    RULE(NULL, ".benchmark-empty", benchmark_empty),

    RULE("---- Navigation ----", ".nav", nav),
    RULE(NULL, ".nav-btn", nav_button),
    RULE(NULL, ".nav-btn:hover:not(:disabled)", nav_button_hover),
    RULE(NULL, ".nav-btn:disabled", nav_button_disabled),
    RULE(NULL, ".done-btn", done_button),
    RULE(NULL, ".done-btn:hover", done_button_hover),
    RULE(NULL, ".done-btn.ready", done_button_ready),
    RULE(NULL, ".done-btn.ready:hover", done_button_ready_hover),

    RULE("---- Done overlay ----", ".done-overlay", done_overlay),
    RULE(NULL, ".done-overlay.visible", done_overlay_visible),
    RULE(NULL, ".done-card", done_card),
    RULE(NULL, ".done-card h2", done_card_h2),
    RULE(NULL, ".done-card p", done_card_p),
    RULE(NULL, ".done-card .btn-row", done_card_button_row),
    RULE(NULL, ".done-card button", done_card_button),
    RULE(NULL, ".done-card button:hover", done_card_button_hover),

    RULE("---- Toast ----", ".toast", toast),
    RULE(NULL, ".toast.visible", toast_visible)
};

static int write_css(FILE *output)
{
    size_t i;
    size_t j;

    if (fprintf(output,
                "/* abstraction-provenance: {\"artifact_sha256\": "
                "\"d20cc8b68fe5b1b7d37694b7d7255c60a870b7de1e05b672f4f91c9dec72f7a1\", "
                "\"source_sha256\": "
                "\"32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37\", "
                "\"target_language\": \"css\"} */\n"
                "/* eval-review.html — portiert nach css */\n"
                "/* Quelle: html, Projects@python-hardener:python-hardener/eval-review.html */\n"
                "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n") < 0) {
        return -1;
    }

    for (i = 0; i < sizeof(rules) / sizeof(rules[0]); ++i) {
        const Rule *rule = &rules[i];

        if (rule->comment != NULL &&
            fprintf(output, "/* %s */\n", rule->comment) < 0) {
            return -1;
        }

        if (fprintf(output, "%s {\n", rule->selector) < 0) {
            return -1;
        }

        for (j = 0; j < rule->declaration_count; ++j) {
            if (fprintf(output, "  %s: %s;\n",
                        rule->declarations[j].property,
                        rule->declarations[j].value) < 0) {
                return -1;
            }
        }

        if (fputs("}\n\n", output) == EOF) {
            return -1;
        }
    }

    return ferror(output) ? -1 : 0;
}

int main(int argc, char **argv)
{
    FILE *output;
    int result;

    if (argc != 2) {
        fprintf(stderr, "Usage: %s <output-file>\n", argv[0]);
        return EXIT_FAILURE;
    }

    output = fopen(argv[1], "wb");
    if (output == NULL) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    result = write_css(output);
    if (fclose(output) != 0) {
        perror(argv[1]);
        return EXIT_FAILURE;
    }

    if (result != 0) {
        fprintf(stderr, "Error writing CSS to %s\n", argv[1]);
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
