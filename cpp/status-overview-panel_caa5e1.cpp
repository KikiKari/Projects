// abstraction-provenance: {"artifact_sha256": "2066113ad02a50b289f225a8453b112fd5b8bb1311a4c7affb2a8a144265b092", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "cpp"}
// status-overview-panel.css — portiert nach cpp
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <vector>

struct Declaration {
    std::string property;
    std::string value;
};

struct Rule {
    std::string selector;
    std::vector<Declaration> declarations;
    bool blank;
};

class CssBuilder {
public:
    void addRule(const std::string& selector, const std::vector<Declaration>& declarations) {
        rules.push_back(Rule{selector, declarations, false});
    }

    void addBlankLine() {
        rules.push_back(Rule{"", {}, true});
    }

    void write(std::ostream& out) const {
        for (const Rule& rule : rules) {
            if (rule.blank) {
                out << "\n";
                continue;
            }

            out << rule.selector << " { ";
            for (size_t i = 0; i < rule.declarations.size(); ++i) {
                out << rule.declarations[i].property << ":" << rule.declarations[i].value << ";";
                if (i + 1 < rule.declarations.size()) {
                    out << " ";
                }
            }
            out << " }\n";
        }
    }

private:
    std::vector<Rule> rules;
};

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Usage: " << argv[0] << " <output-file>\n";
        return 1;
    }

    CssBuilder css;

    css.addRule(".overview-row", {
        {"display", "grid"},
        {"grid-template-columns", "24px minmax(0,1fr) 11px 22px auto"},
        {"gap", "7px"},
        {"align-items", "center"},
        {"margin", "6px 0"}
    });
    css.addRule(".overview-row input", {
        {"min-width", "0"},
        {"width", "100%"}
    });
    css.addRule(".overview-state", {
        {"width", "11px"},
        {"height", "11px"},
        {"border-radius", "50%"},
        {"background", "#888"}
    });
    css.addRule(".overview-state.online", {
        {"background", "var(--good)"},
        {"box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)"}
    });
    css.addRule(".overview-state.offline", {
        {"background", "var(--bad)"},
        {"box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"}
    });
    css.addRule(".overview-state.checking", {
        {"background", "var(--warn)"}
    });
    css.addRule(".overview-state.error", {
        {"background", "#e6c200"}
    });
    css.addRule(".overview-count", {
        {"font-size", "11px"},
        {"text-align", "center"},
        {"font-variant-numeric", "tabular-nums"}
    });
    css.addRule(".overview-actions", {
        {"display", "grid"},
        {"grid-template-columns", "44px repeat(2,minmax(0,1fr))"},
        {"gap", "6px"},
        {"align-items", "stretch"}
    });
    css.addRule(".overview-actions button", {
        {"min-width", "0"},
        {"padding", "8px 2px"},
        {"font-size", "11px"},
        {"white-space", "nowrap"}
    });
    css.addBlankLine();

    css.addRule("#overview-rows", {
        {"display", "flex"},
        {"flex-direction", "column"}
    });
    css.addRule(".monitor-settings > label:not(.option-row)", {
        {"display", "block"},
        {"margin", "12px 0"}
    });
    css.addRule(".monitor-settings .option-row input", {
        {"appearance", "auto"},
        {"width", "13px"},
        {"height", "13px"},
        {"min-width", "13px"},
        {"background", "none"}
    });
    css.addRule(".overview-link", {
        {"padding", "8px 0"},
        {"border-bottom", "1px solid #bbb"},
        {"overflow-wrap", "anywhere"}
    });
    css.addRule(".overview-link p", {
        {"margin", "4px 0"}
    });
    css.addBlankLine();

    css.addRule(".overview-row .overview-retry", {
        {"width", "24px"},
        {"min-width", "24px"},
        {"height", "26px"},
        {"min-height", "26px"},
        {"padding", "0"},
        {"background-image", "var(--icon-reset)"},
        {"background-size", "20px"},
        {"background-position", "center"},
        {"background-repeat", "no-repeat"}
    });
    css.addBlankLine();

    css.addRule(".top-setting input", {
        {"appearance", "auto"},
        {"-webkit-appearance", "checkbox"},
        {"width", "13px"},
        {"height", "13px"},
        {"min-width", "13px"},
        {"background", "none"}
    });
    css.addBlankLine();

    css.addRule(".overview-visually-hidden", {
        {"position", "absolute"},
        {"width", "1px"},
        {"height", "1px"},
        {"padding", "0"},
        {"margin", "-1px"},
        {"overflow", "hidden"},
        {"clip", "rect(0,0,0,0)"},
        {"white-space", "nowrap"},
        {"border", "0"}
    });
    css.addRule(".overview-row[hidden]", {
        {"display", "none"}
    });

    std::ofstream out(argv[1]);
    if (!out) {
        std::cerr << "Cannot open output file: " << argv[1] << "\n";
        return 1;
    }

    css.write(out);
    return 0;
}
