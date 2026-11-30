// abstraction-provenance: {"artifact_sha256": "21c70603a03dca7774e65e6c6de408d24d75e6159dc11b0be860be9784b4b4cd", "source_sha256": "95227f9e2ba2e2e41094409499e5b03a4109244c9be8a8c229adb9da8e8d8b95", "target_language": "fsharp"}
// 3d_5bc054.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_5bc054.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module CSS3D

open System
open System.IO
open System.Text

type CSSVariable = {
    Name: string
    LightValue: string
    DarkValue: string
}

type CSSRule = {
    Selector: string
    Properties: Map<string, string>
}

type MediaQuery = {
    Condition: string
    Rules: CSSRule list
}

type StyleSheet = {
    Variables: CSSVariable list
    Rules: CSSRule list
    MediaQueries: MediaQuery list
}

let createVariable name lightValue darkValue = { Name = name; LightValue = lightValue; DarkValue = darkValue }
let createRule selector properties = { Selector = selector; Properties = Map properties }
let createMediaQuery condition rules = { Condition = condition; Rules = rules }

let styleSheet = {
    Variables = [
        createVariable "--bg" "#fbfaf7" "#0f1115"
        createVariable "--panel" "#fff" "#171a21"
        createVariable "--line" "#e6e3dc" "#262b36"
        createVariable "--text" "#16191d" "#f2f4f8"
        createVariable "--muted" "#5f6773" "#9aa3b2"
        createVariable "--ac" "#0f766e" "#0f766e"
        createVariable "--buehne" "#0e1420" "#0e1420"
        createVariable "--buehne-line" "#1d2739" "#1d2739"
    ]
    Rules = [
        createRule ":root" [
            "--bg", "var(--bg)"
            "--panel", "var(--panel)"
            "--line", "var(--line)"
            "--text", "var(--text)"
            "--muted", "var(--muted)"
            "--ac", "var(--ac)"
            "--buehne", "var(--buehne)"
            "--buehne-line", "var(--buehne-line)"
            "color-scheme", "light"
        ]
        createRule "*" [("box-sizing", "border-box")]
        createRule "body" [
            "margin", "0"
            "background", "var(--bg)"
            "color", "var(--text)"
            "font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
        ]
        createRule ".wrap" [
            "max-width", "1240px"
            "margin", "0 auto"
            "padding", "34px 22px 60px"
        ]
        createRule ".technik" [
            "font-size", "12px"
            "font-weight", "700"
            "letter-spacing", ".1em"
            "text-transform", "uppercase"
            "color", "var(--ac)"
            "margin", "0 0 10px"
        ]
        createRule "h1" [
            "font-size", "clamp(30px,5vw,52px)"
            "line-height", "1.05"
            "margin", "0 0 14px"
            "letter-spacing", "-.03em"
        ]
        createRule ".lede" [
            "font-size", "16.5px"
            "color", "var(--muted)"
            "max-width", "62ch"
            "margin", "0 0 26px"
        ]
        createRule ".raster" [
            "display", "grid"
            "grid-template-columns", "minmax(0,1fr) 288px"
            "gap", "18px"
            "align-items", "start"
        ]
        createRule ".buehne" [
            "position", "relative"
            "background", "var(--buehne)"
            "border-radius", "14px"
            "overflow", "hidden"
            "min-height", "520px"
            "aspect-ratio", "16/11"
        ]
        createRule ".buehne canvas" [
            "display", "block"
            "width", "100%"
            "height", "100%"
        ]
        createRule ".knoepfe" [
            "position", "absolute"
            "top", "14px"
            "right", "14px"
            "display", "flex"
            "gap", "8px"
            "z-index", "2"
        ]
        createRule "button" [
            "font", "inherit"
            "font-size", "14px"
            "font-weight", "650"
            "padding", "9px 14px"
            "border-radius", "9px"
            "border", "1px solid var(--line)"
            "background", "var(--panel)"
            "color", "var(--text)"
            "cursor", "pointer"
        ]
        createRule "button:hover" [
            "border-color", "var(--ac)"
        ]
        createRule "button[aria-pressed=\"true\"]" [
            "background", "var(--ac)"
            "border-color", "var(--ac)"
            "color", "#fff"
        ]
        createRule ".karte" [
            "background", "var(--panel)"
            "border", "1px solid var(--line)"
            "border-radius", "14px"
            "padding", "20px"
        ]
        createRule ".karte h2" [
            "font-size", "11px"
            "font-weight", "700"
            "letter-spacing", ".09em"
            "text-transform", "uppercase"
            "color", "var(--muted)"
            "margin", "0 0 12px"
        ]
        createRule ".karte h3" [
            "font-size", "23px"
            "margin", "0 0 4px"
            "letter-spacing", "-.02em"
        ]
        createRule ".karte .sub" [
            "color", "var(--muted)"
            "margin", "0 0 18px"
            "font-size", "14.5px"
        ]
        createRule ".feld" [
            "border-top", "1px solid var(--line)"
            "padding", "12px 0 0"
            "margin", "0 0 12px"
        ]
        createRule ".feld dt" [
            "font-size", "11px"
            "font-weight", "700"
            "letter-spacing", ".08em"
            "text-transform", "uppercase"
            "color", "var(--muted)"
            "margin", "0 0 3px"
        ]
        createRule ".feld dd" [
            "margin", "0"
            "font-weight", "650"
        ]
        createRule ".blaettern" [
            "display", "flex"
            "gap", "8px"
            "margin-top", "16px"
        ]
        createRule ".blaettern button" [
            "flex", "1"
            "text-align", "center"
            "line-height", "1.25"
            "padding", "11px 8px"
        ]
        createRule ".legende" [
            "display", "flex"
            "gap", "22px"
            "flex-wrap", "wrap"
            "margin", "16px 0 0"
            "font-size", "13.5px"
            "color", "var(--muted)"
        ]
        createRule ".legende span" [
            "display", "inline-flex"
            "align-items", "center"
            "gap", "9px"
        ]
        createRule ".strich" [
            "width", "30px"
            "height", "0"
            "border-top-width", "3px"
            "border-top-style", "solid"
            "display", "inline-block"
        ]
        createRule ".fuss" [
            "margin", "14px 0 0"
            "font-size", "13px"
            "color", "var(--muted)"
            "max-width", "80ch"
        ]
        createRule ".fehler" [
            "padding", "40px"
            "text-align", "center"
            "color", "var(--muted)"
        ]
        createRule "a" [("color", "var(--ac)")]
    ]
    MediaQueries = [
        { Condition = "(prefers-color-scheme: dark)"; Rules = [createRule ":root" ["--bg", "#0f1115"; "--panel", "#171a21"; "--line", "#262b36"; "--text", "#f2f4f8"; "--muted", "#9aa3b2"; "color-scheme", "dark"]] }
        { Condition = "(max-width:880px)"; Rules = [createRule ".raster" ["grid-template-columns", "1fr"]] }
    ]
}

let formatProperties (properties: Map<string, string>) =
    properties
    |> Map.toList
    |> List.map (fun (key, value) -> $"  {key}: {value};")
    |> String.concat "\n"

let formatRule (rule: CSSRule) =
    $"{rule.Selector}{{\n{formatProperties rule.Properties}\n}}"

let formatMediaQuery (media: MediaQuery) =
    let rules = media.Rules |> List.map formatRule |> String.concat "\n"
    $"@media {media.Condition}{{\n{rules}\n}}"

let generateCSS (stylesheet: StyleSheet) =
    let header = "/* abstraction-provenance: {\"artifact_sha256\": \"806a7f648acc5639f9e94bb0b8f19f97f1b94965abcc01a4c7381ea591616f48\", \"source_sha256\": \"5bc0543222393c29f2fc00ec7f76c45b3a68ffa6cf0bb3850c18dd51a0a99b13\", \"target_language\": \"css\"} */\n/* 3d.html — portiert nach css */\n/* Quelle: html, Projects@tagesstatus-live-public:public/3d.html */\n/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n"
    
    let rootVars = stylesheet.Rules |> List.find (fun r -> r.Selector = ":root")
    let otherRules = stylesheet.Rules |> List.filter (fun r -> r.Selector <> ":root")
    
    let formattedRoot = formatRule rootVars
    let formattedRules = otherRules |> List.map formatRule |> String.concat "\n\n"
    let formattedMediaQueries = stylesheet.MediaQueries |> List.map formatMediaQuery |> String.concat "\n\n"
    
    $"{header}{formattedRoot}\n\n{formattedRules}\n\n{formattedMediaQueries}"

let writeToFile filename =
    let cssContent = generateCSS styleSheet
    File.WriteAllText(filename, cssContent, Encoding.UTF8)

[<EntryPoint>]
let main argv =
    let filename = if argv.Length > 0 then argv.[0] else "output.css"
    writeToFile filename
    printfn $"CSS file written to {filename}"
    0
