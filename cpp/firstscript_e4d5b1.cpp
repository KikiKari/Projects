// abstraction-provenance: {"artifact_sha256": "623fb5cbe22f8cca52f1a82e6e81abd6e47b16a8e1e29edc55bcbc2e7661ef6c", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "cpp"}
// firstscript.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/firstscript.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

namespace css {

struct Declaration {
    std::string property;
    std::string value;

    Declaration(std::string p, std::string v)
        : property(std::move(p)), value(std::move(v)) {}
};

struct Entry {
    bool isComment;
    std::string text;
    std::vector<Declaration> declarations;

    static Entry comment(const std::string& text) {
        Entry e;
        e.isComment = true;
        e.text = text;
        return e;
    }

    static Entry rule(const std::string& selector) {
        Entry e;
        e.isComment = false;
        e.text = selector;
        return e;
    }

    Entry& set(const std::string& property, const std::string& value) {
        declarations.emplace_back(property, value);
        return *this;
    }
};

class StyleSheet {
public:
    Entry& comment(const std::string& text) {
        entries_.push_back(Entry::comment(text));
        return entries_.back();
    }

    Entry& rule(const std::string& selector) {
        entries_.push_back(Entry::rule(selector));
        return entries_.back();
    }

    std::string render() const {
        std::string out;
        for (std::size_t i = 0; i < entries_.size(); ++i) {
            const Entry& entry = entries_[i];
            if (i > 0) {
                const Entry& previous = entries_[i - 1];
                // Aufeinanderfolgende Kommentare bleiben ohne Leerzeile zusammen.
                if (!(previous.isComment && entry.isComment)) {
                    out += '\n';
                }
            }
            if (entry.isComment) {
                out += "/* ";
                out += entry.text;
                out += " */\n";
            } else {
                out += entry.text;
                out += " {\n";
                for (const Declaration& declaration : entry.declarations) {
                    out += "  ";
                    out += declaration.property;
                    out += ": ";
                    out += declaration.value;
                    out += ";\n";
                }
                out += "}\n";
            }
        }
        return out;
    }

private:
    std::vector<Entry> entries_;
};

} // namespace css

static css::StyleSheet buildStyleSheet() {
    css::StyleSheet sheet;

    sheet.comment("abstraction-provenance: {\"artifact_sha256\": \"96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db\", \"source_sha256\": \"4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2\", \"target_language\": \"css\"}");
    sheet.comment("firstscript.html — portiert nach css");
    sheet.comment("Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html");
    sheet.comment("auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html");
    sheet.comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py");

    sheet.rule("body")
        .set("margin", "0")
        .set("padding", "0")
        .set("font-family", "sans-serif");

    sheet.rule(".header-wrapper")
        .set("role", "banner");

    sheet.rule(".header")
        .set("display", "flex")
        .set("justify-content", "space-between")
        .set("align-items", "center")
        .set("padding", "10px");

    sheet.rule(".headertitle a")
        .set("text-decoration", "none")
        .set("color", "inherit");

    sheet.rule(".rel")
        .set("role", "navigation")
        .set("aria-label", "related navigation");

    sheet.rule(".content-wrapper")
        .set("display", "flex");

    sheet.rule(".content")
        .set("display", "flex");

    sheet.rule(".sidebar")
        .set("width", "250px")
        .set("padding", "20px");

    sheet.rule(".sidebar h3")
        .set("margin-top", "1.5em");

    sheet.rule(".sidebar ul")
        .set("list-style-type", "none")
        .set("padding-left", "0");

    sheet.rule(".sidebar li")
        .set("margin-bottom", "5px");

    sheet.rule(".sidebar .toctree-l1 a")
        .set("text-decoration", "none");

    sheet.rule(".sidebar .toctree-l1.current a")
        .set("font-weight", "bold");

    sheet.rule(".sidebar .caption")
        .set("role", "heading")
        .set("font-weight", "bold")
        .set("margin-top", "20px");

    sheet.rule(".search")
        .set("margin-top", "10px");

    sheet.rule(".search input[type=\"text\"]")
        .set("width", "100%")
        .set("box-sizing", "border-box");

    sheet.rule(".document")
        .set("flex-grow", "1")
        .set("padding", "20px");

    sheet.rule(".documentwrapper")
        .set("display", "flex");

    sheet.rule(".bodywrapper")
        .set("flex-grow", "1");

    sheet.rule(".body")
        .set("role", "main");

    sheet.rule(".section")
        .set("margin-bottom", "30px");

    sheet.rule(".section h1")
        .set("border-bottom", "1px solid #ccc")
        .set("padding-bottom", "10px");

    sheet.rule(".highlight-default")
        .set("background-color", "#f5f5f5")
        .set("padding", "10px")
        .set("overflow-x", "auto");

    sheet.rule(".highlight pre")
        .set("margin", "0")
        .set("white-space", "pre");

    sheet.rule(".footer-wrapper")
        .set("clear", "both");

    sheet.rule(".footer")
        .set("display", "flex")
        .set("justify-content", "space-between")
        .set("align-items", "center")
        .set("padding", "10px")
        .set("border-top", "1px solid #ccc");

    sheet.rule(".footer .left")
        .set("flex", "1");

    sheet.rule(".footer .right")
        .set("flex", "1")
        .set("text-align", "right");

    sheet.rule(".clearer")
        .set("clear", "both");

    return sheet;
}

int main(int argc, char** argv) {
    if (argc != 2) {
        std::cerr << "Aufruf: " << argv[0] << " <ausgabedatei>\n";
        return 1;
    }

    const css::StyleSheet sheet = buildStyleSheet();
    const std::string document = sheet.render();

    std::ofstream out(argv[1], std::ios::binary | std::ios::trunc);
    if (!out) {
        std::cerr << "Fehler: Ausgabedatei kann nicht geoeffnet werden: " << argv[1] << "\n";
        return 1;
    }

    out.write(document.data(), static_cast<std::streamsize>(document.size()));
    out.close();

    if (!out) {
        std::cerr << "Fehler: Schreiben in Ausgabedatei fehlgeschlagen: " << argv[1] << "\n";
        return 1;
    }

    return 0;
}
