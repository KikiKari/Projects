// abstraction-provenance: {"artifact_sha256": "ce772e7cbca44b8a3ab6830e4d33de69b03ba763cc51b8afaf454ced01c0bb03", "source_sha256": "77f32f8d00a7c0f8387135a3233e4f5f03342f3470c47ea503d8081f71b8c9fd", "target_language": "fsharp"}
// 3d.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

// 3d.fsx - Portierung von 3d.css nach F#
// Erzeugt CSS-Inhalt programmatisch und schreibt ihn in eine Datei

open System
open System.IO

type CssRule = {
    Selector: string
    Properties: Map<string, string>
}

type MediaQuery = {
    Condition: string
    Rules: CssRule list
}

type Stylesheet = {
    RootRules: CssRule list
    MediaQueries: MediaQuery list
}

let createCssRule selector properties =
    { Selector = selector; Properties = Map.ofList properties }

let createMediaQuery condition rules =
    { Condition = condition; Rules = rules }

let stylesheet = {
    RootRules = [
        createCssRule ":root" [
            "--bg", "#fbfaf7"
            "--panel", "#fff"
            "--line", "#e6e3dc"
            "--text", "#16191d"
            "--muted", "#5f6773"
            "--ac", "#6d5bd0"
            "--buehne", "#0e1420"
            "--buehne-line", "#1d2739"
            "color-scheme", "light"
        ]
        createCssRule "*" [("box-sizing", "border-box")]
        createCssRule "body" [
            "margin", "0"
            "background", "var(--bg)"
            "color", "var(--text)"
            "font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
        ]
        createCssRule ".wrap" [
            "max-width", "1240px"
            "margin", "0 auto"
            "padding", "34px 22px 60px"
        ]
        createCssRule ".technik" [
            "font-size", "12px"
            "font-weight", "700"
            "letter-spacing", ".1em"
            "text-transform", "uppercase"
            "color", "var(--ac)"
            "margin", "0 0 10px"
        ]
        createCssRule "h1" [
            "font-size", "clamp(30px,5vw,52px)"
            "line-height", "1.05"
            "margin", "0 0 14px"
            "letter-spacing", "-.03em"
        ]
        createCssRule ".lede" [
            "font-size", "16.5px"
            "color", "var(--muted)"
            "max-width", "62ch"
            "margin", "0 0 26px"
        ]
        createCssRule ".raster" [
            "display", "grid"
            "grid-template-columns", "minmax(0,1fr) 288px"
            "gap", "18px"
            "align-items", "start"
        ]
        createCssRule ".buehne" [
            "position", "relative"
            "background", "var(--buehne)"
            "border-radius", "14px"
            "overflow", "hidden"
            "min-height", "520px"
            "aspect-ratio", "16/11"
        ]
        createCssRule ".buehne canvas" [
            "display", "block"
            "width", "100%"
            "height", "100%"
        ]
        createCssRule ".knoepfe" [
            "position", "absolute"
            "top", "14px"
            "right", "14px"
            "display", "flex"
            "gap", "8px"
            "z-index", "2"
        ]
        createCssRule "button" [
            "font", "inherit"
            "font-size", "14px"
            "font-weight", "600"
            "padding", "9px 14px"
            "border-radius", "9px"
            "border", "1px solid var(--line)"
            "background", "var(--panel)"
            "color", "var(--text)"
            "cursor", "pointer"
        ]
        createCssRule "button:hover" [
            "border-color", "var(--ac)"
        ]
        createCssRule "button[aria-pressed=\"true\"]" [
            "background", "var(--ac)"
            "border-color", "var(--ac)"
            "color", "#fff"
        ]
        createCssRule ".karte" [
            "background", "var(--panel)"
            "border", "1px solid var(--line)"
            "border-radius", "14px"
            "padding", "20px"
        ]
        createCssRule ".karte h2" [
            "font-size", "11px"
            "font-weight", "700"
            "letter-spacing", ".09em"
            "text-transform", "uppercase"
            "color", "var(--muted)"
            "margin", "0 0 12px"
        ]
        createCssRule ".karte h3" [
            "font-size", "23px"
            "margin", "0 0 4px"
            "letter-spacing", "-.02em"
        ]
        createCssRule ".karte .sub" [
            "color", "var(--muted)"
            "margin", "0 0 18px"
            "font-size", "14.5px"
        ]
        createCssRule ".feld" [
            "border-top", "1px solid var(--line)"
            "padding", "12px 0 0"
            "margin", "0 0 12px"
        ]
        createCssRule ".feld dt" [
            "font-size", "11px"
            "font-weight", "700"
            "letter-spacing", ".08em"
            "text-transform", "uppercase"
            "color", "var(--muted)"
            "margin", "0 0 3px"
        ]
        createCssRule ".feld dd" [
            "margin", "0"
            "font-weight", "600"
        ]
        createCssRule ".blaettern" [
            "display", "flex"
            "gap", "8px"
            "margin-top", "16px"
        ]
        createCssRule ".blaettern button" [
            "flex", "1"
            "text-align", "center"
            "line-height", "1.25"
            "padding", "11px 8px"
        ]
        createCssRule ".legende" [
            "display", "flex"
            "gap", "22px"
            "flex-wrap", "wrap"
            "margin", "16px 0 0"
            "font-size", "13.5px"
            "color", "var(--muted)"
        ]
        createCssRule ".legende span" [
            "display", "inline-flex"
            "align-items", "center"
            "gap", "9px"
        ]
        createCssRule ".strich" [
            "width", "30px"
            "height", "0"
            "border-top-width", "3px"
            "border-top-style", "solid"
            "display", "inline-block"
        ]
        createCssRule ".fuss" [
            "margin", "14px 0 0"
            "font-size", "13px"
            "color", "var(--muted)"
            "max-width", "80ch"
        ]
        createCssRule ".fehler" [
            "padding", "40px"
            "text-align", "center"
            "color", "var(--muted)"
        ]
        createCssRule "a" [("color", "var(--ac)")]
    ]
    MediaQueries = [
        createMediaQuery "(prefers-color-scheme: dark)" [
            createCssRule ":root" [
                "--bg", "#0f1115"
                "--panel", "#171a21"
                "--line", "#262b36"
                "--text", "#f2f4f8"
                "--muted", "#9aa3b2"
                "color-scheme", "dark"
            ]
        ]
        createMediaQuery "(max-width:880px)" [
            createCssRule ".raster" [("grid-template-columns", "1fr")]
        ]
    ]
}

let formatCssRule (rule: CssRule) =
    let props = rule.Properties |> Map.toList |> List.map (fun (k, v) -> $"  {k}: {v};") |> String.concat "\n"
    $"{rule.Selector} {{\n{props}\n}}"

let formatMediaQuery (mq: MediaQuery) =
    let rules = mq.Rules |> List.map formatCssRule |> String.concat "\n\n"
    $"@media {mq.Condition} {{\n{rules}\n}}"

let generateCss (sheet: Stylesheet) =
    let rootRules = sheet.RootRules |> List.map formatCssRule |> String.concat "\n\n"
    let mediaQueries = sheet.MediaQueries |> List.map formatMediaQuery |> String.concat "\n\n"
    
    let header = 
        "/* abstraction-provenance: {\"artifact_sha256\": \"b19f0892bbfb0737bd3f85b00419d84851499531edc000a1d931d93703697507\", \"source_sha256\": \"1af3533731f49a592a9bf1403bd2219e023d0d8fc974ae8ed0223565071239ed\", \"target_language\": \"css\"} */\n" +
        "/* 3d.html — portiert nach css */\n" +
        "/* Quelle: html, Projects@MCP-Server-Monitor:public/3d.html */\n" +
        "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n"
    
    $"{header}{rootRules}\n\n{mediaQueries}"

let writeCssToFile filename =
    let cssContent = generateCss stylesheet
    File.WriteAllText(filename, cssContent)
    printfn "CSS file written to %s" filename

// Hauptausführung - liest den Dateinamen aus dem Kommandozeilenargument
match fsi.CommandLineArgs with
| [| _; filename |] -> writeCssToFile filename
| _ -> 
    eprintfn "Usage: dotnet fsi 3d.fsx <output-file>"
    Environment.Exit 1
