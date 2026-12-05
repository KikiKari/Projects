// abstraction-provenance: {"artifact_sha256": "2c84bb561642a98092520d1800cb3cc93e7068bb3d4c96f5fedb5c3452862663", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "cpp"}
// 3d_f358b1.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/3d_f358b1.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

namespace css {

struct Decl {
    std::string prop;
    std::string value;
};

enum class Kind { Comment, Rule, Media };

struct Node {
    Kind kind = Kind::Rule;
    std::string text;
    std::vector<Decl> decls;
    std::vector<Node> children;
};

inline Decl decl(std::string p, std::string v) {
    return Decl{std::move(p), std::move(v)};
}

inline Node comment(std::string t) {
    Node n;
    n.kind = Kind::Comment;
    n.text = std::move(t);
    return n;
}

inline Node rule(std::string sel, std::vector<Decl> ds) {
    Node n;
    n.kind = Kind::Rule;
    n.text = std::move(sel);
    n.decls = std::move(ds);
    return n;
}

inline Node media(std::string prelude, std::vector<Node> kids) {
    Node n;
    n.kind = Kind::Media;
    n.text = std::move(prelude);
    n.children = std::move(kids);
    return n;
}

void write(std::ostream& os, const Node& n, int depth) {
    const std::string ind(static_cast<std::size_t>(depth) * 2, ' ');
    switch (n.kind) {
    case Kind::Comment:
        os << ind << "/* " << n.text << " */\n";
        break;
    case Kind::Rule:
        os << ind << n.text << "{\n";
        for (const Decl& d : n.decls) {
            os << ind << "  " << d.prop << ":" << d.value << ";\n";
        }
        os << ind << "}\n";
        break;
    case Kind::Media:
        os << ind << n.text << "{\n";
        for (std::size_t i = 0; i < n.children.size(); ++i) {
            write(os, n.children[i], depth + 1);
            if (i + 1 < n.children.size()) {
                os << "\n";
            }
        }
        os << ind << "}\n";
        break;
    }
}

std::string render(const std::vector<Node>& sheet) {
    std::ostringstream os;
    for (std::size_t i = 0; i < sheet.size(); ++i) {
        write(os, sheet[i], 0);
        if (i + 1 < sheet.size()) {
            os << "\n";
        }
    }
    return os.str();
}

} // namespace css

static std::vector<css::Node> buildSheet() {
    using css::comment;
    using css::decl;
    using css::media;
    using css::rule;

    std::vector<css::Node> sheet;

    sheet.push_back(comment(
        "abstraction-provenance: {\"artifact_sha256\": "
        "\"b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6\", "
        "\"source_sha256\": "
        "\"f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9\", "
        "\"target_language\": \"css\"}"));
    sheet.push_back(comment("3d.html \u2014 portiert nach css"));
    sheet.push_back(comment("Quelle: html, Projects@Telegram-Monitor:public/3d.html"));
    sheet.push_back(comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"));

    sheet.push_back(rule(":root", {
        decl("--bg", "#fbfaf7"),
        decl("--panel", "#fff"),
        decl("--line", "#e6e3dc"),
        decl("--text", "#16191d"),
        decl("--muted", "#5f6773"),
        decl("--ac", "#2481cc"),
        decl("--buehne", "#0e1420"),
        decl("--buehne-line", "#1d2739"),
        decl("color-scheme", "light"),
    }));

    sheet.push_back(media("@media (prefers-color-scheme: dark)", {
        rule(":root", {
            decl("--bg", "#0f1115"),
            decl("--panel", "#171a21"),
            decl("--line", "#262b36"),
            decl("--text", "#f2f4f8"),
            decl("--muted", "#9aa3b2"),
            decl("color-scheme", "dark"),
        }),
    }));

    sheet.push_back(rule("*", {
        decl("box-sizing", "border-box"),
    }));

    sheet.push_back(rule("body", {
        decl("margin", "0"),
        decl("background", "var(--bg)"),
        decl("color", "var(--text)"),
        decl("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"),
    }));

    sheet.push_back(rule(".wrap", {
        decl("max-width", "1240px"),
        decl("margin", "0 auto"),
        decl("padding", "34px 22px 60px"),
    }));

    sheet.push_back(rule(".technik", {
        decl("font-size", "12px"),
        decl("font-weight", "700"),
        decl("letter-spacing", ".1em"),
        decl("text-transform", "uppercase"),
        decl("color", "var(--ac)"),
        decl("margin", "0 0 10px"),
    }));

    sheet.push_back(rule("h1", {
        decl("font-size", "clamp(30px,5vw,52px)"),
        decl("line-height", "1.05"),
        decl("margin", "0 0 14px"),
        decl("letter-spacing", "-.03em"),
    }));

    sheet.push_back(rule(".lede", {
        decl("font-size", "16.5px"),
        decl("color", "var(--muted)"),
        decl("max-width", "62ch"),
        decl("margin", "0 0 26px"),
    }));

    sheet.push_back(rule(".raster", {
        decl("display", "grid"),
        decl("grid-template-columns", "minmax(0,1fr) 288px"),
        decl("gap", "18px"),
        decl("align-items", "start"),
    }));

    sheet.push_back(media("@media (max-width:880px)", {
        rule(".raster", {
            decl("grid-template-columns", "1fr"),
        }),
    }));

    sheet.push_back(rule(".buehne", {
        decl("position", "relative"),
        decl("background", "var(--buehne)"),
        decl("border-radius", "14px"),
        decl("overflow", "hidden"),
        decl("min-height", "520px"),
        decl("aspect-ratio", "16/11"),
    }));

    sheet.push_back(rule(".buehne canvas", {
        decl("display", "block"),
        decl("width", "100%"),
        decl("height", "100%"),
    }));

    sheet.push_back(rule(".knoepfe", {
        decl("position", "absolute"),
        decl("top", "14px"),
        decl("right", "14px"),
        decl("display", "flex"),
        decl("gap", "8px"),
        decl("z-index", "2"),
    }));

    sheet.push_back(rule("button", {
        decl("font", "inherit"),
        decl("font-size", "14px"),
        decl("font-weight", "650"),
        decl("padding", "9px 14px"),
        decl("border-radius", "9px"),
        decl("border", "1px solid var(--line)"),
        decl("background", "var(--panel)"),
        decl("color", "var(--text)"),
        decl("cursor", "pointer"),
    }));

    sheet.push_back(rule("button:hover", {
        decl("border-color", "var(--ac)"),
    }));

    sheet.push_back(rule("button[aria-pressed=\"true\"]", {
        decl("background", "var(--ac)"),
        decl("border-color", "var(--ac)"),
        decl("color", "#fff"),
    }));

    sheet.push_back(rule(".karte", {
        decl("background", "var(--panel)"),
        decl("border", "1px solid var(--line)"),
        decl("border-radius", "14px"),
        decl("padding", "20px"),
    }));

    sheet.push_back(rule(".karte h2", {
        decl("font-size", "11px"),
        decl("font-weight", "700"),
        decl("letter-spacing", ".09em"),
        decl("text-transform", "uppercase"),
        decl("color", "var(--muted)"),
        decl("margin", "0 0 12px"),
    }));

    sheet.push_back(rule(".karte h3", {
        decl("font-size", "23px"),
        decl("margin", "0 0 4px"),
        decl("letter-spacing", "-.02em"),
    }));

    sheet.push_back(rule(".karte .sub", {
        decl("color", "var(--muted)"),
        decl("margin", "0 0 18px"),
        decl("font-size", "14.5px"),
    }));

    sheet.push_back(rule(".feld", {
        decl("border-top", "1px solid var(--line)"),
        decl("padding", "12px 0 0"),
        decl("margin", "0 0 12px"),
    }));

    sheet.push_back(rule(".feld dt", {
        decl("font-size", "11px"),
        decl("font-weight", "700"),
        decl("letter-spacing", ".08em"),
        decl("text-transform", "uppercase"),
        decl("color", "var(--muted)"),
        decl("margin", "0 0 3px"),
    }));

    sheet.push_back(rule(".feld dd", {
        decl("margin", "0"),
        decl("font-weight", "650"),
    }));

    sheet.push_back(rule(".blaettern", {
        decl("display", "flex"),
        decl("gap", "8px"),
        decl("margin-top", "16px"),
    }));

    sheet.push_back(rule(".blaettern button", {
        decl("flex", "1"),
        decl("text-align", "center"),
        decl("line-height", "1.25"),
        decl("padding", "11px 8px"),
    }));

    sheet.push_back(rule(".legende", {
        decl("display", "flex"),
        decl("gap", "22px"),
        decl("flex-wrap", "wrap"),
        decl("margin", "16px 0 0"),
        decl("font-size", "13.5px"),
        decl("color", "var(--muted)"),
    }));

    sheet.push_back(rule(".legende span", {
        decl("display", "inline-flex"),
        decl("align-items", "center"),
        decl("gap", "9px"),
    }));

    sheet.push_back(rule(".strich", {
        decl("width", "30px"),
        decl("height", "0"),
        decl("border-top-width", "3px"),
        decl("border-top-style", "solid"),
        decl("display", "inline-block"),
    }));

    sheet.push_back(rule(".fuss", {
        decl("margin", "14px 0 0"),
        decl("font-size", "13px"),
        decl("color", "var(--muted)"),
        decl("max-width", "80ch"),
    }));

    sheet.push_back(rule(".fehler", {
        decl("padding", "40px"),
        decl("text-align", "center"),
        decl("color", "var(--muted)"),
    }));

    sheet.push_back(rule("a", {
        decl("color", "var(--ac)"),
    }));

    return sheet;
}

int main(int argc, char** argv) {
    if (argc < 2) {
        std::cerr << "Aufruf: " << (argc > 0 ? argv[0] : "programm")
                  << " <ausgabedatei.css>\n";
        return 1;
    }

    const std::string path = argv[1];
    const std::string document = css::render(buildSheet());

    std::ofstream out(path, std::ios::binary | std::ios::trunc);
    if (!out) {
        std::cerr << "Fehler: konnte '" << path << "' nicht zum Schreiben oeffnen\n";
        return 1;
    }

    out.write(document.data(), static_cast<std::streamsize>(document.size()));
    out.close();

    if (!out) {
        std::cerr << "Fehler: Schreiben nach '" << path << "' fehlgeschlagen\n";
        return 1;
    }

    return 0;
}
