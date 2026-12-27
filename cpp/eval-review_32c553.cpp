// abstraction-provenance: {"artifact_sha256": "113bfc7cf92e07e2d3ab6433ea877e6ae73c2711260e9982b7c55afcda5f6024", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "cpp"}
// eval-review.html — portiert nach cpp
// Quelle: html, Projects@python-hardener:python-hardener/eval-review.html
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

#include <algorithm>
#include <cctype>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <memory>
#include <sstream>
#include <string>
#include <unordered_set>
#include <vector>

struct Node {
    enum class Kind { Element, Text, Comment, Declaration };

    Kind kind;
    std::string opening;
    std::string closing;
    std::string text;
    std::string tag_name;
    std::vector<std::unique_ptr<Node>> children;

    explicit Node(Kind node_kind) : kind(node_kind) {}
};

static std::string lower_ascii(std::string value) {
    std::transform(value.begin(), value.end(), value.begin(),
                   [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return value;
}

static std::string tag_name_from_opening(const std::string& token) {
    std::size_t i = 1;
    while (i < token.size() &&
           std::isspace(static_cast<unsigned char>(token[i]))) {
        ++i;
    }

    const std::size_t begin = i;
    while (i < token.size()) {
        const unsigned char c = static_cast<unsigned char>(token[i]);
        if (std::isspace(c) || c == '/' || c == '>') {
            break;
        }
        ++i;
    }

    return lower_ascii(token.substr(begin, i - begin));
}

static std::string read_tag_token(const std::string& source, std::size_t& position) {
    const std::size_t begin = position;
    char quote = '\0';

    while (position < source.size()) {
        const char c = source[position++];
        if (quote != '\0') {
            if (c == quote) {
                quote = '\0';
            }
        } else if (c == '"' || c == '\'') {
            quote = c;
        } else if (c == '>') {
            break;
        }
    }

    return source.substr(begin, position - begin);
}

static std::size_t find_raw_element_close(const std::string& source,
                                          std::size_t position,
                                          const std::string& tag_name) {
    const std::string lowered = lower_ascii(source);
    const std::string needle = "</" + tag_name;
    std::size_t found = lowered.find(needle, position);

    while (found != std::string::npos) {
        const std::size_t after_name = found + needle.size();
        if (after_name >= source.size()) {
            return found;
        }

        const unsigned char next = static_cast<unsigned char>(source[after_name]);
        if (std::isspace(next) || next == '>' || next == '/') {
            return found;
        }

        found = lowered.find(needle, found + 2);
    }

    return std::string::npos;
}

static bool is_void_element(const std::string& name) {
    static const std::unordered_set<std::string> void_elements = {
        "area", "base", "br", "col", "embed", "hr", "img", "input",
        "link", "meta", "param", "source", "track", "wbr"
    };
    return void_elements.find(name) != void_elements.end();
}

static std::unique_ptr<Node> parse_document(const std::string& source) {
    auto root = std::make_unique<Node>(Node::Kind::Element);
    std::vector<Node*> stack{root.get()};
    std::size_t position = 0;

    while (position < source.size()) {
        Node* parent = stack.back();

        if (!parent->tag_name.empty() &&
            (parent->tag_name == "script" || parent->tag_name == "style")) {
            const std::size_t close_position =
                find_raw_element_close(source, position, parent->tag_name);
            const std::size_t end =
                close_position == std::string::npos ? source.size() : close_position;

            if (end > position) {
                auto text = std::make_unique<Node>(Node::Kind::Text);
                text->text = source.substr(position, end - position);
                parent->children.push_back(std::move(text));
            }
            position = end;
            if (close_position == std::string::npos) {
                break;
            }
        }

        if (source[position] != '<') {
            const std::size_t next = source.find('<', position);
            const std::size_t end =
                next == std::string::npos ? source.size() : next;

            auto text = std::make_unique<Node>(Node::Kind::Text);
            text->text = source.substr(position, end - position);
            parent->children.push_back(std::move(text));
            position = end;
            continue;
        }

        if (source.compare(position, 4, "<!--") == 0) {
            const std::size_t begin = position;
            const std::size_t end_marker = source.find("-->", position + 4);
            position = end_marker == std::string::npos
                           ? source.size()
                           : end_marker + 3;

            auto comment = std::make_unique<Node>(Node::Kind::Comment);
            comment->text = source.substr(begin, position - begin);
            parent->children.push_back(std::move(comment));
            continue;
        }

        if (position + 1 < source.size() &&
            (source[position + 1] == '!' || source[position + 1] == '?')) {
            auto declaration = std::make_unique<Node>(Node::Kind::Declaration);
            declaration->text = read_tag_token(source, position);
            parent->children.push_back(std::move(declaration));
            continue;
        }

        if (position + 1 < source.size() && source[position + 1] == '/') {
            const std::string closing_token = read_tag_token(source, position);
            const std::string closing_name = tag_name_from_opening(closing_token);

            for (std::size_t i = stack.size(); i > 1; --i) {
                Node* candidate = stack[i - 1];
                if (candidate->tag_name == closing_name) {
                    candidate->closing = closing_token;
                    stack.resize(i - 1);
                    break;
                }
            }
            continue;
        }

        const std::string opening_token = read_tag_token(source, position);
        if (opening_token.size() < 3 || opening_token[0] != '<') {
            auto text = std::make_unique<Node>(Node::Kind::Text);
            text->text = opening_token;
            stack.back()->children.push_back(std::move(text));
            continue;
        }

        auto element = std::make_unique<Node>(Node::Kind::Element);
        element->opening = opening_token;
        element->tag_name = tag_name_from_opening(opening_token);

        const bool self_closing =
            opening_token.size() >= 2 &&
            opening_token[opening_token.size() - 2] == '/';

        Node* element_pointer = element.get();
        stack.back()->children.push_back(std::move(element));

        if (!self_closing && !is_void_element(element_pointer->tag_name)) {
            stack.push_back(element_pointer);
        }
    }

    return root;
}

static void write_node(std::ostream& output, const Node& node) {
    switch (node.kind) {
        case Node::Kind::Text:
        case Node::Kind::Comment:
        case Node::Kind::Declaration:
            output << node.text;
            return;

        case Node::Kind::Element:
            if (!node.opening.empty()) {
                output << node.opening;
            }
            for (const auto& child : node.children) {
                write_node(output, *child);
            }
            if (!node.closing.empty()) {
                output << node.closing;
            }
            return;
    }
}

int main(int argc, char* argv[]) {
    if (argc < 2 || argc > 3) {
        std::cerr << "Usage: " << argv[0]
                  << " <output-file> [input-html-file]\n";
        return 2;
    }

    const std::filesystem::path output_path(argv[1]);
    const std::filesystem::path input_path =
        argc == 3 ? std::filesystem::path(argv[2])
                  : std::filesystem::path("eval-review.html");

    std::ifstream input(input_path, std::ios::binary);
    if (!input) {
        std::cerr << "Cannot open input HTML file: " << input_path.string() << '\n';
        return 1;
    }

    std::ostringstream source_buffer;
    source_buffer << input.rdbuf();
    if (input.bad()) {
        std::cerr << "Failed while reading input HTML file: "
                  << input_path.string() << '\n';
        return 1;
    }

    const std::unique_ptr<Node> document = parse_document(source_buffer.str());

    std::ofstream output(output_path, std::ios::binary | std::ios::trunc);
    if (!output) {
        std::cerr << "Cannot open output file: " << output_path.string() << '\n';
        return 1;
    }

    write_node(output, *document);
    if (!output) {
        std::cerr << "Failed while writing output file: "
                  << output_path.string() << '\n';
        return 1;
    }

    return 0;
}
