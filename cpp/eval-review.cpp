// abstraction-provenance: {"artifact_sha256": "5529fb34ee316ffd62e0764ca6c8dcd93f29796e1f766e8e9818f4009a1c70a0", "source_sha256": "63aefcaed5736baa675c1711ca9e943a6a6ab62c564c553403bbd1cca8a84a8a", "target_language": "cpp"}
// eval-review.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/eval-review.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

struct Node {
    bool isComment;
    std::string selector;
    std::string text;
    std::vector<std::pair<std::string, std::string>> declarations;
};

class CssDocument {
public:
    void comment(const std::string& text) {
        nodes.push_back({true, "", text, {}});
    }

    void rule(
        const std::string& selector,
        std::initializer_list<std::pair<std::string, std::string>> declarations
    ) {
        nodes.push_back({false, selector, "", declarations});
    }

    void write(std::ostream& out) const {
        for (const auto& node : nodes) {
            if (node.isComment) {
                out << "/* " << node.text << " */\n";
                continue;
            }

            out << node.selector << " {\n";
            for (const auto& declaration : node.declarations) {
                out << "  " << declaration.first << ": "
                    << declaration.second << ";\n";
            }
            out << "}\n\n";
        }
    }

private:
    std::vector<Node> nodes;
};

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Usage: " << argv[0] << " <output-file>\n";
        return 1;
    }

    CssDocument css;

    css.comment("abstraction-provenance: {\"artifact_sha256\": \"d20cc8b68fe5b1b7d37694b7d7255c60a870b7de1e05b672f4f91c9dec72f7a1\", \"source_sha256\": \"32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37\", \"target_language\": \"css\"}");
    css.comment("eval-review.html — portiert nach css");
    css.comment("Quelle: html, Projects@python-hardener:python-hardener/eval-review.html");
    css.comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py");

    css.rule(":root", {
        {"--bg", "#faf9f5"},
        {"--surface", "#ffffff"},
        {"--border", "#e8e6dc"},
        {"--text", "#141413"},
        {"--text-muted", "#b0aea5"},
        {"--accent", "#d97757"},
        {"--accent-hover", "#c4613f"},
        {"--green", "#788c5d"},
        {"--green-bg", "#eef2e8"},
        {"--red", "#c44"},
        {"--red-bg", "#fceaea"},
        {"--header-bg", "#141413"},
        {"--header-text", "#faf9f5"},
        {"--radius", "6px"}
    });

    css.rule("*", {
        {"box-sizing", "border-box"},
        {"margin", "0"},
        {"padding", "0"}
    });

    css.rule("body", {
        {"font-family", "'Lora', Georgia, serif"},
        {"background", "var(--bg)"},
        {"color", "var(--text)"},
        {"height", "100vh"},
        {"display", "flex"},
        {"flex-direction", "column"}
    });

    css.comment("---- Header ----");
    css.rule(".header", {
        {"background", "var(--header-bg)"},
        {"color", "var(--header-text)"},
        {"padding", "1rem 2rem"},
        {"display", "flex"},
        {"justify-content", "space-between"},
        {"align-items", "center"},
        {"flex-shrink", "0"}
    });

    css.rule(".header h1", {
        {"font-family", "'Poppins', sans-serif"},
        {"font-size", "1.25rem"},
        {"font-weight", "600"}
    });

    css.rule(".header .instructions", {
        {"font-size", "0.8rem"},
        {"opacity", "0.7"},
        {"margin-top", "0.25rem"}
    });

    css.rule(".header .progress", {
        {"font-size", "0.875rem"},
        {"opacity", "0.8"},
        {"text-align", "right"}
    });

    css.comment("---- Main content ----");
    css.rule(".main", {
        {"flex", "1"},
        {"overflow-y", "auto"},
        {"padding", "1.5rem 2rem"},
        {"display", "flex"},
        {"flex-direction", "column"},
        {"gap", "1.25rem"}
    });

    css.comment("---- Sections ----");
    css.rule(".section", {
        {"background", "var(--surface)"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "var(--radius)"},
        {"flex-shrink", "0"}
    });

    css.rule(".section-header", {
        {"font-family", "'Poppins', sans-serif"},
        {"padding", "0.75rem 1rem"},
        {"font-size", "0.75rem"},
        {"font-weight", "500"},
        {"text-transform", "uppercase"},
        {"letter-spacing", "0.05em"},
        {"color", "var(--text-muted)"},
        {"border-bottom", "1px solid var(--border)"},
        {"background", "var(--bg)"}
    });

    css.rule(".section-body", {
        {"padding", "1rem"}
    });

    css.comment("---- Config badge ----");
    css.rule(".config-badge", {
        {"display", "inline-block"},
        {"padding", "0.2rem 0.625rem"},
        {"border-radius", "9999px"},
        {"font-family", "'Poppins', sans-serif"},
        {"font-size", "0.6875rem"},
        {"font-weight", "600"},
        {"text-transform", "uppercase"},
        {"letter-spacing", "0.03em"},
        {"margin-left", "0.75rem"},
        {"vertical-align", "middle"}
    });

    css.rule(".config-badge.config-primary", {
        {"background", "rgba(33, 150, 243, 0.12)"},
        {"color", "#1976d2"}
    });

    css.rule(".config-badge.config-baseline", {
        {"background", "rgba(255, 193, 7, 0.15)"},
        {"color", "#f57f17"}
    });

    css.comment("---- Prompt ----");
    css.rule(".prompt-text", {
        {"white-space", "pre-wrap"},
        {"font-size", "0.9375rem"},
        {"line-height", "1.6"}
    });

    css.comment("---- Outputs ----");
    css.rule(".output-file", {
        {"border", "1px solid var(--border)"},
        {"border-radius", "var(--radius)"},
        {"overflow", "hidden"}
    });

    css.rule(".output-file + .output-file", {
        {"margin-top", "1rem"}
    });

    css.rule(".output-file-header", {
        {"padding", "0.5rem 0.75rem"},
        {"font-size", "0.8rem"},
        {"font-weight", "600"},
        {"color", "var(--text-muted)"},
        {"background", "var(--bg)"},
        {"border-bottom", "1px solid var(--border)"},
        {"font-family", "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace"},
        {"display", "flex"},
        {"justify-content", "space-between"},
        {"align-items", "center"}
    });

    css.rule(".output-file-header .dl-btn", {
        {"font-size", "0.7rem"},
        {"color", "var(--accent)"},
        {"text-decoration", "none"},
        {"cursor", "pointer"},
        {"font-family", "-apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif"},
        {"font-weight", "500"},
        {"opacity", "0.8"}
    });

    css.rule(".output-file-header .dl-btn:hover", {
        {"opacity", "1"},
        {"text-decoration", "underline"}
    });

    css.rule(".output-file-content", {
        {"padding", "0.75rem"},
        {"overflow-x", "auto"}
    });

    css.rule(".output-file-content pre", {
        {"font-size", "0.8125rem"},
        {"line-height", "1.5"},
        {"white-space", "pre-wrap"},
        {"word-break", "break-word"},
        {"font-family", "'SF Mono', SFMono-Regular, Consolas, 'Liberation Mono', Menlo, monospace"}
    });

    css.rule(".output-file-content img", {
        {"max-width", "100%"},
        {"height", "auto"},
        {"border-radius", "4px"}
    });

    css.rule(".output-file-content iframe", {
        {"width", "100%"},
        {"height", "600px"},
        {"border", "none"}
    });

    css.rule(".output-file-content table", {
        {"border-collapse", "collapse"},
        {"font-size", "0.8125rem"},
        {"width", "100%"}
    });

    css.rule(".output-file-content table td,\n.output-file-content table th", {
        {"border", "1px solid var(--border)"},
        {"padding", "0.375rem 0.5rem"},
        {"text-align", "left"}
    });

    css.rule(".output-file-content table th", {
        {"background", "var(--bg)"},
        {"font-weight", "600"}
    });

    css.rule(".output-file-content .download-link", {
        {"display", "inline-flex"},
        {"align-items", "center"},
        {"gap", "0.5rem"},
        {"padding", "0.5rem 1rem"},
        {"background", "var(--bg)"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "4px"},
        {"color", "var(--accent)"},
        {"text-decoration", "none"},
        {"font-size", "0.875rem"},
        {"cursor", "pointer"}
    });

    css.rule(".output-file-content .download-link:hover", {
        {"background", "var(--border)"}
    });

    css.rule(".empty-state", {
        {"color", "var(--text-muted)"},
        {"font-style", "italic"},
        {"padding", "2rem"},
        {"text-align", "center"}
    });

    css.comment("---- Feedback ----");
    css.rule(".prev-feedback", {
        {"background", "var(--bg)"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "4px"},
        {"padding", "0.625rem 0.75rem"},
        {"margin-top", "0.75rem"},
        {"font-size", "0.8125rem"},
        {"color", "var(--text-muted)"},
        {"line-height", "1.5"}
    });

    css.rule(".prev-feedback-label", {
        {"font-size", "0.7rem"},
        {"font-weight", "600"},
        {"text-transform", "uppercase"},
        {"letter-spacing", "0.04em"},
        {"margin-bottom", "0.25rem"},
        {"color", "var(--text-muted)"}
    });

    css.rule(".feedback-textarea", {
        {"width", "100%"},
        {"min-height", "100px"},
        {"padding", "0.75rem"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "4px"},
        {"font-family", "inherit"},
        {"font-size", "0.9375rem"},
        {"line-height", "1.5"},
        {"resize", "vertical"},
        {"color", "var(--text)"}
    });

    css.rule(".feedback-textarea:focus", {
        {"outline", "none"},
        {"border-color", "var(--accent)"},
        {"box-shadow", "0 0 0 3px rgba(37, 99, 235, 0.1)"}
    });

    css.rule(".feedback-status", {
        {"font-size", "0.75rem"},
        {"color", "var(--text-muted)"},
        {"margin-top", "0.5rem"},
        {"min-height", "1.1em"}
    });

    css.comment("---- Grades (collapsible) ----");
    css.rule(".grades-toggle", {
        {"display", "flex"},
        {"align-items", "center"},
        {"cursor", "pointer"},
        {"user-select", "none"}
    });

    css.rule(".grades-toggle:hover", {
        {"color", "var(--accent)"}
    });

    css.rule(".grades-toggle .arrow", {
        {"margin-right", "0.5rem"},
        {"transition", "transform 0.15s"},
        {"font-size", "0.75rem"}
    });

    css.rule(".grades-toggle .arrow.open", {
        {"transform", "rotate(90deg)"}
    });

    css.rule(".grades-content", {
        {"display", "none"},
        {"margin-top", "0.75rem"}
    });

    css.rule(".grades-content.open", {
        {"display", "block"}
    });

    css.rule(".grades-summary", {
        {"font-size", "0.875rem"},
        {"margin-bottom", "0.75rem"},
        {"display", "flex"},
        {"align-items", "center"},
        {"gap", "0.5rem"}
    });

    css.rule(".grade-badge", {
        {"display", "inline-block"},
        {"padding", "0.125rem 0.5rem"},
        {"border-radius", "9999px"},
        {"font-size", "0.75rem"},
        {"font-weight", "600"}
    });

    css.rule(".grade-pass", {
        {"background", "var(--green-bg)"},
        {"color", "var(--green)"}
    });

    css.rule(".grade-fail", {
        {"background", "var(--red-bg)"},
        {"color", "var(--red)"}
    });

    css.rule(".assertion-list", {
        {"list-style", "none"}
    });

    css.rule(".assertion-item", {
        {"padding", "0.625rem 0"},
        {"border-bottom", "1px solid var(--border)"},
        {"font-size", "0.8125rem"}
    });

    css.rule(".assertion-item:last-child", {
        {"border-bottom", "none"}
    });

    css.rule(".assertion-status", {
        {"font-weight", "600"},
        {"margin-right", "0.5rem"}
    });

    css.rule(".assertion-status.pass", {
        {"color", "var(--green)"}
    });

    css.rule(".assertion-status.fail", {
        {"color", "var(--red)"}
    });

    css.rule(".assertion-evidence", {
        {"color", "var(--text-muted)"},
        {"font-size", "0.75rem"},
        {"margin-top", "0.25rem"},
        {"padding-left", "1.5rem"}
    });

    css.comment("---- View tabs ----");
    css.rule(".view-tabs", {
        {"display", "flex"},
        {"gap", "0"},
        {"padding", "0 2rem"},
        {"background", "var(--bg)"},
        {"border-bottom", "1px solid var(--border)"},
        {"flex-shrink", "0"}
    });

    css.rule(".view-tab", {
        {"font-family", "'Poppins', sans-serif"},
        {"padding", "0.625rem 1.25rem"},
        {"font-size", "0.8125rem"},
        {"font-weight", "500"},
        {"cursor", "pointer"},
        {"border", "none"},
        {"background", "none"},
        {"color", "var(--text-muted)"},
        {"border-bottom", "2px solid transparent"},
        {"transition", "all 0.15s"}
    });

    css.rule(".view-tab:hover", {
        {"color", "var(--text)"}
    });

    css.rule(".view-tab.active", {
        {"color", "var(--accent)"},
        {"border-bottom-color", "var(--accent)"}
    });

    css.rule(".view-panel", {
        {"display", "none"}
    });

    css.rule(".view-panel.active", {
        {"display", "flex"},
        {"flex-direction", "column"},
        {"flex", "1"},
        {"overflow", "hidden"}
    });

    css.comment("---- Benchmark view ----");
    css.rule(".benchmark-view", {
        {"padding", "1.5rem 2rem"},
        {"overflow-y", "auto"},
        {"flex", "1"}
    });

    css.rule(".benchmark-table", {
        {"border-collapse", "collapse"},
        {"background", "var(--surface)"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "var(--radius)"},
        {"font-size", "0.8125rem"},
        {"width", "100%"},
        {"margin-bottom", "1.5rem"}
    });

    css.rule(".benchmark-table th,\n.benchmark-table td", {
        {"padding", "0.625rem 0.75rem"},
        {"text-align", "left"},
        {"border", "1px solid var(--border)"}
    });

    css.rule(".benchmark-table th", {
        {"font-family", "'Poppins', sans-serif"},
        {"background", "var(--header-bg)"},
        {"color", "var(--header-text)"},
        {"font-weight", "500"},
        {"font-size", "0.75rem"},
        {"text-transform", "uppercase"},
        {"letter-spacing", "0.04em"}
    });

    css.rule(".benchmark-table tr:hover", {
        {"background", "var(--bg)"}
    });

    css.rule(".benchmark-table tr.benchmark-row-with", {
        {"background", "rgba(33, 150, 243, 0.06)"}
    });

    css.rule(".benchmark-table tr.benchmark-row-without", {
        {"background", "rgba(255, 193, 7, 0.06)"}
    });

    css.rule(".benchmark-table tr.benchmark-row-with:hover", {
        {"background", "rgba(33, 150, 243, 0.12)"}
    });

    css.rule(".benchmark-table tr.benchmark-row-without:hover", {
        {"background", "rgba(255, 193, 7, 0.12)"}
    });

    css.rule(".benchmark-table tr.benchmark-row-avg", {
        {"font-weight", "600"},
        {"border-top", "2px solid var(--border)"}
    });

    css.rule(".benchmark-table tr.benchmark-row-avg.benchmark-row-with", {
        {"background", "rgba(33, 150, 243, 0.12)"}
    });

    css.rule(".benchmark-table tr.benchmark-row-avg.benchmark-row-without", {
        {"background", "rgba(255, 193, 7, 0.12)"}
    });

    css.rule(".benchmark-delta-positive", {
        {"color", "var(--green)"},
        {"font-weight", "600"}
    });

    css.rule(".benchmark-delta-negative", {
        {"color", "var(--red)"},
        {"font-weight", "600"}
    });

    css.rule(".benchmark-notes", {
        {"background", "var(--surface)"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "var(--radius)"},
        {"padding", "1rem"}
    });

    css.rule(".benchmark-notes h3", {
        {"font-family", "'Poppins', sans-serif"},
        {"font-size", "0.875rem"},
        {"margin-bottom", "0.75rem"}
    });

    css.rule(".benchmark-notes ul", {
        {"list-style", "disc"},
        {"padding-left", "1.25rem"}
    });

    css.rule(".benchmark-notes li", {
        {"font-size", "0.8125rem"},
        {"line-height", "1.6"},
        {"margin-bottom", "0.375rem"}
    });

    css.rule(".benchmark-empty", {
        {"color", "var(--text-muted)"},
        {"font-style", "italic"},
        {"text-align", "center"},
        {"padding", "3rem"}
    });

    css.comment("---- Navigation ----");
    css.rule(".nav", {
        {"display", "flex"},
        {"justify-content", "space-between"},
        {"align-items", "center"},
        {"padding", "1rem 2rem"},
        {"border-top", "1px solid var(--border)"},
        {"background", "var(--surface)"},
        {"flex-shrink", "0"}
    });

    css.rule(".nav-btn", {
        {"font-family", "'Poppins', sans-serif"},
        {"padding", "0.5rem 1.25rem"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "var(--radius)"},
        {"background", "var(--surface)"},
        {"cursor", "pointer"},
        {"font-size", "0.875rem"},
        {"font-weight", "500"},
        {"color", "var(--text)"},
        {"transition", "all 0.15s"}
    });

    css.rule(".nav-btn:hover:not(:disabled)", {
        {"background", "var(--bg)"},
        {"border-color", "var(--text-muted)"}
    });

    css.rule(".nav-btn:disabled", {
        {"opacity", "0.4"},
        {"cursor", "not-allowed"}
    });

    css.rule(".done-btn", {
        {"font-family", "'Poppins', sans-serif"},
        {"padding", "0.5rem 1.5rem"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "var(--radius)"},
        {"background", "var(--surface)"},
        {"color", "var(--text)"},
        {"cursor", "pointer"},
        {"font-size", "0.875rem"},
        {"font-weight", "500"},
        {"transition", "all 0.15s"}
    });

    css.rule(".done-btn:hover", {
        {"background", "var(--bg)"},
        {"border-color", "var(--text-muted)"}
    });

    css.rule(".done-btn.ready", {
        {"border", "none"},
        {"background", "var(--accent)"},
        {"color", "white"},
        {"font-weight", "600"}
    });

    css.rule(".done-btn.ready:hover", {
        {"background", "var(--accent-hover)"}
    });

    css.comment("---- Done overlay ----");
    css.rule(".done-overlay", {
        {"display", "none"},
        {"position", "fixed"},
        {"inset", "0"},
        {"background", "rgba(0, 0, 0, 0.5)"},
        {"z-index", "100"},
        {"justify-content", "center"},
        {"align-items", "center"}
    });

    css.rule(".done-overlay.visible", {
        {"display", "flex"}
    });

    css.rule(".done-card", {
        {"background", "var(--surface)"},
        {"border-radius", "12px"},
        {"padding", "2rem 3rem"},
        {"text-align", "center"},
        {"box-shadow", "0 20px 60px rgba(0, 0, 0, 0.3)"},
        {"max-width", "500px"}
    });

    css.rule(".done-card h2", {
        {"font-size", "1.5rem"},
        {"margin-bottom", "0.5rem"}
    });

    css.rule(".done-card p", {
        {"color", "var(--text-muted)"},
        {"margin-bottom", "1.5rem"},
        {"line-height", "1.5"}
    });

    css.rule(".done-card .btn-row", {
        {"display", "flex"},
        {"gap", "0.5rem"},
        {"justify-content", "center"}
    });

    css.rule(".done-card button", {
        {"padding", "0.5rem 1.25rem"},
        {"border", "1px solid var(--border)"},
        {"border-radius", "var(--radius)"},
        {"background", "var(--surface)"},
        {"cursor", "pointer"},
        {"font-size", "0.875rem"}
    });

    css.rule(".done-card button:hover", {
        {"background", "var(--bg)"}
    });

    css.comment("---- Toast ----");
    css.rule(".toast", {
        {"position", "fixed"},
        {"bottom", "5rem"},
        {"left", "50%"},
        {"transform", "translateX(-50%)"},
        {"background", "var(--header-bg)"},
        {"color", "var(--header-text)"},
        {"padding", "0.625rem 1.25rem"},
        {"border-radius", "var(--radius)"},
        {"font-size", "0.875rem"},
        {"opacity", "0"},
        {"transition", "opacity 0.3s"},
        {"pointer-events", "none"},
        {"z-index", "200"}
    });

    css.rule(".toast.visible", {
        {"opacity", "1"}
    });

    std::ofstream output(argv[1], std::ios::binary);
    if (!output) {
        std::cerr << "Could not open output file: " << argv[1] << '\n';
        return 1;
    }

    css.write(output);
    if (!output) {
        std::cerr << "Failed while writing output file: " << argv[1] << '\n';
        return 1;
    }

    return 0;
}
