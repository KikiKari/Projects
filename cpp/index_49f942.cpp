// abstraction-provenance: {"artifact_sha256": "e5a9e4017bc818876be7f7a762c318538f6a6bccceba3c7a299a2d80dd56fc9d", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "cpp"}
// index.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/index.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <fstream>
#include <iostream>
#include <string>
#include <utility>
#include <vector>

struct Node {
    enum class Type {
        Comment,
        Rule,
        Media
    };

    Type type;
    std::string text;
    std::vector<std::pair<std::string, std::string>> declarations;
    std::vector<Node> children;

    static Node comment(const std::string& text) {
        return {Type::Comment, text, {}, {}};
    }

    static Node rule(
        const std::string& selector,
        std::vector<std::pair<std::string, std::string>> declarations
    ) {
        return {Type::Rule, selector, std::move(declarations), {}};
    }

    static Node media(const std::string& query, std::vector<Node> children) {
        return {Type::Media, query, {}, std::move(children)};
    }
};

void renderNodes(std::ostream& out, const std::vector<Node>& nodes, int depth = 0) {
    const std::string indent(static_cast<std::size_t>(depth) * 2, ' ');

    for (std::size_t i = 0; i < nodes.size(); ++i) {
        const Node& node = nodes[i];

        if (i > 0) {
            out << '\n';
        }

        if (node.type == Node::Type::Comment) {
            out << indent << "/* " << node.text << " */\n";
        } else if (node.type == Node::Type::Rule) {
            out << indent << node.text << " {\n";
            for (const auto& declaration : node.declarations) {
                out << indent << "  " << declaration.first << ": "
                    << declaration.second << ";\n";
            }
            out << indent << "}\n";
        } else {
            out << indent << node.text << " {\n";
            renderNodes(out, node.children, depth + 1);
            out << indent << "}\n";
        }
    }
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Usage: " << argv[0] << " <output-file>\n";
        return 1;
    }

    const std::vector<Node> document = {
        Node::comment("abstraction-provenance: {\"artifact_sha256\": \"1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257\", \"source_sha256\": \"e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613\", \"target_language\": \"css\"}"),
        Node::comment("index.html — portiert nach css"),
        Node::comment("Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html"),
        Node::comment("auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html"),
        Node::comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),

        Node::comment("Allgemeine Stilrichtlinien"),
        Node::rule("body", {
            {"font-family", "Arial, sans-serif"},
            {"margin", "0"},
            {"padding", "0"},
            {"background-color", "#f8f8f8"},
            {"color", "#333"}
        }),

        Node::comment("Header-Bereich"),
        Node::rule(".header-wrapper", {
            {"background-color", "#333"},
            {"color", "white"},
            {"padding", "10px 20px"},
            {"box-shadow", "0 2px 4px rgba(0,0,0,0.1)"}
        }),
        Node::rule(".header", {
            {"display", "flex"},
            {"justify-content", "space-between"},
            {"align-items", "center"},
            {"max-width", "1200px"},
            {"margin", "0 auto"}
        }),
        Node::rule(".headertitle a", {
            {"color", "white"},
            {"text-decoration", "none"},
            {"font-size", "1.5em"},
            {"font-weight", "bold"}
        }),
        Node::rule(".rel a", {
            {"color", "white"},
            {"text-decoration", "none"},
            {"padding", "5px 10px"},
            {"border", "1px solid #555"},
            {"border-radius", "3px"},
            {"transition", "background-color 0.3s"}
        }),
        Node::rule(".rel a:hover", {
            {"background-color", "#555"}
        }),

        Node::comment("Hauptinhalt"),
        Node::rule(".content-wrapper", {
            {"max-width", "1200px"},
            {"margin", "20px auto"},
            {"padding", "0 20px"},
            {"display", "flex"},
            {"gap", "20px"}
        }),

        Node::comment("Sidebar"),
        Node::rule(".sidebar", {
            {"width", "250px"},
            {"background-color", "#fff"},
            {"padding", "15px"},
            {"border-radius", "5px"},
            {"box-shadow", "0 1px 3px rgba(0,0,0,0.1)"},
            {"height", "fit-content"}
        }),
        Node::rule(".sidebar h3", {
            {"margin-top", "0"},
            {"color", "#333"},
            {"border-bottom", "1px solid #eee"},
            {"padding-bottom", "5px"}
        }),
        Node::rule(".sidebar ul", {
            {"list-style-type", "none"},
            {"padding-left", "0"}
        }),
        Node::rule(".sidebar li", {
            {"margin", "5px 0"}
        }),
        Node::rule(".sidebar a", {
            {"text-decoration", "none"},
            {"color", "#0066cc"}
        }),
        Node::rule(".sidebar a:hover", {
            {"text-decoration", "underline"}
        }),
        Node::rule(".sidebar .caption", {
            {"font-weight", "bold"},
            {"margin-top", "20px"}
        }),

        Node::comment("Dokumentenbereich"),
        Node::rule(".document", {
            {"flex", "1"},
            {"background-color", "#fff"},
            {"padding", "20px"},
            {"border-radius", "5px"},
            {"box-shadow", "0 1px 3px rgba(0,0,0,0.1)"}
        }),
        Node::rule(".document h1, .document h2, .document h3", {
            {"color", "#333"}
        }),
        Node::rule(".document p", {
            {"line-height", "1.6"}
        }),
        Node::rule(".document ul", {
            {"line-height", "1.6"}
        }),
        Node::rule(".document a", {
            {"color", "#0066cc"},
            {"text-decoration", "none"}
        }),
        Node::rule(".document a:hover", {
            {"text-decoration", "underline"}
        }),
        Node::rule(".document .headerlink", {
            {"visibility", "hidden"},
            {"font-size", "0.8em"},
            {"margin-left", "5px"}
        }),
        Node::rule(".document h1:hover .headerlink,\n.document h2:hover .headerlink,\n.document h3:hover .headerlink", {
            {"visibility", "visible"}
        }),

        Node::comment("Suchbereich in der Sidebar"),
        Node::rule(".sidebar .search", {
            {"margin-top", "20px"}
        }),
        Node::rule(".sidebar .search input[type=\"text\"]", {
            {"width", "100%"},
            {"padding", "8px"},
            {"margin-top", "5px"},
            {"box-sizing", "border-box"},
            {"border", "1px solid #ccc"},
            {"border-radius", "3px"}
        }),
        Node::rule(".sidebar .search input[type=\"submit\"]", {
            {"width", "100%"},
            {"padding", "8px"},
            {"margin-top", "10px"},
            {"background-color", "#0066cc"},
            {"color", "white"},
            {"border", "none"},
            {"border-radius", "3px"},
            {"cursor", "pointer"}
        }),
        Node::rule(".sidebar .search input[type=\"submit\"]:hover", {
            {"background-color", "#0052a3"}
        }),

        Node::comment("Footer-Bereich"),
        Node::rule(".footer-wrapper", {
            {"background-color", "#333"},
            {"color", "white"},
            {"padding", "20px 0"},
            {"margin-top", "40px"}
        }),
        Node::rule(".footer", {
            {"max-width", "1200px"},
            {"margin", "0 auto"},
            {"padding", "0 20px"},
            {"display", "flex"},
            {"justify-content", "space-between"},
            {"align-items", "center"}
        }),
        Node::rule(".footer a", {
            {"color", "white"},
            {"text-decoration", "none"}
        }),
        Node::rule(".footer a:hover", {
            {"text-decoration", "underline"}
        }),

        Node::comment("Responsive Design"),
        Node::media("@media (max-width: 768px)", {
            Node::rule(".content-wrapper", {
                {"flex-direction", "column"}
            }),
            Node::rule(".sidebar", {
                {"width", "100%"}
            }),
            Node::rule(".header", {
                {"flex-direction", "column"},
                {"text-align", "center"}
            }),
            Node::rule(".rel", {
                {"margin-top", "10px"}
            })
        })
    };

    std::ofstream output(argv[1], std::ios::binary);
    if (!output) {
        std::cerr << "Could not open output file: " << argv[1] << '\n';
        return 1;
    }

    renderNodes(output, document);
    if (!output) {
        std::cerr << "Failed to write output file: " << argv[1] << '\n';
        return 1;
    }

    return 0;
}
