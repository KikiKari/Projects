// abstraction-provenance: {"artifact_sha256": "f434e0c0679ea319eb71dcdf0f1b861f2c4af6e7ceed25ef54916f317a445dec", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "cpp"}
// language.css — portiert nach cpp
// Quelle: css, Projects@abstractions:css/language.css
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

#include <iostream>
#include <fstream>
#include <string>
#include <vector>

void writeCSS(std::ostream& out) {
    out << "/* abstraction-provenance: {\"artifact_sha256\": \"b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634\", \"source_sha256\": \"0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6\", \"target_language\": \"css\" } */\n";
    out << "/* language.html — portiert nach css */\n";
    out << "/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html */\n";
    out << "/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html */\n";
    out << "/* Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py */\n\n";

    out << "/* Base styles from HTML document */\n";
    out << "html {\n";
    out << "    scroll-padding-top: 60px;\n";
    out << "}\n\n";

    out << "body {\n";
    out << "    font-family: Arial, sans-serif;\n";
    out << "    margin: 0;\n";
    out << "    padding: 0;\n";
    out << "    background-color: #fff;\n";
    out << "    color: #333;\n";
    out << "}\n\n";

    out << "/* Navigation styles */\n";
    out << ".navbar {\n";
    out << "    position: fixed;\n";
    out << "    top: 0;\n";
    out << "    width: 100%;\n";
    out << "    background-color: #333;\n";
    out << "    z-index: 1000;\n";
    out << "    display: flex;\n";
    out << "    flex-wrap: wrap;\n";
    out << "    align-items: center;\n";
    out << "    justify-content: space-between;\n";
    out << "}\n\n";

    out << ".navbar-item {\n";
    out << "    padding: 0.5rem 1rem;\n";
    out << "}\n\n";

    out << ".navbar-logo {\n";
    out << "    display: flex;\n";
    out << "    align-items: center;\n";
    out << "}\n\n";

    out << ".navbar-logo img {\n";
    out << "    height: 38px;\n";
    out << "    width: 52.83px;\n";
    out << "}\n\n";

    out << ".navbar-logo-tm {\n";
    out << "    font-size: 0.8rem;\n";
    out << "    margin-left: 0.5rem;\n";
    out << "    color: #fff;\n";
    out << "}\n\n";

    out << ".navbar-menu {\n";
    out << "    display: flex;\n";
    out << "    flex-grow: 1;\n";
    out << "    justify-content: space-between;\n";
    out << "}\n\n";

    out << ".navbar-start, .navbar-end {\n";
    out << "    display: flex;\n";
    out << "    align-items: center;\n";
    out << "}\n\n";

    out << ".navbar-dropdown {\n";
    out << "    background-color: #333;\n";
    out << "    border-radius: 4px;\n";
    out << "    display: none;\n";
    out << "    min-width: 160px;\n";
    out << "    position: absolute;\n";
    out << "    z-index: 1;\n";
    out << "}\n\n";

    out << ".navbar-dropdown.is-right {\n";
    out << "    right: 0;\n";
    out << "}\n\n";

    out << ".navbar-dropdown.is-rounded {\n";
    out << "    border-radius: 4px;\n";
    out << "}\n\n";

    out << ".navbar-link:hover + .navbar-dropdown,\n";
    out << ".navbar-dropdown:hover {\n";
    out << "    display: block;\n";
    out << "}\n\n";

    out << ".navbar-divider {\n";
    out << "    background-color: #666;\n";
    out << "    border: none;\n";
    out << "    height: 1px;\n";
    out << "    margin: 0.5rem 0;\n";
    out << "}\n\n";

    out << ".navbar-item.has-dropdown {\n";
    out << "    position: relative;\n";
    out << "}\n\n";

    out << ".navbar-item.has-dropdown:hover .navbar-dropdown {\n";
    out << "    display: block;\n";
    out << "}\n\n";

    out << ".field.has-addons {\n";
    out << "    display: flex;\n";
    out << "}\n\n";

    out << ".control {\n";
    out << "    position: relative;\n";
    out << "}\n\n";

    out << ".input {\n";
    out << "    padding: 0.5rem;\n";
    out << "    border: 1px solid #ccc;\n";
    out << "    border-radius: 4px;\n";
    out << "}\n\n";

    out << ".button {\n";
    out << "    padding: 0.5rem 1rem;\n";
    out << "    background-color: #007bff;\n";
    out << "    color: white;\n";
    out << "    border: none;\n";
    out << "    border-radius: 4px;\n";
    out << "    cursor: pointer;\n";
    out << "}\n\n";

    out << ".button:hover {\n";
    out << "    background-color: #0056b3;\n";
    out << "}\n\n";

    out << "/* Modal styles */\n";
    out << ".modal {\n";
    out << "    display: none;\n";
    out << "    position: fixed;\n";
    out << "    z-index: 1001;\n";
    out << "    left: 0;\n";
    out << "    top: 0;\n";
    out << "    width: 100%;\n";
    out << "    height: 100%;\n";
    out << "    overflow: auto;\n";
    out << "    background-color: rgba(0,0,0,0.4);\n";
    out << "}\n\n";

    out << ".modal-background {\n";
    out << "    position: fixed;\n";
    out << "    top: 0;\n";
    out << "    left: 0;\n";
    out << "    width: 100%;\n";
    out << "    height: 100%;\n";
    out << "    background-color: rgba(0,0,0,0.4);\n";
    out << "}\n\n";

    out << ".modal-content {\n";
    out << "    background-color: #fefefe;\n";
    out << "    margin: 15% auto;\n";
    out << "    padding: 20px;\n";
    out << "    border: 1px solid #888;\n";
    out << "    width: 80%;\n";
    out << "    max-width: 600px;\n";
    out << "    border-radius: 4px;\n";
    out << "}\n\n";

    out << ".modal-close {\n";
    out << "    color: #aaa;\n";
    out << "    float: right;\n";
    out << "    font-size: 28px;\n";
    out << "    font-weight: bold;\n";
    out << "    cursor: pointer;\n";
    out << "}\n\n";

    out << ".modal-close:hover,\n";
    out << ".modal-close:focus {\n";
    out << "    color: black;\n";
    out << "}\n\n";

    out << "/* Layout styles */\n";
    out << ".tile {\n";
    out << "    display: flex;\n";
    out << "    flex-wrap: wrap;\n";
    out << "}\n\n";

    out << ".tile.is-ancestor {\n";
    out << "    margin: 0 -0.75rem;\n";
    out << "}\n\n";

    out << ".tile.is-parent {\n";
    out << "    padding: 0.75rem;\n";
    out << "}\n\n";

    out << ".tile.is-2 {\n";
    out << "    flex: none;\n";
    out << "    width: 16.66667%;\n";
    out << "}\n\n";

    out << ".tile.is-hidden {\n";
    out << "    display: none;\n";
    out << "}\n\n";

    out << ".section {\n";
    out << "    padding: 3rem 0;\n";
    out << "}\n\n";

    out << ".container {\n";
    out << "    max-width: 1200px;\n";
    out << "    margin: 0 auto;\n";
    out << "    padding: 0 1rem;\n";
    out << "}\n\n";

    out << ".columns {\n";
    out << "    display: flex;\n";
    out << "    flex-wrap: wrap;\n";
    out << "}\n\n";

    out << ".one-col {\n";
    out << "    width: 100%;\n";
    out << "}\n\n";

    out << "/* Content styles */\n";
    out << ".page-header {\n";
    out << "    text-align: center;\n";
    out << "    padding: 2rem 0;\n";
    out << "}\n\n";

    out << ".page-title {\n";
    out << "    font-size: 2.5rem;\n";
    out << "    font-weight: bold;\n";
    out << "    margin-bottom: 1rem;\n";
    out << "}\n\n";

    out << ".page-subtitle {\n";
    out << "    font-size: 1.2rem;\n";
    out << "    color: #666;\n";
    out << "}\n\n";

    out << ".camelia {\n";
    out << "    display: block;\n";
    out << "    margin: 2rem auto;\n";
    out << "    max-width: 300px;\n";
    out << "    height: auto;\n";
    out << "}\n\n";

    out << ".raku-h2 {\n";
    out << "    font-size: 2rem;\n";
    out << "    margin: 2rem 0 1rem 0;\n";
    out << "    color: #333;\n";
    out << "}\n\n";

    out << ".raku-anchor {\n";
    out << "    text-decoration: none;\n";
    out << "    color: #007bff;\n";
    out << "    margin-left: 0.5rem;\n";
    out << "}\n\n";

    out << ".raku-anchor:hover {\n";
    out << "    text-decoration: underline;\n";
    out << "}\n\n";

    out << "/* Footer styles */\n";
    out << ".footer {\n";
    out << "    background-color: #f8f9fa;\n";
    out << "    padding: 2rem 0;\n";
    out << "    border-top: 1px solid #dee2e6;\n";
    out << "}\n\n";

    out << ".level {\n";
    out << "    display: flex;\n";
    out << "    justify-content: space-between;\n";
    out << "    align-items: center;\n";
    out << "}\n\n";

    out << ".level-left, .level-right {\n";
    out << "    display: flex;\n";
    out << "    align-items: center;\n";
    out << "}\n\n";

    out << ".level-item {\n";
    out << "    margin: 0 1rem;\n";
    out << "}\n\n";

    out << "/* Toggle switches */\n";
    out << ".chyronToggle, .centreToggle {\n";
    out << "    display: inline-block;\n";
    out << "    position: relative;\n";
    out << "    width: var(--switch-width, 8em);\n";
    out << "    height: 2em;\n";
    out << "    background-color: #ddd;\n";
    out << "    border-radius: 1em;\n";
    out << "    cursor: pointer;\n";
    out << "}\n\n";

    out << ".chyronToggle input, .centreToggle input {\n";
    out << "    opacity: 0;\n";
    out << "    width: 0;\n";
    out << "    height: 0;\n";
    out << "}\n\n";

    out << ".chyronToggle .text, .centreToggle .text {\n";
    out << "    position: absolute;\n";
    out << "    top: 50%;\n";
    out << "    left: 50%;\n";
    out << "    transform: translate(-50%, -50%);\n";
    out << "    font-size: 0.8rem;\n";
    out << "    font-weight: bold;\n";
    out << "    color: #333;\n";
    out << "}\n\n";

    out << ".chyronToggle .on, .chyronToggle .off,\n";
    out << ".centreToggle .on, .centreToggle .off {\n";
    out << "    position: absolute;\n";
    out << "    top: 50%;\n";
    out << "    transform: translateY(-50%);\n";
    out << "    font-size: 0.7rem;\n";
    out << "    color: #666;\n";
    out << "}\n\n";

    out << ".chyronToggle .on, .centreToggle .on {\n";
    out << "    left: 0.5em;\n";
    out << "}\n\n";

    out << ".chyronToggle .off, .centreToggle .off {\n";
    out << "    right: 0.5em;\n";
    out << "}\n\n";

    out << "/* Search styles */\n";
    out << ".autoComplete_options {\n";
    out << "    position: relative;\n";
    out << "}\n\n";

    out << ".ss-selected {\n";
    out << "    font-weight: bold;\n";
    out << "    color: #007bff;\n";
    out << "}\n\n";

    out << ".options-search-controls {\n";
    out << "    display: flex;\n";
    out << "    flex-direction: column;\n";
    out << "    gap: 1rem;\n";
    out << "}\n\n";

    out << "/* Edit button */\n";
    out << ".page-edit {\n";
    out << "    position: absolute;\n";
    out << "    top: 1rem;\n";
    out << "    right: 1rem;\n";
    out << "    z-index: 100;\n";
    out << "}\n\n";

    out << ".page-edit-button {\n";
    out << "    background-color: #007bff;\n";
    out << "    color: white;\n";
    out << "    border: none;\n";
    out << "    border-radius: 4px;\n";
    out << "    padding: 0.5rem;\n";
    out << "    cursor: pointer;\n";
    out << "    text-decoration: none;\n";
    out << "    display: inline-block;\n";
    out << "}\n\n";

    out << ".page-edit-button:hover {\n";
    out << "    background-color: #0056b3;\n";
    out << "}\n\n";

    out << ".icon {\n";
    out << "    display: inline-block;\n";
    out << "}\n\n";

    out << "/* Responsive adjustments */\n";
    out << "@media screen and (max-width: 768px) {\n";
    out << "    .navbar-menu {\n";
    out << "        flex-direction: column;\n";
    out << "    }\n\n";
    out << "    .navbar-start, .navbar-end {\n";
    out << "        flex-direction: column;\n";
    out << "        align-items: flex-start;\n";
    out << "    }\n\n";
    out << "    .tile.is-2 {\n";
    out << "        width: 100%;\n";
    out << "    }\n";
    out << "}\n";
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "Usage: " << argv[0] << " <output_file>\n";
        return 1;
    }

    std::ofstream out(argv[1]);
    if (!out.is_open()) {
        std::cerr << "Error: Cannot open file '" << argv[1] << "' for writing.\n";
        return 1;
    }

    writeCSS(out);
    out.close();

    return 0;
}
