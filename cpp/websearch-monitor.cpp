// abstraction-provenance: {"artifact_sha256": "ca5b98e5e6d2316208aa352abc0daf09139cfdb640391786f601f22a679c8d9e", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "cpp"}
// websearch-monitor.sh — portiert nach cpp
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
// auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <cstdlib>
#include <iostream>
#include <string>

std::string shellQuote(const std::string& value) {
    std::string quoted = "'";
    for (char ch : value) {
        if (ch == '\'') {
            quoted += "'\\''";
        } else {
            quoted += ch;
        }
    }
    quoted += "'";
    return quoted;
}

int main(int argc, char* argv[]) {
    const std::string topic =
        argc > 1 ? argv[1] : "Linux kernel security updates";

    // Sicherheits-News prüfen
    std::cout << "Prüfe: " << topic << '\n';
    std::cout.flush();

    // Zuerst die Tavily-CLI versuchen
    if (std::system("command -v tvly >/dev/null 2>&1") == 0) {
        const std::string command =
            "tvly search " + shellQuote(topic) +
            " --topic news --time-range week --max-results 5 "
            "--include-answer advanced 2>/dev/null | "
            "jq -r '.answer // \"Keine Zusammenfassung verfügbar\"'";
        return std::system(command.c_str());
    }

    // Fallback auf eine einfache Web-Suche
    std::string encodedTopic = topic;
    for (char& ch : encodedTopic) {
        if (ch == ' ') {
            ch = '+';
        }
    }

    const std::string url =
        "http://localhost:8888/search?q=" + encodedTopic + "&format=json";
    const std::string command =
        "curl -s " + shellQuote(url) +
        " 2>/dev/null | jq -r '.results[:3] | .[] | \"\\(.title)\\n\\(.url)\"' "
        "|| echo \"SearXNG nicht verfügbar\"";

    return std::system(command.c_str());
}
