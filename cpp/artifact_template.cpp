// abstraction-provenance: {"artifact_sha256": "6b7f1c856e6a8843cb789a3786161956d96ac1500baf406ac01796a3e10dc123", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "cpp"}
// artifact_template.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/artifact_template.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

struct Declaration {
    std::string property;
    std::string value;
};

struct Rule {
    std::string selector;
    std::vector<Declaration> declarations;
};

struct Keyframe {
    std::string selector;
    std::vector<Declaration> declarations;
};

static Rule makeRule(
    std::string selector,
    std::initializer_list<std::pair<std::string, std::string>> declarations
) {
    Rule rule{std::move(selector), {}};
    for (const auto& declaration : declarations) {
        rule.declarations.push_back({declaration.first, declaration.second});
    }
    return rule;
}

static void writeRule(std::ostream& out, const Rule& rule) {
    out << rule.selector << "{\n";
    for (const auto& declaration : rule.declarations) {
        out << "  " << declaration.property << ":" << declaration.value << ";\n";
    }
    out << "}\n";
}

static void writeKeyframes(std::ostream& out, const std::vector<Keyframe>& frames) {
    out << "@keyframes pulse{\n";
    for (const auto& frame : frames) {
        out << "  " << frame.selector << "{";
        for (std::size_t i = 0; i < frame.declarations.size(); ++i) {
            const auto& declaration = frame.declarations[i];
            if (i != 0) {
                out << ";";
            }
            out << declaration.property << ":" << declaration.value;
        }
        out << "}\n";
    }
    out << "}\n";
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Verwendung: " << argv[0] << " <Ausgabedatei>\n";
        return 1;
    }

    const std::vector<Rule> rules = {
        makeRule(":root", {
            {"--bg", "#ffffff"}, {"--soft", "#f6f7f9"}, {"--line", "#e3e6ea"},
            {"--text", "#16191d"}, {"--muted", "#6b7280"}, {"--accent", "#2481cc"},
            {"--accent-soft", "#e8f2fb"}, {"--discord", "#5865f2"},
            {"--discord-soft", "#eceefe"}, {"--ok", "#15803d"}, {"--ok-soft", "#e7f6ec"},
            {"--err", "#b91c1c"}, {"--err-soft", "#fdeceb"}, {"--warn", "#b45309"},
            {"--warn-soft", "#fdf3e3"}, {"color-scheme", "light"}
        }),
        makeRule("*", {{"box-sizing", "border-box"}}),
        makeRule("body", {
            {"margin", "0"}, {"background", "var(--bg)"}, {"color", "var(--text)"},
            {"font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"}
        }),
        makeRule(".wrap", {
            {"max-width", "940px"}, {"margin", "0 auto"}, {"padding", "4px 2px 40px"}
        }),
        makeRule("h1", {{"font-size", "20px"}, {"margin", "0 0 4px"}}),
        makeRule("h2", {
            {"font-size", "14px"}, {"margin", "26px 0 10px"},
            {"text-transform", "uppercase"}, {"letter-spacing", ".05em"},
            {"color", "var(--muted)"}, {"font-weight", "650"}
        }),
        makeRule(".sub", {
            {"color", "var(--muted)"}, {"font-size", "13px"}, {"margin", "0 0 12px"}
        }),
        makeRule(".bar", {
            {"display", "flex"}, {"gap", "8px"}, {"flex-wrap", "wrap"},
            {"align-items", "center"}, {"margin", "12px 0 6px"}
        }),
        makeRule("select,input", {
            {"font", "inherit"}, {"border", "1px solid var(--line)"},
            {"border-radius", "8px"}, {"padding", "7px 10px"},
            {"background", "var(--bg)"}, {"color", "var(--text)"}
        }),
        makeRule("button", {
            {"font", "inherit"}, {"font-weight", "600"},
            {"border", "1px solid var(--line)"}, {"background", "var(--bg)"},
            {"color", "var(--text)"}, {"border-radius", "8px"},
            {"padding", "7px 13px"}, {"cursor", "pointer"}
        }),
        makeRule("button.primary", {
            {"background", "var(--accent)"}, {"border-color", "var(--accent)"},
            {"color", "#fff"}
        }),
        makeRule("button:disabled", {{"opacity", ".55"}, {"cursor", "default"}}),
        makeRule(".live", {
            {"display", "inline-flex"}, {"align-items", "center"}, {"gap", "7px"},
            {"font-size", "12.5px"}, {"color", "var(--muted)"}, {"font-weight", "600"}
        }),
        makeRule(".dot", {
            {"width", "9px"}, {"height", "9px"}, {"border-radius", "50%"},
            {"background", "var(--ok)"}, {"animation", "pulse 1.8s infinite"}
        }),
        makeRule(".dot.paused", {{"background", "var(--muted)"}, {"animation", "none"}}),
        makeRule(".dot.err", {{"background", "var(--err)"}, {"animation", "none"}}),
        makeRule(".chips", {
            {"display", "flex"}, {"gap", "6px"}, {"flex-wrap", "wrap"},
            {"margin", "8px 0 4px"}
        }),
        makeRule(".chip", {
            {"font-size", "11.5px"}, {"padding", "3px 9px"}, {"border-radius", "99px"},
            {"background", "var(--ok-soft)"}, {"color", "var(--ok)"},
            {"font-weight", "650"}
        }),
        makeRule(".chip.off", {{"background", "var(--soft)"}, {"color", "var(--muted)"}}),
        makeRule(".chip.mode", {
            {"background", "var(--accent-soft)"}, {"color", "var(--accent)"}
        }),
        makeRule(".chip.warn", {
            {"background", "var(--warn-soft)"}, {"color", "var(--warn)"}
        }),
        makeRule(".card", {
            {"border", "1px solid var(--line)"}, {"border-radius", "12px"},
            {"padding", "14px 16px"}, {"margin-bottom", "10px"}
        }),
        makeRule(".head", {
            {"display", "flex"}, {"gap", "11px"}, {"align-items", "flex-start"}
        }),
        makeRule(".avatar", {
            {"width", "38px"}, {"height", "38px"}, {"border-radius", "50%"},
            {"object-fit", "cover"}, {"background", "var(--soft)"}, {"flex", "none"}
        }),
        makeRule(".title", {
            {"font-weight", "650"}, {"font-size", "15px"}, {"display", "flex"},
            {"gap", "7px"}, {"align-items", "center"}, {"flex-wrap", "wrap"}
        }),
        makeRule(".meta", {
            {"color", "var(--muted)"}, {"font-size", "12.5px"}, {"margin-top", "2px"}
        }),
        makeRule(".desc", {
            {"font-size", "13.5px"}, {"margin-top", "7px"}, {"white-space", "pre-wrap"}
        }),
        makeRule(".tag", {
            {"font-size", "11px"}, {"padding", "2px 7px"}, {"border-radius", "5px"},
            {"background", "var(--soft)"}, {"color", "var(--muted)"},
            {"font-weight", "650"}
        }),
        makeRule(".tag.tg", {
            {"background", "var(--accent-soft)"}, {"color", "var(--accent)"}
        }),
        makeRule(".tag.dc", {
            {"background", "var(--discord-soft)"}, {"color", "var(--discord)"}
        }),
        makeRule(".tag.ok", {{"background", "var(--ok-soft)"}, {"color", "var(--ok)"}}),
        makeRule(".tag.no", {
            {"background", "var(--err-soft)"}, {"color", "var(--err)"}
        }),
        makeRule(".score", {
            {"font-variant-numeric", "tabular-nums"}, {"font-size", "11.5px"},
            {"color", "var(--muted)"}, {"border", "1px solid var(--line)"},
            {"border-radius", "5px"}, {"padding", "1px 6px"}
        }),
        makeRule(".stream", {
            {"max-height", "430px"}, {"overflow", "auto"},
            {"border", "1px solid var(--line)"}, {"border-radius", "10px"},
            {"padding", "4px 12px"}, {"margin-top", "11px"},
            {"background", "var(--soft)"}
        }),
        makeRule(".post", {
            {"border-left", "3px solid var(--accent-soft)"}, {"padding", "6px 0 6px 11px"},
            {"margin", "9px 0"}, {"background", "var(--bg)"},
            {"border-radius", "0 6px 6px 0"}, {"padding-right", "8px"}
        }),
        makeRule(".post.fresh", {
            {"border-left-color", "var(--ok)"}, {"background", "#f3fbf5"}
        }),
        makeRule(".when", {{"color", "var(--muted)"}, {"font-size", "12px"}}),
        makeRule(".txt", {
            {"font-size", "13.5px"}, {"white-space", "pre-wrap"},
            {"margin-top", "3px"}, {"word-break", "break-word"}
        }),
        makeRule(".reac", {
            {"font-size", "12px"}, {"color", "var(--muted)"}, {"margin-top", "4px"}
        }),
        makeRule(".new-badge", {
            {"background", "var(--ok)"}, {"color", "#fff"}, {"font-size", "10.5px"},
            {"font-weight", "700"}, {"padding", "1px 6px"}, {"border-radius", "4px"},
            {"margin-left", "6px"}
        }),
        makeRule(".empty", {
            {"color", "var(--muted)"}, {"border", "1px dashed var(--line)"},
            {"border-radius", "10px"}, {"padding", "16px"}, {"text-align", "center"},
            {"font-size", "13.5px"}
        }),
        makeRule(".errbox", {
            {"background", "var(--err-soft)"}, {"border", "1px solid #f5c6c2"},
            {"color", "var(--err)"}, {"padding", "9px 12px"},
            {"border-radius", "8px"}, {"font-size", "13px"}, {"margin-top", "8px"}
        }),
        makeRule(".note", {
            {"background", "var(--soft)"}, {"border", "1px solid var(--line)"},
            {"border-radius", "10px"}, {"padding", "12px 14px"},
            {"font-size", "13.5px"}, {"color", "var(--muted)"}, {"margin-top", "18px"}
        }),
        makeRule(".note b", {{"color", "var(--text)"}}),
        makeRule("code", {
            {"background", "var(--soft)"}, {"padding", "1px 5px"},
            {"border-radius", "4px"}, {"font-size", "12.5px"},
            {"font-family", "ui-monospace,SFMono-Regular,Menlo,monospace"}
        }),
        makeRule("a", {{"color", "var(--accent)"}, {"text-decoration", "none"}}),
        makeRule("a:hover", {{"text-decoration", "underline"}}),
        makeRule("details", {
            {"margin-top", "20px"}, {"border", "1px solid var(--line)"},
            {"border-radius", "12px"}, {"padding", "12px 14px"}
        }),
        makeRule("summary", {
            {"cursor", "pointer"}, {"font-weight", "650"}, {"font-size", "14px"}
        })
    };

    const std::vector<Keyframe> pulseFrames = {
        {"0%,100%", {{"opacity", "1"}}},
        {"50%", {{"opacity", ".3"}}}
    };

    std::ofstream out(argv[1], std::ios::binary);
    if (!out) {
        std::cerr << "Datei kann nicht geschrieben werden: " << argv[1] << '\n';
        return 1;
    }

    out << "/* abstraction-provenance: {\"artifact_sha256\": \"52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba\", \"source_sha256\": \"16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0\", \"target_language\": \"css\"} */\n"
        << "/* artifact_template.html — portiert nach css */\n"
        << "/* Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html */\n"
        << "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n";

    for (const auto& rule : rules) {
        if (rule.selector == "code") {
            writeRule(out, rule);
        } else if (rule.selector == "a:hover") {
            writeRule(out, rule);
        } else {
            writeRule(out, rule);
        }

        if (rule.selector == ".dot.err") {
            writeKeyframes(out, pulseFrames);
        }
    }

    if (!out) {
        std::cerr << "Fehler beim Schreiben der Datei: " << argv[1] << '\n';
        return 1;
    }

    return 0;
}
