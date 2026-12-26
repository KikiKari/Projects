// abstraction-provenance: {"artifact_sha256": "cfd33ccc2aad53f44544a25df843029fae75e76781118fc65f3401baad670043", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "cpp"}
// OnboardingandProjects_canvablock.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <vector>
#include <utility>

using namespace std;

struct Decl {
    string prop;
    string value;
};

struct Rule {
    string selector;
    vector<Decl> decls;
};

struct KeyframeStep {
    string selector;
    vector<Decl> decls;
};

struct Keyframes {
    string name;
    vector<KeyframeStep> steps;
};

string indent(int n) {
    return string(n, ' ');
}

void writeDecls(ostream& out, const vector<Decl>& decls, int level) {
    for (const auto& d : decls) {
        out << indent(level) << d.prop << ": " << d.value << ";\n";
    }
}

void writeRule(ostream& out, const Rule& rule) {
    out << rule.selector << " {\n";
    writeDecls(out, rule.decls, 2);
    out << "}\n\n";
}

void writeKeyframes(ostream& out, const Keyframes& kf) {
    out << "@keyframes " << kf.name << " {\n";
    for (const auto& step : kf.steps) {
        out << "  " << step.selector << " {\n";
        writeDecls(out, step.decls, 4);
        out << "  }\n";
    }
    out << "}\n\n";
}

void writeRoot(ostream& out) {
    vector<pair<string, string>> colorTokens = {
        {"bg", "#FAF8F4"},
        {"surface", "#FFFFFF"},
        {"surface-2", "#F1EEE7"},
        {"ink", "#1B1A17"},
        {"ink-2", "#3C3A34"},
        {"muted", "#6E6A61"},
        {"line", "#E5E1D8"},
        {"line-strong", "#D4CFC3"},
        {"accent", "#A8542F"},
        {"accent-press", "#8E4526"},
        {"accent-tint", "#F1E5DD"},
        {"on-accent", "#FFFFFF"},
        {"accent-2", "#2E7D7B"},
        {"accent-2-press", "#225E5B"},
        {"accent-3", "#C77D2E"},
        {"footer-bg", "#191815"},
        {"footer-fg", "#EFEAE0"},
        {"footer-muted", "#9A958A"}
    };

    vector<pair<string, string>> typeTokens = {
        {"font-display", "'Newsreader', Georgia, 'Times New Roman', serif"},
        {"font-sans", "'Hanken Grotesk', system-ui, -apple-system, sans-serif"},
        {"font-mono", "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace"}
    };

    vector<pair<string, string>> radiusTokens = {
        {"radius-sm", "6px"},
        {"radius-md", "10px"},
        {"radius-lg", "18px"},
        {"radius-pill", "999px"}
    };

    vector<pair<string, string>> shadowTokens = {
        {"shadow-sm", "0 1px 2px rgba(27, 26, 23, .06)"},
        {"shadow-md", "0 10px 30px -16px rgba(27, 26, 23, .22)"},
        {"shadow-lg", "0 34px 70px -34px rgba(27, 26, 23, .32)"}
    };

    out << ":root {\n";
    out << "  /* ===== Color tokens ===== */\n";
    for (const auto& p : colorTokens) {
        out << "  --" << p.first << ": " << p.second << ";\n";
    }
    out << "  /* ===== Type tokens ===== */\n";
    for (const auto& p : typeTokens) {
        out << "  --" << p.first << ": " << p.second << ";\n";
    }
    out << "  /* ===== Radius tokens ===== */\n";
    for (const auto& p : radiusTokens) {
        out << "  --" << p.first << ": " << p.second << ";\n";
    }
    out << "  /* ===== Shadow tokens ===== */\n";
    for (const auto& p : shadowTokens) {
        out << "  --" << p.first << ": " << p.second << ";\n";
    }
    out << "}\n\n";
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        cerr << "Usage: " << argv[0] << " <output-file>\n";
        return 1;
    }

    ofstream out(argv[1]);
    if (!out) {
        cerr << "Cannot open output file: " << argv[1] << "\n";
        return 1;
    }

    out << "/* abstraction-provenance: {\"artifact_sha256\": \"780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d\", \"source_sha256\": \"96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836\", \"target_language\": \"css\"} */\n";
    out << "/* OnboardingandProjects_canvablock.html — portiert nach css */\n";
    out << "/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */\n";
    out << "/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */\n\n";

    writeRoot(out);

    writeRule(out, {"*", {{"box-sizing", "border-box"}}});
    writeRule(out, {"html,\nbody", {{"margin", "0"}, {"padding", "0"}}});
    writeRule(out, {"body", {{"background", "var(--bg)"}}});
    writeRule(out, {"a", {{"color", "inherit"}}});

    vector<Keyframes> keyframes = {
        {
            "verbIn",
            {
                {"from", {{"opacity", "0"}, {"transform", "translateY(.55em)"}}},
                {"to", {{"opacity", "1"}, {"transform", "none"}}}
            }
        },
        {
            "orbFloat",
            {
                {"0%, 100%", {{"transform", "translateY(0)"}}},
                {"50%", {{"transform", "translateY(-9px)"}}}
            }
        },
        {
            "orbShimmer",
            {
                {"from", {{"transform", "rotate(0deg)"}}},
                {"to", {{"transform", "rotate(360deg)"}}}
            }
        },
        {
            "stripeMove",
            {
                {"from", {{"background-position", "0 0"}}},
                {"to", {{"background-position", "12px 0"}}}
            }
        },
        {
            "softGlow",
            {
                {"0%, 100%", {{"opacity", ".55"}}},
                {"50%", {{"opacity", ".9"}}}
            }
        },
        {
            "auroraFlicker",
            {
                {"0%", {{"opacity", ".32"}}},
                {"12%", {{"opacity", ".72"}}},
                {"24%", {{"opacity", ".4"}}},
                {"38%", {{"opacity", ".85"}}},
                {"52%", {{"opacity", ".46"}}},
                {"66%", {{"opacity", ".78"}}},
                {"80%", {{"opacity", ".5"}}},
                {"100%", {{"opacity", ".34"}}}
            }
        },
        {
            "auroraDrift",
            {
                {"0%, 100%", {{"transform", "translateY(0) rotate(0deg) scale(1)"}}},
                {"50%", {{"transform", "translateY(-6%) rotate(9deg) scale(1.09)"}}}
            }
        },
        {
            "auroraHue",
            {
                {"from", {{"filter", "blur(7px) hue-rotate(-22deg)"}}},
                {"to", {{"filter", "blur(10px) hue-rotate(46deg)"}}}
            }
        },
        {
            "heroKenburns",
            {
                {"0%", {{"transform", "scale(1.06) translate(0, 0)"}}},
                {"50%", {{"transform", "scale(1.14) translate(-2.5%, -2%)"}}},
                {"100%", {{"transform", "scale(1.06) translate(0, 0)"}}}
            }
        },
        {
            "cloudDrift1",
            {
                {"0%, 100%", {{"transform", "translate(0, 0)"}}},
                {"50%", {{"transform", "translate(10%, -6%)"}}}
            }
        },
        {
            "cloudDrift2",
            {
                {"0%, 100%", {{"transform", "translate(0, 0)"}}},
                {"50%", {{"transform", "translate(-9%, 5%)"}}}
            }
        },
        {
            "cloudDrift3",
            {
                {"0%, 100%", {{"transform", "translate(0, 0)"}}},
                {"50%", {{"transform", "translate(6%, 8%)"}}}
            }
        },
        {
            "auroraSpin",
            {
                {"from", {{"transform", "rotate(0deg)"}}},
                {"to", {{"transform", "rotate(360deg)"}}}
            }
        },
        {
            "cloudOrbit",
            {
                {"from", {{"transform", "rotate(0deg)"}}},
                {"to", {{"transform", "rotate(360deg)"}}}
            }
        }
    };

    for (const auto& kf : keyframes) {
        writeKeyframes(out, kf);
    }

    writeRule(out, {"::selection", {{"background", "var(--accent-tint)"}, {"color", "var(--ink)"}}});

    return 0;
}
