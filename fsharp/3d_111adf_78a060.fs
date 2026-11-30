// abstraction-provenance: {"artifact_sha256": "e58bc7843d3e15ab28d011f930351b24193c209b6d7302a26d548626cbbe89b9", "source_sha256": "78a0609ef754dbf7d5febd3f84528c99312484c2849efc2a8b8f79ee4a5792e3", "target_language": "fsharp"}
// 3d_111adf.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_111adf.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

type CssVariable = { Name: string; Value: string }
type CssRule = { Selector: string; Properties: (string * string) list }
type MediaQuery = { Condition: string; Rules: CssRule list }

type CssDocument = {
    Variables: CssVariable list
    Rules: CssRule list
    MediaQueries: MediaQuery list
}

let createCssVariable name value = { Name = name; Value = value }
let createCssRule selector properties = { Selector = selector; Properties = properties }
let createMediaQuery condition rules = { Condition = condition; Rules = rules }

let cssDocument = {
    Variables = [
        createCssVariable "--bg" "#fbfaf7"
        createCssVariable "--panel" "#fff"
        createCssVariable "--line" "#e6e3dc"
        createCssVariable "--text" "#16191d"
        createCssVariable "--muted" "#5f6773"
        createCssVariable "--ac" "#2481cc"
        createCssVariable "--buehne" "#0e1420"
        createCssVariable "--buehne-line" "#1d2739"
    ]
    Rules = [
        createCssRule ":root" [
            ("color-scheme", "light")
        ]
        createCssRule "*" [
            ("box-sizing", "border-box")
        ]
        createCssRule "body" [
            ("margin", "0")
            ("background", "var(--bg)")
            ("color", "var(--text)")
            ("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
        ]
        createCssRule ".wrap" [
            ("max-width", "1240px")
            ("margin", "0 auto")
            ("padding", "34px 22px 60px")
        ]
        createCssRule ".technik" [
            ("font-size", "12px")
            ("font-weight", "700")
            ("letter-spacing", ".1em")
            ("text-transform", "uppercase")
            ("color", "var(--ac)")
            ("margin", "0 0 10px")
        ]
        createCssRule "h1" [
            ("font-size", "clamp(30px,5vw,52px)")
            ("line-height", "1.05")
            ("margin", "0 0 14px")
            ("letter-spacing", "-.03em")
        ]
        createCssRule ".lede" [
            ("font-size", "16.5px")
            ("color", "var(--muted)")
            ("max-width", "62ch")
            ("margin", "0 0 26px")
        ]
        createCssRule ".raster" [
            ("display", "grid")
            ("grid-template-columns", "minmax(0,1fr) 288px")
            ("gap", "18px")
            ("align-items", "start")
        ]
        createCssRule ".buehne" [
            ("position", "relative")
            ("background", "var(--buehne)")
            ("border-radius", "14px")
            ("overflow", "hidden")
            ("min-height", "520px")
            ("aspect-ratio", "16/11")
        ]
        createCssRule ".buehne canvas" [
            ("display", "block")
            ("width", "100%")
            ("height", "100%")
        ]
        createCssRule ".knoepfe" [
            ("position", "absolute")
            ("top", "14px")
            ("right", "14px")
            ("display", "flex")
            ("gap", "8px")
            ("z-index", "2")
        ]
        createCssRule "button" [
            ("font", "inherit")
            ("font-size", "14px")
            ("font-weight", "650")
            ("padding", "9px 14px")
            ("border-radius", "9px")
            ("border", "1px solid var(--line)")
            ("background", "var(--panel)")
            ("color", "var(--text)")
            ("cursor", "pointer")
        ]
        createCssRule "button:hover" [
            ("border-color", "var(--ac)")
        ]
        createCssRule "button[aria-pressed=\"true\"]" [
            ("background", "var(--ac)")
            ("border-color", "var(--ac)")
            ("color", "#fff")
        ]
        createCssRule ".karte" [
            ("background", "var(--panel)")
            ("border", "1px solid var(--line)")
            ("border-radius", "14px")
            ("padding", "20px")
        ]
        createCssRule ".karte h2" [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".09em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 12px")
        ]
        createCssRule ".karte h3" [
            ("font-size", "23px")
            ("margin", "0 0 4px")
            ("letter-spacing", "-.02em")
        ]
        createCssRule ".karte .sub" [
            ("color", "var(--muted)")
            ("margin", "0 0 18px")
            ("font-size", "14.5px")
        ]
        createCssRule ".feld" [
            ("border-top", "1px solid var(--line)")
            ("padding", "12px 0 0")
            ("margin", "0 0 12px")
        ]
        createCssRule ".feld dt" [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".08em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 3px")
        ]
        createCssRule ".feld dd" [
            ("margin", "0")
            ("font-weight", "650")
        ]
        createCssRule ".blaettern" [
            ("display", "flex")
            ("gap", "8px")
            ("margin-top", "16px")
        ]
        createCssRule ".blaettern button" [
            ("flex", "1")
            ("text-align", "center")
            ("line-height", "1.25")
            ("padding", "11px 8px")
        ]
        createCssRule ".legende" [
            ("display", "flex")
            ("gap", "22px")
            ("flex-wrap", "wrap")
            ("margin", "16px 0 0")
            ("font-size", "13.5px")
            ("color", "var(--muted)")
        ]
        createCssRule ".legende span" [
            ("display", "inline-flex")
            ("align-items", "center")
            ("gap", "9px")
        ]
        createCssRule ".strich" [
            ("width", "30px")
            ("height", "0")
            ("border-top-width", "3px")
            ("border-top-style", "solid")
            ("display", "inline-block")
        ]
        createCssRule ".fuss" [
            ("margin", "14px 0 0")
            ("font-size", "13px")
            ("color", "var(--muted)")
            ("max-width", "80ch")
        ]
        createCssRule ".fehler" [
            ("padding", "40px")
            ("text-align", "center")
            ("color", "var(--muted)")
        ]
        createCssRule "a" [
            ("color", "var(--ac)")
        ]
    ]
    MediaQueries = [
        createMediaQuery "(prefers-color-scheme: dark)" [
            createCssRule ":root" [
                ("--bg", "#0f1115")
                ("--panel", "#171a21")
                ("--line", "#262b36")
                ("--text", "#f2f4f8")
                ("--muted", "#9aa3b2")
                ("color-scheme", "dark")
            ]
        ]
        createMediaQuery "(max-width:880px)" [
            createCssRule ".raster" [
                ("grid-template-columns", "1fr")
            ]
        ]
    ]
}

let formatCssVariables (variables: CssVariable list) =
    let sb = StringBuilder()
    sb.AppendLine(":root{") |> ignore
    for variable in variables do
        sb.AppendFormat("  {0}:{1};", variable.Name, variable.Value) |> ignore
        sb.AppendLine() |> ignore
    sb.Append("}") |> ignore
    sb.ToString()

let formatCssRule (rule: CssRule) =
    let sb = StringBuilder()
    sb.Append(rule.Selector).Append("{") |> ignore
    for (property, value) in rule.Properties do
        sb.AppendFormat("{0}:{1};", property, value) |> ignore
    sb.Append("}") |> ignore
    sb.ToString()

let formatMediaQuery (mediaQuery: MediaQuery) =
    let sb = StringBuilder()
    sb.AppendFormat("@media {0}{{ ", mediaQuery.Condition) |> ignore
    for rule in mediaQuery.Rules do
        sb.Append(formatCssRule rule) |> ignore
    sb.Append(" }") |> ignore
    sb.ToString()

let generateCss (document: CssDocument) =
    let sb = StringBuilder()
    
    // Add comments
    sb.AppendLine("/* abstraction-provenance: {\"artifact_sha256\": \"2f3de4b836bb7acbce554cafb1872078b7cb29aafb1f6de9aa7764a02f9a2cdd\", \"source_sha256\": \"111adf6b9c65ce31302bda7f1c9a87ea50cbd03c92f40bbe5efb205927786223\", \"target_language\": \"css\"} */") |> ignore
    sb.AppendLine("/* 3d.html — portiert nach css */") |> ignore
    sb.AppendLine("/* Quelle: html, Projects@Weather-Check:public/3d.html */") |> ignore
    sb.AppendLine("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */") |> ignore
    sb.AppendLine() |> ignore
    
    // Add root variables
    sb.AppendLine(formatCssVariables document.Variables) |> ignore
    sb.AppendLine() |> ignore
    
    // Add regular rules
    for rule in document.Rules do
        sb.AppendLine(formatCssRule rule) |> ignore
    
    // Add media queries
    for mediaQuery in document.MediaQueries do
        sb.AppendLine(formatMediaQuery mediaQuery) |> ignore
    
    sb.ToString()

let writeCssToFile filename =
    let cssContent = generateCss cssDocument
    File.WriteAllText(filename, cssContent)
    printfn "CSS file written to %s" filename

// Main execution
match Array.tryItem 0 Environment.GetCommandLineArgs() with
| Some filename -> writeCssToFile filename
| None -> 
    printfn "Usage: program <output-filename>"
    printfn "Writing to default file '3d_111adf.css'"
    writeCssToFile "3d_111adf.css"
