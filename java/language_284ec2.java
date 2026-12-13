// abstraction-provenance: {"artifact_sha256": "710edd1ad2c871257eb0767a6bc026569a3cb306e5ac05373adb1b53eccc99e7", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "java"}
// language.css — portiert nach java
// Quelle: css, Projects@abstractions:css/language.css
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

public class LanguageCssGenerator {

    public static void main(String[] args) {
        if (args.length < 1) {
            System.err.println("Usage: java LanguageCssGenerator <output-file-path>");
            System.exit(1);
        }

        String outputPath = args[0];
        Path outputFilePath = Paths.get(outputPath);

        try {
            String cssContent = generateCss();
            Files.writeString(outputFilePath, cssContent);
            System.out.println("CSS file successfully written to: " + outputPath);
        } catch (IOException e) {
            System.err.println("Error writing CSS file: " + e.getMessage());
            System.exit(1);
        }
    }

    private static String generateCss() {
        List<String> lines = new ArrayList<>();

        // Header comments
        lines.add("/* abstraction-provenance: {\"artifact_sha256\": \"b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634\", \"source_sha256\": \"0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6\", \"target_language\": \"css\"} */");
        lines.add("/* language.html — portiert nach css */");
        lines.add("/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html */");
        lines.add("/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html */");
        lines.add("/* Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py */");
        lines.add("");

        // Base styles
        lines.add("html {");
        lines.add("    scroll-padding-top: 60px;");
        lines.add("}");
        lines.add("");

        lines.add("body {");
        lines.add("    font-family: Arial, sans-serif;");
        lines.add("    margin: 0;");
        lines.add("    padding: 0;");
        lines.add("    background-color: #fff;");
        lines.add("    color: #333;");
        lines.add("}");
        lines.add("");

        // Navigation styles
        lines.add(".navbar {");
        lines.add("    position: fixed;");
        lines.add("    top: 0;");
        lines.add("    width: 100%;");
        lines.add("    background-color: #333;");
        lines.add("    z-index: 1000;");
        lines.add("    display: flex;");
        lines.add("    flex-wrap: wrap;");
        lines.add("    align-items: center;");
        lines.add("    justify-content: space-between;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-item {");
        lines.add("    padding: 0.5rem 1rem;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-logo {");
        lines.add("    display: flex;");
        lines.add("    align-items: center;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-logo img {");
        lines.add("    height: 38px;");
        lines.add("    width: 52.83px;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-logo-tm {");
        lines.add("    font-size: 0.8rem;");
        lines.add("    margin-left: 0.5rem;");
        lines.add("    color: #fff;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-menu {");
        lines.add("    display: flex;");
        lines.add("    flex-grow: 1;");
        lines.add("    justify-content: space-between;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-start, .navbar-end {");
        lines.add("    display: flex;");
        lines.add("    align-items: center;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-dropdown {");
        lines.add("    background-color: #333;");
        lines.add("    border-radius: 4px;");
        lines.add("    display: none;");
        lines.add("    min-width: 160px;");
        lines.add("    position: absolute;");
        lines.add("    z-index: 1;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-dropdown.is-right {");
        lines.add("    right: 0;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-dropdown.is-rounded {");
        lines.add("    border-radius: 4px;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-link:hover + .navbar-dropdown,");
        lines.add(".navbar-dropdown:hover {");
        lines.add("    display: block;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-divider {");
        lines.add("    background-color: #666;");
        lines.add("    border: none;");
        lines.add("    height: 1px;");
        lines.add("    margin: 0.5rem 0;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-item.has-dropdown {");
        lines.add("    position: relative;");
        lines.add("}");
        lines.add("");

        lines.add(".navbar-item.has-dropdown:hover .navbar-dropdown {");
        lines.add("    display: block;");
        lines.add("}");
        lines.add("");

        lines.add(".field.has-addons {");
        lines.add("    display: flex;");
        lines.add("}");
        lines.add("");

        lines.add(".control {");
        lines.add("    position: relative;");
        lines.add("}");
        lines.add("");

        lines.add(".input {");
        lines.add("    padding: 0.5rem;");
        lines.add("    border: 1px solid #ccc;");
        lines.add("    border-radius: 4px;");
        lines.add("}");
        lines.add("");

        lines.add(".button {");
        lines.add("    padding: 0.5rem 1rem;");
        lines.add("    background-color: #007bff;");
        lines.add("    color: white;");
        lines.add("    border: none;");
        lines.add("    border-radius: 4px;");
        lines.add("    cursor: pointer;");
        lines.add("}");
        lines.add("");

        lines.add(".button:hover {");
        lines.add("    background-color: #0056b3;");
        lines.add("}");
        lines.add("");

        // Modal styles
        lines.add(".modal {");
        lines.add("    display: none;");
        lines.add("    position: fixed;");
        lines.add("    z-index: 1001;");
        lines.add("    left: 0;");
        lines.add("    top: 0;");
        lines.add("    width: 100%;");
        lines.add("    height: 100%;");
        lines.add("    overflow: auto;");
        lines.add("    background-color: rgba(0,0,0,0.4);");
        lines.add("}");
        lines.add("");

        lines.add(".modal-background {");
        lines.add("    position: fixed;");
        lines.add("    top: 0;");
        lines.add("    left: 0;");
        lines.add("    width: 100%;");
        lines.add("    height: 100%;");
        lines.add("    background-color: rgba(0,0,0,0.4);");
        lines.add("}");
        lines.add("");

        lines.add(".modal-content {");
        lines.add("    background-color: #fefefe;");
        lines.add("    margin: 15% auto;");
        lines.add("    padding: 20px;");
        lines.add("    border: 1px solid #888;");
        lines.add("    width: 80%;");
        lines.add("    max-width: 600px;");
        lines.add("    border-radius: 4px;");
        lines.add("}");
        lines.add("");

        lines.add(".modal-close {");
        lines.add("    color: #aaa;");
        lines.add("    float: right;");
        lines.add("    font-size: 28px;");
        lines.add("    font-weight: bold;");
        lines.add("    cursor: pointer;");
        lines.add("}");
        lines.add("");

        lines.add(".modal-close:hover,");
        lines.add(".modal-close:focus {");
        lines.add("    color: black;");
        lines.add("}");
        lines.add("");

        // Layout styles
        lines.add(".tile {");
        lines.add("    display: flex;");
        lines.add("    flex-wrap: wrap;");
        lines.add("}");
        lines.add("");

        lines.add(".tile.is-ancestor {");
        lines.add("    margin: 0 -0.75rem;");
        lines.add("}");
        lines.add("");

        lines.add(".tile.is-parent {");
        lines.add("    padding: 0.75rem;");
        lines.add("}");
        lines.add("");

        lines.add(".tile.is-2 {");
        lines.add("    flex: none;");
        lines.add("    width: 16.66667%;");
        lines.add("}");
        lines.add("");

        lines.add(".tile.is-hidden {");
        lines.add("    display: none;");
        lines.add("}");
        lines.add("");

        lines.add(".section {");
        lines.add("    padding: 3rem 0;");
        lines.add("}");
        lines.add("");

        lines.add(".container {");
        lines.add("    max-width: 1200px;");
        lines.add("    margin: 0 auto;");
        lines.add("    padding: 0 1rem;");
        lines.add("}");
        lines.add("");

        lines.add(".columns {");
        lines.add("    display: flex;");
        lines.add("    flex-wrap: wrap;");
        lines.add("}");
        lines.add("");

        lines.add(".one-col {");
        lines.add("    width: 100%;");
        lines.add("}");
        lines.add("");

        // Content styles
        lines.add(".page-header {");
        lines.add("    text-align: center;");
        lines.add("    padding: 2rem 0;");
        lines.add("}");
        lines.add("");

        lines.add(".page-title {");
        lines.add("    font-size: 2.5rem;");
        lines.add("    font-weight: bold;");
        lines.add("    margin-bottom: 1rem;");
        lines.add("}");
        lines.add("");

        lines.add(".page-subtitle {");
        lines.add("    font-size: 1.2rem;");
        lines.add("    color: #666;");
        lines.add("}");
        lines.add("");

        lines.add(".camelia {");
        lines.add("    display: block;");
        lines.add("    margin: 2rem auto;");
        lines.add("    max-width: 300px;");
        lines.add("    height: auto;");
        lines.add("}");
        lines.add("");

        lines.add(".raku-h2 {");
        lines.add("    font-size: 2rem;");
        lines.add("    margin: 2rem 0 1rem 0;");
        lines.add("    color: #333;");
        lines.add("}");
        lines.add("");

        lines.add(".raku-anchor {");
        lines.add("    text-decoration: none;");
        lines.add("    color: #007bff;");
        lines.add("    margin-left: 0.5rem;");
        lines.add("}");
        lines.add("");

        lines.add(".raku-anchor:hover {");
        lines.add("    text-decoration: underline;");
        lines.add("}");
        lines.add("");

        // Footer styles
        lines.add(".footer {");
        lines.add("    background-color: #f8f9fa;");
        lines.add("    padding: 2rem 0;");
        lines.add("    border-top: 1px solid #dee2e6;");
        lines.add("}");
        lines.add("");

        lines.add(".level {");
        lines.add("    display: flex;");
        lines.add("    justify-content: space-between;");
        lines.add("    align-items: center;");
        lines.add("}");
        lines.add("");

        lines.add(".level-left, .level-right {");
        lines.add("    display: flex;");
        lines.add("    align-items: center;");
        lines.add("}");
        lines.add("");

        lines.add(".level-item {");
        lines.add("    margin: 0 1rem;");
        lines.add("}");
        lines.add("");

        // Toggle switches
        lines.add(".chyronToggle, .centreToggle {");
        lines.add("    display: inline-block;");
        lines.add("    position: relative;");
        lines.add("    width: var(--switch-width, 8em);");
        lines.add("    height: 2em;");
        lines.add("    background-color: #ddd;");
        lines.add("    border-radius: 1em;");
        lines.add("    cursor: pointer;");
        lines.add("}");
        lines.add("");

        lines.add(".chyronToggle input, .centreToggle input {");
        lines.add("    opacity: 0;");
        lines.add("    width: 0;");
        lines.add("    height: 0;");
        lines.add("}");
        lines.add("");

        lines.add(".chyronToggle .text, .centreToggle .text {");
        lines.add("    position: absolute;");
        lines.add("    top: 50%;");
        lines.add("    left: 50%;");
        lines.add("    transform: translate(-50%, -50%);");
        lines.add("    font-size: 0.8rem;");
        lines.add("    font-weight: bold;");
        lines.add("    color: #333;");
        lines.add("}");
        lines.add("");

        lines.add(".chyronToggle .on, .chyronToggle .off,");
        lines.add(".centreToggle .on, .centreToggle .off {");
        lines.add("    position: absolute;");
        lines.add("    top: 50%;");
        lines.add("    transform: translateY(-50%);");
        lines.add("    font-size: 0.7rem;");
        lines.add("    color: #666;");
        lines.add("}");
        lines.add("");

        lines.add(".chyronToggle .on, .centreToggle .on {");
        lines.add("    left: 0.5em;");
        lines.add("}");
        lines.add("");

        lines.add(".chyronToggle .off, .centreToggle .off {");
        lines.add("    right: 0.5em;");
        lines.add("}");
        lines.add("");

        // Search styles
        lines.add(".autoComplete_options {");
        lines.add("    position: relative;");
        lines.add("}");
        lines.add("");

        lines.add(".ss-selected {");
        lines.add("    font-weight: bold;");
        lines.add("    color: #007bff;");
        lines.add("}");
        lines.add("");

        lines.add(".options-search-controls {");
        lines.add("    display: flex;");
        lines.add("    flex-direction: column;");
        lines.add("    gap: 1rem;");
        lines.add("}");
        lines.add("");

        // Edit button
        lines.add(".page-edit {");
        lines.add("    position: absolute;");
        lines.add("    top: 1rem;");
        lines.add("    right: 1rem;");
        lines.add("    z-index: 100;");
        lines.add("}");
        lines.add("");

        lines.add(".page-edit-button {");
        lines.add("    background-color: #007bff;");
        lines.add("    color: white;");
        lines.add("    border: none;");
        lines.add("    border-radius: 4px;");
        lines.add("    padding: 0.5rem;");
        lines.add("    cursor: pointer;");
        lines.add("    text-decoration: none;");
        lines.add("    display: inline-block;");
        lines.add("}");
        lines.add("");

        lines.add(".page-edit-button:hover {");
        lines.add("    background-color: #0056b3;");
        lines.add("}");
        lines.add("");

        lines.add(".icon {");
        lines.add("    display: inline-block;");
        lines.add("}");
        lines.add("");

        // Responsive adjustments
        lines.add("@media screen and (max-width: 768px) {");
        lines.add("    .navbar-menu {");
        lines.add("        flex-direction: column;");
        lines.add("    }");
        lines.add("");
        lines.add("    .navbar-start, .navbar-end {");
        lines.add("        flex-direction: column;");
        lines.add("        align-items: flex-start;");
        lines.add("    }");
        lines.add("");
        lines.add("    .tile.is-2 {");
        lines.add("        width: 100%;");
        lines.add("    }");
        lines.add("}");

        return String.join("\n", lines);
    }
}
