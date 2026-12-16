// abstraction-provenance: {"artifact_sha256": "8aa158fed421193503967d7c70f68a8fe3ce1049e5bb89e31a2105fd0552742c", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "cpp"}
// TikTok-Live-Viewer.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

namespace css {

struct Node {
    enum class Kind { Comment, Rule, AtRule };
    Kind kind = Kind::Rule;
    std::string head;
    std::vector<std::pair<std::string, std::string>> decls;
    std::vector<Node> children;
};

using Decls = std::vector<std::pair<std::string, std::string>>;

Node comment(std::string text) {
    Node n;
    n.kind = Node::Kind::Comment;
    n.head = std::move(text);
    return n;
}

Node rule(std::string selector, Decls decls) {
    Node n;
    n.kind = Node::Kind::Rule;
    n.head = std::move(selector);
    n.decls = std::move(decls);
    return n;
}

Node atRule(std::string prelude, std::vector<Node> children) {
    Node n;
    n.kind = Node::Kind::AtRule;
    n.head = std::move(prelude);
    n.children = std::move(children);
    return n;
}

std::string pad(int depth) {
    return std::string(static_cast<std::size_t>(depth) * 2, ' ');
}

void writeNodes(std::ostream& os, const std::vector<Node>& nodes, int depth);

void writeNode(std::ostream& os, const Node& n, int depth) {
    const std::string ind = pad(depth);
    switch (n.kind) {
        case Node::Kind::Comment:
            os << ind << "/* " << n.head << " */\n";
            break;
        case Node::Kind::Rule:
            os << ind << n.head << " {\n";
            for (const auto& d : n.decls) {
                os << ind << "  " << d.first << ": " << d.second << ";\n";
            }
            os << ind << "}\n";
            break;
        case Node::Kind::AtRule:
            os << ind << n.head << " {\n";
            writeNodes(os, n.children, depth + 1);
            os << ind << "}\n";
            break;
    }
}

void writeNodes(std::ostream& os, const std::vector<Node>& nodes, int depth) {
    for (std::size_t i = 0; i < nodes.size(); ++i) {
        if (i > 0) {
            const bool bothComments = nodes[i - 1].kind == Node::Kind::Comment &&
                                      nodes[i].kind == Node::Kind::Comment;
            if (!bothComments) {
                os << "\n";
            }
        }
        writeNode(os, nodes[i], depth);
    }
}

std::vector<Node> buildDocument() {
    std::vector<Node> doc;

    doc.push_back(comment(
        "abstraction-provenance: {\"artifact_sha256\": "
        "\"70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf\", "
        "\"source_sha256\": "
        "\"83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a\", "
        "\"target_language\": \"css\"}"));
    doc.push_back(comment("TikTok-Live-Viewer.html \xE2\x80\x94 portiert nach css"));
    doc.push_back(comment("Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html"));
    doc.push_back(comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"));

    doc.push_back(rule(":root", {
        {"--bg", "#0f1115"},
        {"--card", "#171a21"},
        {"--line", "#262b36"},
        {"--text", "#f2f4f8"},
        {"--muted", "#9aa3b2"},
        {"--tt", "#fe2c55"},
        {"--ok", "#22c55e"},
        {"--warn", "#f59e0b"},
        {"color-scheme", "dark"},
    }));

    doc.push_back(atRule("@media (prefers-color-scheme: light)", {
        rule(":root", {
            {"--bg", "#f6f7f9"},
            {"--card", "#fff"},
            {"--line", "#e3e6ea"},
            {"--text", "#16191d"},
            {"--muted", "#6b7280"},
        }),
    }));

    doc.push_back(rule("*", {
        {"box-sizing", "border-box"},
    }));

    doc.push_back(rule("body", {
        {"margin", "0"},
        {"background", "var(--bg)"},
        {"color", "var(--text)"},
        {"font", "15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif"},
    }));

    doc.push_back(rule(".wrap", {
        {"max-width", "1180px"},
        {"margin", "0 auto"},
        {"padding", "16px"},
    }));

    doc.push_back(rule("header", {
        {"display", "flex"},
        {"gap", "12px"},
        {"align-items", "center"},
        {"flex-wrap", "wrap"},
        {"margin-bottom", "12px"},
    }));

    doc.push_back(rule("h1", {
        {"font-size", "17px"},
        {"margin", "0"},
        {"font-weight", "650"},
    }));

    doc.push_back(rule(".badge", {
        {"display", "inline-flex"},
        {"align-items", "center"},
        {"gap", "6px"},
        {"font-size", "11.5px"},
        {"font-weight", "700"},
        {"padding", "3px 10px"},
        {"border-radius", "99px"},
        {"background", "#2a2f3a"},
        {"color", "var(--muted)"},
    }));

    doc.push_back(rule(".badge.live", {
        {"background", "var(--tt)"},
        {"color", "#fff"},
    }));

    doc.push_back(rule(".badge .dot", {
        {"width", "6px"},
        {"height", "6px"},
        {"border-radius", "50%"},
        {"background", "currentColor"},
    }));

    doc.push_back(rule(".badge.live .dot", {
        {"animation", "pulse 1.6s infinite"},
    }));

    doc.push_back(atRule("@keyframes pulse", {
        rule("0%, 100%", {
            {"opacity", "1"},
        }),
        rule("50%", {
            {"opacity", ".25"},
        }),
    }));

    doc.push_back(rule("input, select, button", {
        {"font", "inherit"},
        {"border-radius", "8px"},
        {"border", "1px solid var(--line)"},
        {"background", "var(--card)"},
        {"color", "var(--text)"},
        {"padding", "9px 12px"},
    }));

    doc.push_back(rule("input", {
        {"min-width", "220px"},
    }));

    doc.push_back(rule("button", {
        {"cursor", "pointer"},
        {"font-weight", "600"},
    }));

    doc.push_back(rule("button.primary", {
        {"background", "var(--tt)"},
        {"border-color", "var(--tt)"},
        {"color", "#fff"},
    }));

    doc.push_back(rule(".row", {
        {"display", "flex"},
        {"gap", "8px"},
        {"flex-wrap", "wrap"},
        {"align-items", "center"},
        {"margin-bottom", "10px"},
    }));

    doc.push_back(rule(".grid", {
        {"display", "grid"},
        {"grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)"},
        {"gap", "14px"},
    }));

    doc.push_back(atRule("@media (max-width: 900px)", {
        rule(".grid", {
            {"grid-template-columns", "1fr"},
        }),
    }));

    doc.push_back(rule(".card", {
        {"background", "var(--card)"},
        {"border", "1px solid var(--line)"},
        {"border-radius", "12px"},
        {"padding", "14px"},
    }));

    doc.push_back(rule(".player", {
        {"position", "relative"},
        {"width", "100%"},
        {"aspect-ratio", "9/16"},
        {"max-height", "80vh"},
        {"background", "#000"},
        {"border-radius", "12px"},
        {"overflow", "hidden"},
        {"border", "1px solid var(--line)"},
    }));

    doc.push_back(rule(".player iframe", {
        {"position", "absolute"},
        {"inset", "0"},
        {"width", "100%"},
        {"height", "100%"},
        {"border", "0"},
    }));

    doc.push_back(rule(".ph", {
        {"position", "absolute"},
        {"inset", "0"},
        {"display", "flex"},
        {"flex-direction", "column"},
        {"gap", "10px"},
        {"align-items", "center"},
        {"justify-content", "center"},
        {"color", "var(--muted)"},
        {"text-align", "center"},
        {"padding", "26px"},
    }));

    doc.push_back(rule("h2", {
        {"font-size", "11.5px"},
        {"text-transform", "uppercase"},
        {"letter-spacing", ".05em"},
        {"color", "var(--muted)"},
        {"margin", "0 0 8px"},
        {"font-weight", "650"},
    }));

    doc.push_back(rule(".meta", {
        {"color", "var(--muted)"},
        {"font-size", "13px"},
    }));

    doc.push_back(rule(".strong", {
        {"color", "var(--text)"},
        {"font-weight", "600"},
    }));

    doc.push_back(rule(".stream", {
        {"display", "flex"},
        {"gap", "10px"},
        {"padding", "6px 0"},
        {"border-bottom", "1px solid var(--line)"},
        {"font-size", "13px"},
    }));

    doc.push_back(rule(".stream:last-child", {
        {"border-bottom", "0"},
    }));

    doc.push_back(rule(".stream .when", {
        {"color", "var(--muted)"},
        {"white-space", "nowrap"},
        {"font-variant-numeric", "tabular-nums"},
    }));

    doc.push_back(rule(".stream .t", {
        {"flex", "1"},
        {"min-width", "0"},
        {"overflow", "hidden"},
        {"text-overflow", "ellipsis"},
        {"white-space", "nowrap"},
    }));

    doc.push_back(rule(".stream.now", {
        {"color", "var(--tt)"},
        {"font-weight", "650"},
    }));

    doc.push_back(rule(".hint", {
        {"font-size", "12.5px"},
        {"color", "var(--muted)"},
        {"line-height", "1.45"},
        {"margin-top", "10px"},
    }));

    doc.push_back(rule("a", {
        {"color", "var(--tt)"},
    }));

    doc.push_back(rule("a:hover", {
        {"text-decoration", "underline"},
    }));

    doc.push_back(rule("code", {
        {"background", "rgba(127, 127, 127, .15)"},
        {"padding", "1px 5px"},
        {"border-radius", "4px"},
        {"font-size", "12.5px"},
        {"font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"},
    }));

    return doc;
}

}  // namespace css

int main(int argc, char** argv) {
    const std::string path = (argc > 1) ? argv[1] : "TikTok-Live-Viewer.css";

    std::ofstream out(path, std::ios::binary | std::ios::trunc);
    if (!out) {
        std::cerr << "Fehler: konnte '" << path << "' nicht zum Schreiben oeffnen\n";
        return 1;
    }

    const std::vector<css::Node> doc = css::buildDocument();
    css::writeNodes(out, doc, 0);
    out.flush();

    if (!out) {
        std::cerr << "Fehler: Schreiben nach '" << path << "' fehlgeschlagen\n";
        return 1;
    }

    return 0;
}
