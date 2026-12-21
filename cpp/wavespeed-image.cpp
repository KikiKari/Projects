// abstraction-provenance: {"artifact_sha256": "b424bc5b873b3774a9a85ecfd185ba1b706467ce0d328411a02e31987d7a56c2", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "cpp"}
// wavespeed-image.js — portiert nach cpp
// Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:wavespeed-image.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

#include <cstdlib>
#include <filesystem>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>

namespace {
constexpr int MAX_IMAGES = 7;
constexpr double PRICE_PER_IMAGE = 0.14;

void showUsage() {
    std::cout << R"(
Usage: wavespeed-image <command> [options]

Commands:
  analyze <image...>    Analyze one or more images

Options:
  --prompt <text>       Analysis prompt (required)
  --dry-run             Show cost without executing
  -h, --help            Show this help

Examples:
  wavespeed-image analyze photo.jpg --prompt "What's in this image?"
  wavespeed-image analyze img1.jpg img2.jpg --prompt "Compare these"
)" << '\n';
}

void showCostWarning(std::size_t imageCount) {
    std::ostringstream totalCostStream;
    totalCostStream << std::fixed << std::setprecision(2)
                    << imageCount * PRICE_PER_IMAGE;
    const std::string totalCost = totalCostStream.str();
    const std::string count = std::to_string(imageCount);
    const std::string price = "0.14";

    std::cout << "\n"
              << "╔════════════════════════════════════════════════════════════╗\n"
              << "║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║\n"
              << "╠════════════════════════════════════════════════════════════╣\n"
              << "║  Anzahl Bilder: " << count
              << std::string(count.size() < 44 ? 44 - count.size() : 0, ' ')
              << "║\n"
              << "║  Preis pro Bild: $" << price
              << std::string(price.size() < 43 ? 43 - price.size() : 0, ' ')
              << "║\n"
              << "║  Gesamtkosten: ~$" << totalCost
              << std::string(totalCost.size() < 44 ? 44 - totalCost.size() : 0, ' ')
              << "║\n"
              << "╠════════════════════════════════════════════════════════════╣\n"
              << "║  Abrechnung über dein WaveSpeed Guthaben                   ║\n"
              << "║  https://wavespeed.ai/account/billing                      ║\n"
              << "╚════════════════════════════════════════════════════════════╝\n"
              << '\n';
}

std::string basename(const std::string& path) {
    if (path.empty()) {
        return ".";
    }

    std::size_t end = path.size();
    while (end > 0 && path[end - 1] == '/') {
        --end;
    }
    if (end == 0) {
        return "/";
    }

    const std::size_t separator = path.rfind('/', end - 1);
    return path.substr(separator == std::string::npos ? 0 : separator + 1,
                       end - (separator == std::string::npos ? 0 : separator + 1));
}

struct AnalysisResult {
    std::string file;
    std::string analysis;
};

std::vector<AnalysisResult> analyzeImages(
    const std::vector<std::string>& imagePaths,
    const std::string& prompt) {
    std::cout << "\n🖼️  Analysiere " << imagePaths.size() << " Bilder...\n";
    std::cout << "📝 Prompt: \"" << prompt << "\"\n";
    std::cout << "\n⏳ Anfrage wird gesendet...\n\n";

    std::vector<AnalysisResult> results;
    for (const auto& imagePath : imagePaths) {
        const std::string file = basename(imagePath);
        results.push_back({
            file,
            "[Analyse-Ergebnis für " + file + " würde hier stehen]"
        });
    }
    return results;
}

int run(int argc, char* argv[]) {
    std::vector<std::string> args;
    for (int i = 1; i < argc; ++i) {
        args.emplace_back(argv[i]);
    }

    if (args.empty()) {
        showUsage();
        return 0;
    }
    for (const auto& arg : args) {
        if (arg == "-h" || arg == "--help") {
            showUsage();
            return 0;
        }
    }

    const char* token = std::getenv("BANANA_TOKEN");
    if (token == nullptr || *token == '\0') {
        std::cerr << "❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env\n";
        return 1;
    }

    const std::string command = args[0];

    if (command == "analyze") {
        std::vector<std::string> imagePaths;
        std::string prompt;
        std::size_t i = 1;

        while (i < args.size()) {
            if (args[i] == "--prompt") {
                ++i;
                prompt = i < args.size() ? args[i] : "";
            } else if (args[i] == "--dry-run" || args[i] == "--confirm") {
                // These flags are handled separately.
            } else if (args[i].rfind("--", 0) != 0) {
                imagePaths.push_back(args[i]);
            }
            ++i;
        }

        if (imagePaths.empty()) {
            std::cerr << "❌ Fehler: Mindestens ein Bild-Pfad erforderlich\n";
            return 1;
        }

        if (imagePaths.size() > MAX_IMAGES) {
            std::cerr << "❌ Fehler: Maximum " << MAX_IMAGES << " Bilder erlaubt\n";
            return 1;
        }

        if (prompt.empty()) {
            std::cerr << "❌ Fehler: --prompt erforderlich\n";
            return 1;
        }

        for (const auto& image : imagePaths) {
            std::error_code ec;
            if (!std::filesystem::exists(image, ec) || ec) {
                std::cerr << "❌ Fehler: Datei nicht gefunden: " << image << '\n';
                return 1;
            }
        }

        showCostWarning(imagePaths.size());

        bool dryRun = false;
        bool confirmed = false;
        for (const auto& arg : args) {
            if (arg == "--dry-run") {
                dryRun = true;
            }
            if (arg == "--confirm") {
                confirmed = true;
            }
        }

        if (dryRun) {
            std::cout << "✅ Dry-run: Keine API-Anfrage gesendet\n\n";
            return 0;
        }

        if (!confirmed) {
            std::cout << "\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen\n";
            std::cout << "   Befehl: wavespeed-image analyze ";
            for (std::size_t index = 0; index < imagePaths.size(); ++index) {
                if (index > 0) {
                    std::cout << ' ';
                }
                std::cout << imagePaths[index];
            }
            std::cout << " --prompt \"" << prompt << "\" --confirm\n\n";
            return 0;
        }

        const auto results = analyzeImages(imagePaths, prompt);
        std::cout << "✅ Analyse abgeschlossen\n\n";
        for (const auto& result : results) {
            std::cout << "📄 " << result.file << ":\n";
            std::cout << "   " << result.analysis << "\n\n";
        }
        return 0;
    }

    std::cerr << "❌ Unbekannter Befehl: " << command << '\n';
    showUsage();
    return 1;
}
}  // namespace

int main(int argc, char* argv[]) {
    try {
        return run(argc, argv);
    } catch (const std::exception& error) {
        std::cerr << "❌ Fehler: " << error.what() << '\n';
        return 1;
    }
}
