// abstraction-provenance: {"artifact_sha256": "b642f94099491fdd546513ef4563335cdcc631e12af1600bbe3c95ddbf56f6b2", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "cpp"}
// viewer.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/viewer.css
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

// Einzelne CSS-Deklaration: "eigenschaft: wert;"
struct Declaration {
    std::string property;
    std::string value;
};

// Ein CSS-Block: Selektor bzw. At-Regel-Kopf, eigene Deklarationen und
// verschachtelte Bloecke (fuer @media und @keyframes).
struct Block {
    std::string header;
    std::vector<Declaration> declarations;
    std::vector<Block> children;
};

static Declaration decl(const std::string& property, const std::string& value) {
    return Declaration{property, value};
}

static Block rule(const std::string& selector, std::vector<Declaration> declarations) {
    Block block;
    block.header = selector;
    block.declarations = std::move(declarations);
    return block;
}

static Block group(const std::string& header, std::vector<Block> children) {
    Block block;
    block.header = header;
    block.children = std::move(children);
    return block;
}

static void writeBlock(std::ostream& out, const Block& block, const std::string& indent) {
    out << indent << block.header << " {\n";
    for (const Declaration& d : block.declarations) {
        out << indent << "  " << d.property << ": " << d.value << ";\n";
    }
    for (const Block& child : block.children) {
        writeBlock(out, child, indent + "  ");
    }
    out << indent << "}\n";
}

int main(int argc, char** argv) {
    if (argc < 2) {
        std::cerr << "Aufruf: " << argv[0] << " <ausgabedatei>\n";
        return 1;
    }

    std::vector<Block> document;

    // :root — Farbvariablen und Farbschema
    document.push_back(rule(":root", {
        decl("--bg", "#0f1115"),
        decl("--card", "#171a21"),
        decl("--line", "#262b36"),
        decl("--text", "#f2f4f8"),
        decl("--muted", "#9aa3b2"),
        decl("--tt", "#fe2c55"),
        decl("--ok", "#22c55e"),
        decl("--warn", "#f59e0b"),
        decl("color-scheme", "dark"),
    }));

    // Helles Farbschema
    document.push_back(group("@media (prefers-color-scheme: light)", {
        rule(":root", {
            decl("--bg", "#f6f7f9"),
            decl("--card", "#fff"),
            decl("--line", "#e3e6ea"),
            decl("--text", "#16191d"),
            decl("--muted", "#6b7280"),
        }),
    }));

    document.push_back(rule("*", {
        decl("box-sizing", "border-box"),
    }));

    document.push_back(rule("body", {
        decl("margin", "0"),
        decl("background", "var(--bg)"),
        decl("color", "var(--text)"),
        decl("font", "15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif"),
    }));

    document.push_back(rule(".wrap", {
        decl("max-width", "1180px"),
        decl("margin", "0 auto"),
        decl("padding", "16px"),
    }));

    document.push_back(rule("header", {
        decl("display", "flex"),
        decl("gap", "12px"),
        decl("align-items", "center"),
        decl("flex-wrap", "wrap"),
        decl("margin-bottom", "12px"),
    }));

    document.push_back(rule("h1", {
        decl("font-size", "17px"),
        decl("margin", "0"),
        decl("font-weight", "650"),
    }));

    document.push_back(rule(".badge", {
        decl("display", "inline-flex"),
        decl("align-items", "center"),
        decl("gap", "6px"),
        decl("font-size", "11.5px"),
        decl("font-weight", "700"),
        decl("padding", "3px 10px"),
        decl("border-radius", "99px"),
        decl("background", "#2a2f3a"),
        decl("color", "var(--muted)"),
    }));

    document.push_back(rule(".badge.live", {
        decl("background", "var(--tt)"),
        decl("color", "#fff"),
    }));

    document.push_back(rule(".badge .dot", {
        decl("width", "6px"),
        decl("height", "6px"),
        decl("border-radius", "50%"),
        decl("background", "currentColor"),
    }));

    document.push_back(rule(".badge.live .dot", {
        decl("animation", "pulse 1.6s infinite"),
    }));

    // Puls-Animation fuer den Live-Punkt
    document.push_back(group("@keyframes pulse", {
        rule("0%, 100%", {
            decl("opacity", "1"),
        }),
        rule("50%", {
            decl("opacity", ".25"),
        }),
    }));

    document.push_back(rule("input, select, button", {
        decl("font", "inherit"),
        decl("border-radius", "8px"),
        decl("border", "1px solid var(--line)"),
        decl("background", "var(--card)"),
        decl("color", "var(--text)"),
        decl("padding", "9px 12px"),
    }));

    document.push_back(rule("input", {
        decl("min-width", "220px"),
    }));

    document.push_back(rule("button", {
        decl("cursor", "pointer"),
        decl("font-weight", "600"),
    }));

    document.push_back(rule("button.primary", {
        decl("background", "var(--tt)"),
        decl("border-color", "var(--tt)"),
        decl("color", "#fff"),
    }));

    document.push_back(rule(".row", {
        decl("display", "flex"),
        decl("gap", "8px"),
        decl("flex-wrap", "wrap"),
        decl("align-items", "center"),
        decl("margin-bottom", "10px"),
    }));

    document.push_back(rule(".grid", {
        decl("display", "grid"),
        decl("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)"),
        decl("gap", "14px"),
    }));

    // Einspaltiges Layout auf schmalen Anzeigen
    document.push_back(group("@media (max-width: 900px)", {
        rule(".grid", {
            decl("grid-template-columns", "1fr"),
        }),
    }));

    document.push_back(rule(".card", {
        decl("background", "var(--card)"),
        decl("border", "1px solid var(--line)"),
        decl("border-radius", "12px"),
        decl("padding", "14px"),
    }));

    document.push_back(rule(".player", {
        decl("position", "relative"),
        decl("width", "100%"),
        decl("aspect-ratio", "9/16"),
        decl("max-height", "80vh"),
        decl("background", "#000"),
        decl("border-radius", "12px"),
        decl("overflow", "hidden"),
        decl("border", "1px solid var(--line)"),
    }));

    document.push_back(rule(".player iframe", {
        decl("position", "absolute"),
        decl("inset", "0"),
        decl("width", "100%"),
        decl("height", "100%"),
        decl("border", "0"),
    }));

    document.push_back(rule(".ph", {
        decl("position", "absolute"),
        decl("inset", "0"),
        decl("display", "flex"),
        decl("flex-direction", "column"),
        decl("gap", "10px"),
        decl("align-items", "center"),
        decl("justify-content", "center"),
        decl("color", "var(--muted)"),
        decl("text-align", "center"),
        decl("padding", "26px"),
    }));

    document.push_back(rule("h2", {
        decl("font-size", "11.5px"),
        decl("text-transform", "uppercase"),
        decl("letter-spacing", ".05em"),
        decl("color", "var(--muted)"),
        decl("margin", "0 0 8px"),
        decl("font-weight", "650"),
    }));

    document.push_back(rule(".meta", {
        decl("color", "var(--muted)"),
        decl("font-size", "13px"),
    }));

    document.push_back(rule(".strong", {
        decl("color", "var(--text)"),
        decl("font-weight", "600"),
    }));

    document.push_back(rule(".stream", {
        decl("display", "flex"),
        decl("gap", "10px"),
        decl("padding", "6px 0"),
        decl("border-bottom", "1px solid var(--line)"),
        decl("font-size", "13px"),
    }));

    document.push_back(rule(".stream:last-child", {
        decl("border-bottom", "0"),
    }));

    document.push_back(rule(".stream .when", {
        decl("color", "var(--muted)"),
        decl("white-space", "nowrap"),
        decl("font-variant-numeric", "tabular-nums"),
    }));

    document.push_back(rule(".stream .t", {
        decl("flex", "1"),
        decl("min-width", "0"),
        decl("overflow", "hidden"),
        decl("text-overflow", "ellipsis"),
        decl("white-space", "nowrap"),
    }));

    document.push_back(rule(".stream.now", {
        decl("color", "var(--tt)"),
        decl("font-weight", "650"),
    }));

    document.push_back(rule(".hint", {
        decl("font-size", "12.5px"),
        decl("color", "var(--muted)"),
        decl("line-height", "1.45"),
        decl("margin-top", "10px"),
    }));

    document.push_back(rule("a", {
        decl("color", "var(--tt)"),
    }));

    document.push_back(rule("a:hover", {
        decl("text-decoration", "underline"),
    }));

    document.push_back(rule("code", {
        decl("background", "rgba(127, 127, 127, .15)"),
        decl("padding", "1px 5px"),
        decl("border-radius", "4px"),
        decl("font-size", "12.5px"),
        decl("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"),
    }));

    std::ofstream out(argv[1], std::ios::binary);
    if (!out) {
        std::cerr << "Fehler: Ausgabedatei '" << argv[1] << "' konnte nicht geoeffnet werden.\n";
        return 1;
    }

    // Kopfkommentare des Dokuments
    out << "/* abstraction-provenance: {\"artifact_sha256\": \"3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45\", \"source_sha256\": \"0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d\", \"target_language\": \"css\"} */\n";
    out << "/* viewer.html — portiert nach css */\n";
    out << "/* Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html */\n";
    out << "/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */\n";
    out << "\n";

    for (std::size_t i = 0; i < document.size(); ++i) {
        if (i > 0) {
            out << "\n";
        }
        writeBlock(out, document[i], "");
    }

    out.flush();
    if (!out) {
        std::cerr << "Fehler: Schreiben in '" << argv[1] << "' fehlgeschlagen.\n";
        return 1;
    }

    return 0;
}
