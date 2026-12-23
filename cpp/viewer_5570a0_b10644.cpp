// abstraction-provenance: {"artifact_sha256": "0fb14206db7deacbd073203b923d0075c51c7d6cde49e626cc185e4db8e4090d", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "cpp"}
// viewer_5570a0.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/viewer_5570a0.css
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <map>
#include <memory>
#include <sstream>
#include <iomanip>

struct Property {
    std::string name;
    std::string value;
    
    Property(std::string n, std::string v) : name(std::move(n)), value(std::move(v)) {}
};

class Rule {
    std::string selector;
    std::vector<Property> properties;
    
public:
    explicit Rule(std::string sel) : selector(std::move(sel)) {}
    
    Rule& add(std::string name, std::string value) {
        properties.emplace_back(std::move(name), std::move(value));
        return *this;
    }
    
    void write(std::ostream& out, int indent = 0) const {
        std::string ind(indent, ' ');
        out << ind << selector << " {\n";
        for (const auto& p : properties) {
            out << ind << "  " << p.name << ": " << p.value << ";\n";
        }
        out << ind << "}\n";
    }
};

class KeyframesRule {
    std::string name;
    std::map<std::string, std::vector<Property>> keyframes;
    
public:
    explicit KeyframesRule(std::string n) : name(std::move(n)) {}
    
    KeyframesRule& at(std::string selector) {
        current_selector = std::move(selector);
        return *this;
    }
    
    KeyframesRule& add(std::string name, std::string value) {
        keyframes[current_selector].emplace_back(std::move(name), std::move(value));
        return *this;
    }
    
    void write(std::ostream& out, int indent = 0) const {
        std::string ind(indent, ' ');
        out << ind << "@keyframes " << name << " {\n";
        for (const auto& [sel, props] : keyframes) {
            out << ind << "  " << sel << " {\n";
            for (const auto& p : props) {
                out << ind << "    " << p.name << ": " << p.value << ";\n";
            }
            out << ind << "  }\n";
        }
        out << ind << "}\n";
    }
    
private:
    std::string current_selector;
};

class MediaQuery {
    std::string condition;
    std::vector<std::unique_ptr<Rule>> rules;
    
public:
    explicit MediaQuery(std::string cond) : condition(std::move(cond)) {}
    
    Rule& add_rule(std::string selector) {
        rules.emplace_back(std::make_unique<Rule>(std::move(selector)));
        return *rules.back();
    }
    
    void write(std::ostream& out, int indent = 0) const {
        std::string ind(indent, ' ');
        out << ind << "@media " << condition << " {\n";
        for (const auto& r : rules) {
            r->write(out, indent + 2);
            out << "\n";
        }
        out << ind << "}\n";
    }
};

class Stylesheet {
    std::vector<std::unique_ptr<Rule>> rules;
    std::vector<std::unique_ptr<KeyframesRule>> keyframes;
    std::vector<std::unique_ptr<MediaQuery>> media_queries;
    
public:
    Rule& add_rule(std::string selector) {
        rules.emplace_back(std::make_unique<Rule>(std::move(selector)));
        return *rules.back();
    }
    
    KeyframesRule& add_keyframes(std::string name) {
        keyframes.emplace_back(std::make_unique<KeyframesRule>(std::move(name)));
        return *keyframes.back();
    }
    
    MediaQuery& add_media(std::string condition) {
        media_queries.emplace_back(std::make_unique<MediaQuery>(std::move(condition)));
        return *media_queries.back();
    }
    
    void write(std::ostream& out) const {
        for (size_t i = 0; i < rules.size(); ++i) {
            rules[i]->write(out);
            if (i + 1 < rules.size() || !keyframes.empty() || !media_queries.empty()) out << "\n";
        }
        for (size_t i = 0; i < keyframes.size(); ++i) {
            keyframes[i]->write(out);
            if (i + 1 < keyframes.size() || !media_queries.empty()) out << "\n";
        }
        for (size_t i = 0; i < media_queries.size(); ++i) {
            media_queries[i]->write(out);
            if (i + 1 < media_queries.size()) out << "\n";
        }
    }
};

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Usage: " << argv[0] << " <output.css>\n";
        return 1;
    }
    
    Stylesheet css;
    
    css.add_rule(":root")
        .add("--bg", "#0f1115")
        .add("--card", "#171a21")
        .add("--line", "#262b36")
        .add("--text", "#f2f4f8")
        .add("--muted", "#9aa3b2")
        .add("--tt", "#fe2c55")
        .add("--ok", "#22c55e")
        .add("--warn", "#f59e0b")
        .add("color-scheme", "dark");
    
    auto& light_media = css.add_media("(prefers-color-scheme: light)");
    light_media.add_rule(":root")
        .add("--bg", "#f6f7f9")
        .add("--card", "#fff")
        .add("--line", "#e3e6ea")
        .add("--text", "#16191d")
        .add("--muted", "#6b7280");
    
    css.add_rule("*")
        .add("box-sizing", "border-box");
    
    css.add_rule("body")
        .add("margin", "0")
        .add("background", "var(--bg)")
        .add("color", "var(--text)")
        .add("font", "15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif");
    
    css.add_rule(".wrap")
        .add("max-width", "1180px")
        .add("margin", "0 auto")
        .add("padding", "16px");
    
    css.add_rule("header")
        .add("display", "flex")
        .add("gap", "12px")
        .add("align-items", "center")
        .add("flex-wrap", "wrap")
        .add("margin-bottom", "12px");
    
    css.add_rule("h1")
        .add("font-size", "17px")
        .add("margin", "0")
        .add("font-weight", "650");
    
    css.add_rule(".badge")
        .add("display", "inline-flex")
        .add("align-items", "center")
        .add("gap", "6px")
        .add("font-size", "11.5px")
        .add("font-weight", "700")
        .add("padding", "3px 10px")
        .add("border-radius", "99px")
        .add("background", "#2a2f3a")
        .add("color", "var(--muted)");
    
    css.add_rule(".badge.live")
        .add("background", "var(--tt)")
        .add("color", "#fff");
    
    css.add_rule(".badge .dot")
        .add("width", "6px")
        .add("height", "6px")
        .add("border-radius", "50%")
        .add("background", "currentColor");
    
    css.add_rule(".badge.live .dot")
        .add("animation", "pulse 1.6s infinite");
    
    auto& pulse = css.add_keyframes("pulse");
    pulse.at("0%, 100%").add("opacity", "1");
    pulse.at("50%").add("opacity", ".25");
    
    css.add_rule("input, select, button")
        .add("font", "inherit")
        .add("border-radius", "8px")
        .add("border", "1px solid var(--line)")
        .add("background", "var(--card)")
        .add("color", "var(--text)")
        .add("padding", "9px 12px");
    
    css.add_rule("input")
        .add("min-width", "220px");
    
    css.add_rule("button")
        .add("cursor", "pointer")
        .add("font-weight", "600");
    
    css.add_rule("button.primary")
        .add("background", "var(--tt)")
        .add("border-color", "var(--tt)")
        .add("color", "#fff");
    
    css.add_rule(".row")
        .add("display", "flex")
        .add("gap", "8px")
        .add("flex-wrap", "wrap")
        .add("align-items", "center")
        .add("margin-bottom", "10px");
    
    css.add_rule(".grid")
        .add("display", "grid")
        .add("grid-template-columns", "minmax(0,2fr) minmax(280px,1fr)")
        .add("gap", "14px");
    
    auto& responsive_media = css.add_media("(max-width: 900px)");
    responsive_media.add_rule(".grid")
        .add("grid-template-columns", "1fr");
    
    css.add_rule(".card")
        .add("background", "var(--card)")
        .add("border", "1px solid var(--line)")
        .add("border-radius", "12px")
        .add("padding", "14px");
    
    css.add_rule(".player")
        .add("position", "relative")
        .add("width", "100%")
        .add("aspect-ratio", "9/16")
        .add("max-height", "80vh")
        .add("background", "#000")
        .add("border-radius", "12px")
        .add("overflow", "hidden")
        .add("border", "1px solid var(--line)");
    
    css.add_rule(".player iframe")
        .add("position", "absolute")
        .add("inset", "0")
        .add("width", "100%")
        .add("height", "100%")
        .add("border", "0");
    
    css.add_rule(".ph")
        .add("position", "absolute")
        .add("inset", "0")
        .add("display", "flex")
        .add("flex-direction", "column")
        .add("gap", "10px")
        .add("align-items", "center")
        .add("justify-content", "center")
        .add("color", "var(--muted)")
        .add("text-align", "center")
        .add("padding", "26px");
    
    css.add_rule("h2")
        .add("font-size", "11.5px")
        .add("text-transform", "uppercase")
        .add("letter-spacing", ".05em")
        .add("color", "var(--muted)")
        .add("margin", "0 0 8px")
        .add("font-weight", "650");
    
    css.add_rule(".meta")
        .add("color", "var(--muted)")
        .add("font-size", "13px");
    
    css.add_rule(".strong")
        .add("color", "var(--text)")
        .add("font-weight", "600");
    
    css.add_rule(".stream")
        .add("display", "flex")
        .add("gap", "10px")
        .add("padding", "6px 0")
        .add("border-bottom", "1px solid var(--line)")
        .add("font-size", "13px");
    
    css.add_rule(".stream:last-child")
        .add("border-bottom", "0");
    
    css.add_rule(".stream .when")
        .add("color", "var(--muted)")
        .add("white-space", "nowrap")
        .add("font-variant-numeric", "tabular-nums");
    
    css.add_rule(".stream .t")
        .add("flex", "1")
        .add("min-width", "0")
        .add("overflow", "hidden")
        .add("text-overflow", "ellipsis")
        .add("white-space", "nowrap");
    
    css.add_rule(".stream.now")
        .add("color", "var(--tt)")
        .add("font-weight", "650");
    
    css.add_rule(".hint")
        .add("font-size", "12.5px")
        .add("color", "var(--muted)")
        .add("line-height", "1.45")
        .add("margin-top", "10px");
    
    css.add_rule("a")
        .add("color", "var(--tt)");
    
    css.add_rule("a:hover")
        .add("text-decoration", "underline");
    
    css.add_rule("code")
        .add("background", "rgba(127,127,127,.15)")
        .add("padding", "1px 5px")
        .add("border-radius", "4px")
        .add("font-size", "12.5px")
        .add("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace");
    
    std::ofstream out(argv[1]);
    if (!out) {
        std::cerr << "Failed to open output file: " << argv[1] << "\n";
        return 1;
    }
    
    css.write(out);
    return 0;
}
