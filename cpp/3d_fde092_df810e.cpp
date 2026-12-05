// abstraction-provenance: {"artifact_sha256": "74cb162ca52485b4dc7cd93d4835d47513d6169f9a27d396f8295197894a54ca", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "cpp"}
// 3d_fde092.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/3d_fde092.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <cstddef>
#include <fstream>
#include <iostream>
#include <memory>
#include <ostream>
#include <string>
#include <utility>
#include <vector>

namespace css {

struct Declaration {
    std::string property;
    std::string value;
};

class Node {
public:
    virtual ~Node() = default;
    virtual void write(std::ostream& out, int indent) const = 0;
    virtual bool is_comment() const { return false; }
};

inline std::string indentation(int level) {
    return std::string(static_cast<std::size_t>(level) * 2, ' ');
}

class Comment : public Node {
public:
    explicit Comment(std::string text) : text_(std::move(text)) {}

    void write(std::ostream& out, int indent) const override {
        out << indentation(indent) << "/* " << text_ << " */\n";
    }

    bool is_comment() const override { return true; }

private:
    std::string text_;
};

class Rule : public Node {
public:
    Rule(std::string selector, std::vector<Declaration> declarations)
        : selector_(std::move(selector)), declarations_(std::move(declarations)) {}

    void write(std::ostream& out, int indent) const override {
        out << indentation(indent) << selector_ << " {\n";
        for (const Declaration& d : declarations_) {
            out << indentation(indent + 1) << d.property << ": " << d.value << ";\n";
        }
        out << indentation(indent) << "}\n";
    }

private:
    std::string selector_;
    std::vector<Declaration> declarations_;
};

class AtBlock : public Node {
public:
    explicit AtBlock(std::string prelude) : prelude_(std::move(prelude)) {}

    void add(std::unique_ptr<Node> child) { children_.push_back(std::move(child)); }

    void write(std::ostream& out, int indent) const override {
        out << indentation(indent) << prelude_ << " {\n";
        for (const auto& child : children_) {
            child->write(out, indent + 1);
        }
        out << indentation(indent) << "}\n";
    }

private:
    std::string prelude_;
    std::vector<std::unique_ptr<Node>> children_;
};

class Stylesheet {
public:
    void add(std::unique_ptr<Node> node) { nodes_.push_back(std::move(node)); }

    void write(std::ostream& out) const {
        for (std::size_t i = 0; i < nodes_.size(); ++i) {
            if (i > 0 && !(nodes_[i - 1]->is_comment() && nodes_[i]->is_comment())) {
                out << "\n";
            }
            nodes_[i]->write(out, 0);
        }
    }

private:
    std::vector<std::unique_ptr<Node>> nodes_;
};

} // namespace css

static css::Stylesheet buildStylesheet() {
    using css::AtBlock;
    using css::Comment;
    using css::Declaration;
    using css::Rule;

    css::Stylesheet sheet;

    auto rule = [](std::string selector, std::vector<Declaration> declarations) {
        return std::make_unique<Rule>(std::move(selector), std::move(declarations));
    };

    // Kopfkommentare: Herkunft und Erzeugungsvermerk
    sheet.add(std::make_unique<Comment>(
        "abstraction-provenance: {\"artifact_sha256\": "
        "\"2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057\", "
        "\"source_sha256\": "
        "\"fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4\", "
        "\"target_language\": \"css\"}"));
    sheet.add(std::make_unique<Comment>("3d.html \u2014 portiert nach css"));
    sheet.add(std::make_unique<Comment>(
        "Quelle: html, Projects@secret-vault-public:public/3d.html"));
    sheet.add(std::make_unique<Comment>(
        "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"));

    // Farbvariablen und Farbschema (hell)
    sheet.add(rule(":root", {
        {"--bg", "#fbfaf7"},
        {"--panel", "#fff"},
        {"--line", "#e6e3dc"},
        {"--text", "#16191d"},
        {"--muted", "#5f6773"},
        {"--ac", "#5b5bd6"},
        {"--buehne", "#0e1420"},
        {"--buehne-line", "#1d2739"},
        {"color-scheme", "light"},
    }));

    // Farbvariablen und Farbschema (dunkel)
    {
        auto dark = std::make_unique<AtBlock>("@media (prefers-color-scheme: dark)");
        dark->add(rule(":root", {
            {"--bg", "#0f1115"},
            {"--panel", "#171a21"},
            {"--line", "#262b36"},
            {"--text", "#f2f4f8"},
            {"--muted", "#9aa3b2"},
            {"color-scheme", "dark"},
        }));
        sheet.add(std::move(dark));
    }

    sheet.add(rule("*", {
        {"box-sizing", "border-box"},
    }));

    sheet.add(rule("body", {
        {"margin", "0"},
        {"background", "var(--bg)"},
        {"color", "var(--text)"},
        {"font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"},
    }));

    sheet.add(rule(".wrap", {
        {"max-width", "1240px"},
        {"margin", "0 auto"},
        {"padding", "34px 22px 60px"},
    }));

    sheet.add(rule(".technik", {
        {"font-size", "12px"},
        {"font-weight", "700"},
        {"letter-spacing", ".1em"},
        {"text-transform", "uppercase"},
        {"color", "var(--ac)"},
        {"margin", "0 0 10px"},
    }));

    sheet.add(rule("h1", {
        {"font-size", "clamp(30px,5vw,52px)"},
        {"line-height", "1.05"},
        {"margin", "0 0 14px"},
        {"letter-spacing", "-.03em"},
    }));

    sheet.add(rule(".lede", {
        {"font-size", "16.5px"},
        {"color", "var(--muted)"},
        {"max-width", "62ch"},
        {"margin", "0 0 26px"},
    }));

    sheet.add(rule(".raster", {
        {"display", "grid"},
        {"grid-template-columns", "minmax(0,1fr) 288px"},
        {"gap", "18px"},
        {"align-items", "start"},
    }));

    // Einspaltiges Raster auf schmalen Anzeigen
    {
        auto narrow = std::make_unique<AtBlock>("@media (max-width: 880px)");
        narrow->add(rule(".raster", {
            {"grid-template-columns", "1fr"},
        }));
        sheet.add(std::move(narrow));
    }

    sheet.add(rule(".buehne", {
        {"position", "relative"},
        {"background", "var(--buehne)"},
        {"border-radius", "14px"},
        {"overflow", "hidden"},
        {"min-height", "520px"},
        {"aspect-ratio", "16/11"},
    }));

    sheet.add(rule(".buehne canvas", {
        {"display", "block"},
        {"width", "100%"},
        {"height", "100%"},
    }));

    sheet.add(rule(".knoepfe", {
        {"position", "absolute"},
        {"top", "14px"},
        {"right", "14px"},
        {"display", "flex"},
        {"gap", "8px"},
        {"z-index", "2"},
    }));

    sheet.add(rule("button", {
        {"font", "inherit"},
        {"font-size", "14px"},
        {"font-weight", "650"},
        {"padding", "9px 14px"},
        {"border-radius", "9px"},
        {"border", "1px solid var(--line)"},
        {"background", "var(--panel)"},
        {"color", "var(--text)"},
        {"cursor", "pointer"},
    }));

    sheet.add(rule("button:hover", {
        {"border-color", "var(--ac)"},
    }));

    sheet.add(rule("button[aria-pressed=\"true\"]", {
        {"background", "var(--ac)"},
        {"border-color", "var(--ac)"},
        {"color", "#fff"},
    }));

    sheet.add(rule(".karte", {
        {"background", "var(--panel)"},
        {"border", "1px solid var(--line)"},
        {"border-radius", "14px"},
        {"padding", "20px"},
    }));

    sheet.add(rule(".karte h2", {
        {"font-size", "11px"},
        {"font-weight", "700"},
        {"letter-spacing", ".09em"},
        {"text-transform", "uppercase"},
        {"color", "var(--muted)"},
        {"margin", "0 0 12px"},
    }));

    sheet.add(rule(".karte h3", {
        {"font-size", "23px"},
        {"margin", "0 0 4px"},
        {"letter-spacing", "-.02em"},
    }));

    sheet.add(rule(".karte .sub", {
        {"color", "var(--muted)"},
        {"margin", "0 0 18px"},
        {"font-size", "14.5px"},
    }));

    sheet.add(rule(".feld", {
        {"border-top", "1px solid var(--line)"},
        {"padding", "12px 0 0"},
        {"margin", "0 0 12px"},
    }));

    sheet.add(rule(".feld dt", {
        {"font-size", "11px"},
        {"font-weight", "700"},
        {"letter-spacing", ".08em"},
        {"text-transform", "uppercase"},
        {"color", "var(--muted)"},
        {"margin", "0 0 3px"},
    }));

    sheet.add(rule(".feld dd", {
        {"margin", "0"},
        {"font-weight", "650"},
    }));

    sheet.add(rule(".blaettern", {
        {"display", "flex"},
        {"gap", "8px"},
        {"margin-top", "16px"},
    }));

    sheet.add(rule(".blaettern button", {
        {"flex", "1"},
        {"text-align", "center"},
        {"line-height", "1.25"},
        {"padding", "11px 8px"},
    }));

    sheet.add(rule(".legende", {
        {"display", "flex"},
        {"gap", "22px"},
        {"flex-wrap", "wrap"},
        {"margin", "16px 0 0"},
        {"font-size", "13.5px"},
        {"color", "var(--muted)"},
    }));

    sheet.add(rule(".legende span", {
        {"display", "inline-flex"},
        {"align-items", "center"},
        {"gap", "9px"},
    }));

    sheet.add(rule(".strich", {
        {"width", "30px"},
        {"height", "0"},
        {"border-top-width", "3px"},
        {"border-top-style", "solid"},
        {"display", "inline-block"},
    }));

    sheet.add(rule(".fuss", {
        {"margin", "14px 0 0"},
        {"font-size", "13px"},
        {"color", "var(--muted)"},
        {"max-width", "80ch"},
    }));

    sheet.add(rule(".fehler", {
        {"padding", "40px"},
        {"text-align", "center"},
        {"color", "var(--muted)"},
    }));

    sheet.add(rule("a", {
        {"color", "var(--ac)"},
    }));

    return sheet;
}

int main(int argc, char** argv) {
    if (argc < 2) {
        std::cerr << "Aufruf: " << argv[0] << " <ausgabedatei>\n";
        return 1;
    }

    css::Stylesheet sheet = buildStylesheet();

    std::ofstream out(argv[1], std::ios::binary | std::ios::trunc);
    if (!out) {
        std::cerr << "Fehler: Ausgabedatei konnte nicht geoeffnet werden: "
                  << argv[1] << "\n";
        return 1;
    }

    sheet.write(out);
    out.flush();

    if (!out) {
        std::cerr << "Fehler: Schreiben in Ausgabedatei fehlgeschlagen: "
                  << argv[1] << "\n";
        return 1;
    }

    return 0;
}
