// abstraction-provenance: {"artifact_sha256": "22bf7045ac39bfc6c45ece7af1c342a8e094f975e4e0761dda3b80d9da3552ae", "source_sha256": "ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7", "target_language": "cpp"}
// vision-check.html — portiert nach cpp
// Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html
// auch in: Onboarding@main:docs/reference-library/examples/vision-check.html
// Erzeugt: 2027-01-02 durch ABSTRACTIONS_MANAGER.py

#include <cctype>
#include <fstream>
#include <iostream>
#include <string>
#include <unordered_set>
#include <utility>
#include <vector>

struct Node {
    enum class Kind { Element, Text, Raw };

    Kind kind = Kind::Text;
    std::string name;
    std::string value;
    std::vector<std::pair<std::string, std::string>> attributes;
    std::vector<Node> children;
    bool selfClosing = false;
};

class HtmlParser {
public:
    explicit HtmlParser(std::string source) : source_(std::move(source)) {}

    std::vector<Node> parse() {
        return parseChildren({});
    }

private:
    std::string source_;
    std::size_t position_ = 0;

    static bool isVoidElement(const std::string& name) {
        static const std::unordered_set<std::string> voidElements{
            "area", "base", "br", "col", "embed", "hr", "img", "input",
            "link", "meta", "param", "source", "track", "wbr"
        };
        return voidElements.find(name) != voidElements.end();
    }

    static std::string lower(std::string value) {
        for (char& ch : value) {
            ch = static_cast<char>(std::tolower(static_cast<unsigned char>(ch)));
        }
        return value;
    }

    static bool isNameCharacter(char ch) {
        const unsigned char c = static_cast<unsigned char>(ch);
        return std::isalnum(c) || ch == '-' || ch == '_' || ch == ':' || ch == '.';
    }

    void skipWhitespace() {
        while (position_ < source_.size() &&
               std::isspace(static_cast<unsigned char>(source_[position_]))) {
            ++position_;
        }
    }

    std::string readName() {
        const std::size_t start = position_;
        while (position_ < source_.size() && isNameCharacter(source_[position_])) {
            ++position_;
        }
        return source_.substr(start, position_ - start);
    }

    std::size_t findRawClosingTag(const std::string& tag) const {
        const std::string loweredSource = lower(source_);
        const std::string closing = "</" + lower(tag);
        return loweredSource.find(closing, position_);
    }

    std::vector<Node> parseChildren(const std::string& closingTag) {
        std::vector<Node> result;

        while (position_ < source_.size()) {
            if (!closingTag.empty() && source_.compare(position_, 2, "</") == 0) {
                const std::size_t end = source_.find('>', position_ + 2);
                position_ = end == std::string::npos ? source_.size() : end + 1;
                return result;
            }

            if (source_.compare(position_, 4, "<!--") == 0) {
                const std::size_t end = source_.find("-->", position_ + 4);
                const std::size_t length = end == std::string::npos
                    ? source_.size() - position_
                    : end + 3 - position_;
                result.push_back(Node{Node::Kind::Raw, {}, source_.substr(position_, length)});
                position_ += length;
                continue;
            }

            if (source_.compare(position_, 2, "<!") == 0 ||
                source_.compare(position_, 2, "<?") == 0) {
                const std::size_t end = source_.find('>', position_ + 2);
                const std::size_t length = end == std::string::npos
                    ? source_.size() - position_
                    : end + 1 - position_;
                result.push_back(Node{Node::Kind::Raw, {}, source_.substr(position_, length)});
                position_ += length;
                continue;
            }

            if (source_[position_] == '<' && position_ + 1 < source_.size() &&
                std::isalpha(static_cast<unsigned char>(source_[position_ + 1]))) {
                ++position_;
                Node element;
                element.kind = Node::Kind::Element;
                element.name = readName();

                while (position_ < source_.size()) {
                    skipWhitespace();
                    if (position_ >= source_.size()) {
                        break;
                    }

                    if (source_.compare(position_, 2, "/>") == 0) {
                        element.selfClosing = true;
                        position_ += 2;
                        break;
                    }

                    if (source_[position_] == '>') {
                        ++position_;
                        break;
                    }

                    const std::string attributeName = readName();
                    if (attributeName.empty()) {
                        ++position_;
                        continue;
                    }

                    skipWhitespace();
                    std::string attributeValue;
                    if (position_ < source_.size() && source_[position_] == '=') {
                        ++position_;
                        skipWhitespace();

                        if (position_ < source_.size() &&
                            (source_[position_] == '"' || source_[position_] == '\'')) {
                            const char quote = source_[position_++];
                            const std::size_t start = position_;
                            while (position_ < source_.size() && source_[position_] != quote) {
                                ++position_;
                            }
                            attributeValue = source_.substr(start, position_ - start);
                            if (position_ < source_.size()) {
                                ++position_;
                            }
                        } else {
                            const std::size_t start = position_;
                            while (position_ < source_.size() &&
                                   !std::isspace(static_cast<unsigned char>(source_[position_])) &&
                                   source_[position_] != '>') {
                                ++position_;
                            }
                            attributeValue = source_.substr(start, position_ - start);
                        }
                    }

                    element.attributes.emplace_back(attributeName, attributeValue);
                }

                const std::string normalizedName = lower(element.name);
                if (!element.selfClosing && !isVoidElement(normalizedName)) {
                    if (normalizedName == "script" || normalizedName == "style") {
                        const std::size_t close = findRawClosingTag(normalizedName);
                        if (close == std::string::npos) {
                            if (position_ < source_.size()) {
                                element.children.push_back(Node{
                                    Node::Kind::Text, {},
                                    source_.substr(position_)
                                });
                            }
                            position_ = source_.size();
                        } else {
                            if (close > position_) {
                                element.children.push_back(Node{
                                    Node::Kind::Text, {},
                                    source_.substr(position_, close - position_)
                                });
                            }
                            position_ = close;
                            const std::size_t end = source_.find('>', position_ + 2);
                            position_ = end == std::string::npos ? source_.size() : end + 1;
                        }
                    } else {
                        element.children = parseChildren(normalizedName);
                    }
                }

                result.push_back(std::move(element));
                continue;
            }

            const std::size_t nextTag = source_.find('<', position_);
            const std::size_t end = nextTag == std::string::npos ? source_.size() : nextTag;
            result.push_back(Node{
                Node::Kind::Text, {},
                source_.substr(position_, end - position_)
            });
            position_ = end;
        }

        return result;
    }
};

static void writeNodes(std::ostream& output, const std::vector<Node>& nodes) {
    for (const Node& node : nodes) {
        if (node.kind == Node::Kind::Raw || node.kind == Node::Kind::Text) {
            output << node.value;
            continue;
        }

        output << '<' << node.name;
        for (const auto& attribute : node.attributes) {
            output << ' ' << attribute.first << "=\"" << attribute.second << '"';
        }

        if (node.selfClosing) {
            output << "/>";
            continue;
        }

        output << '>';
        writeNodes(output, node.children);

        if (!node.name.empty() && !HtmlParser::isVoidElement(node.name)) {
            output << "</" << node.name << '>';
        }
    }
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Verwendung: vision-check-generator <Ausgabedatei>\n";
        return 1;
    }

    std::ifstream input("vision-check.html", std::ios::binary);
    if (!input) {
        std::cerr << "Fehler: vision-check.html konnte nicht geöffnet werden.\n";
        return 1;
    }

    const std::string source(
        (std::istreambuf_iterator<char>(input)),
        std::istreambuf_iterator<char>()
    );

    HtmlParser parser(source);
    const std::vector<Node> document = parser.parse();

    std::ofstream output(argv[1], std::ios::binary);
    if (!output) {
        std::cerr << "Fehler: Ausgabedatei konnte nicht geöffnet werden.\n";
        return 1;
    }

    writeNodes(output, document);
    if (!output) {
        std::cerr << "Fehler beim Schreiben der Ausgabedatei.\n";
        return 1;
    }

    return 0;
}
