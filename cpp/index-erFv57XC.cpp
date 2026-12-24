// abstraction-provenance: {"artifact_sha256": "8e4a04b815385d176f9c19a8d46a421acf1a9d0f2b8c108e3afb63addd836a1c", "source_sha256": "58a64ee7578033eb123e1e7e23612089630a0f786003006c76e9030db1751ffe", "target_language": "cpp"}
// index-erFv57XC.css — portiert nach cpp
// Quelle: css, Projects@Weather-Check:Weather-Check/assets/index-erFv57XC.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <cctype>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

struct Node {
    enum class Kind {
        Statement,
        Declaration,
        Rule
    };

    Kind kind;
    std::string first;
    std::string second;
    std::vector<Node> children;
};

static std::string trim(const std::string& text) {
    std::size_t begin = 0;
    while (begin < text.size() &&
           std::isspace(static_cast<unsigned char>(text[begin]))) {
        ++begin;
    }

    std::size_t end = text.size();
    while (end > begin &&
           std::isspace(static_cast<unsigned char>(text[end - 1]))) {
        --end;
    }

    return text.substr(begin, end - begin);
}

class CssParser {
public:
    explicit CssParser(std::string source) : source_(std::move(source)) {}

    std::vector<Node> parse() {
        return parseSequence(false);
    }

private:
    std::string source_;
    std::size_t position_ = 0;

    struct Segment {
        std::string text;
        char delimiter;
    };

    Segment readSegment() {
        const std::size_t begin = position_;
        char quote = '\0';
        int parentheses = 0;
        int brackets = 0;

        while (position_ < source_.size()) {
            const char c = source_[position_];

            if (quote != '\0') {
                if (c == '\\' && position_ + 1 < source_.size()) {
                    position_ += 2;
                    continue;
                }
                if (c == quote) {
                    quote = '\0';
                }
                ++position_;
                continue;
            }

            if (c == '"' || c == '\'') {
                quote = c;
                ++position_;
                continue;
            }

            if (c == '(') {
                ++parentheses;
                ++position_;
                continue;
            }
            if (c == ')' && parentheses > 0) {
                --parentheses;
                ++position_;
                continue;
            }
            if (c == '[') {
                ++brackets;
                ++position_;
                continue;
            }
            if (c == ']' && brackets > 0) {
                --brackets;
                ++position_;
                continue;
            }

            if (parentheses == 0 && brackets == 0 &&
                (c == '{' || c == '}' || c == ';')) {
                const std::string text =
                    source_.substr(begin, position_ - begin);
                ++position_;
                return {text, c};
            }

            ++position_;
        }

        return {source_.substr(begin), '\0'};
    }

    static std::size_t findDeclarationColon(const std::string& text) {
        char quote = '\0';
        int parentheses = 0;
        int brackets = 0;

        for (std::size_t i = 0; i < text.size(); ++i) {
            const char c = text[i];

            if (quote != '\0') {
                if (c == '\\' && i + 1 < text.size()) {
                    ++i;
                } else if (c == quote) {
                    quote = '\0';
                }
                continue;
            }

            if (c == '"' || c == '\'') {
                quote = c;
            } else if (c == '(') {
                ++parentheses;
            } else if (c == ')' && parentheses > 0) {
                --parentheses;
            } else if (c == '[') {
                ++brackets;
            } else if (c == ']' && brackets > 0) {
                --brackets;
            } else if (c == ':' && parentheses == 0 && brackets == 0) {
                return i;
            }
        }

        return std::string::npos;
    }

    std::vector<Node> parseSequence(bool insideBlock) {
        std::vector<Node> nodes;

        while (position_ < source_.size()) {
            Segment segment = readSegment();
            const std::string text = trim(segment.text);

            if (segment.delimiter == '}' || (segment.delimiter == '\0' && text.empty())) {
                break;
            }

            if (text.empty()) {
                continue;
            }

            if (segment.delimiter == '{') {
                Node rule{Node::Kind::Rule, text, {}, {}};
                rule.children = parseSequence(true);
                nodes.push_back(std::move(rule));
                continue;
            }

            if (text[0] == '@') {
                nodes.push_back({Node::Kind::Statement, text, {}, {}});
            } else if (insideBlock) {
                const std::size_t colon = findDeclarationColon(text);
                if (colon == std::string::npos) {
                    nodes.push_back({Node::Kind::Statement, text, {}, {}});
                } else {
                    nodes.push_back({
                        Node::Kind::Declaration,
                        trim(text.substr(0, colon)),
                        trim(text.substr(colon + 1)),
                        {}
                    });
                }
            } else {
                nodes.push_back({Node::Kind::Statement, text, {}, {}});
            }

            if (segment.delimiter == '\0') {
                break;
            }
        }

        return nodes;
    }
};

static void writeNodes(std::ostream& output, const std::vector<Node>& nodes) {
    for (const Node& node : nodes) {
        switch (node.kind) {
            case Node::Kind::Statement:
                output << node.first << ';';
                break;
            case Node::Kind::Declaration:
                output << node.first << ':' << node.second << ';';
                break;
            case Node::Kind::Rule:
                output << node.first << '{';
                writeNodes(output, node.children);
                output << '}';
                break;
        }
    }
}

int main(int argc, char* argv[]) {
    if (argc < 2 || argc > 3) {
        std::cerr << "Verwendung: " << argv[0]
                  << " <Ausgabedatei> [Quelldatei]\n";
        return 1;
    }

    const std::string outputPath = argv[1];
    const std::string inputPath =
        argc == 3 ? argv[2] : "index-erFv57XC.css";

    std::ifstream input(inputPath, std::ios::binary);
    if (!input) {
        std::cerr << "Quelldatei kann nicht geoeffnet werden: "
                  << inputPath << '\n';
        return 1;
    }

    std::ostringstream buffer;
    buffer << input.rdbuf();
    if (input.bad()) {
        std::cerr << "Fehler beim Lesen der Quelldatei: "
                  << inputPath << '\n';
        return 1;
    }

    CssParser parser(buffer.str());
    const std::vector<Node> document = parser.parse();

    std::ofstream output(outputPath, std::ios::binary);
    if (!output) {
        std::cerr << "Ausgabedatei kann nicht geoeffnet werden: "
                  << outputPath << '\n';
        return 1;
    }

    writeNodes(output, document);
    if (!output) {
        std::cerr << "Fehler beim Schreiben der Ausgabedatei: "
                  << outputPath << '\n';
        return 1;
    }

    return 0;
}
