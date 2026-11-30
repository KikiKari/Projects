// abstraction-provenance: {"artifact_sha256": "9b48e48f5fe4c48cc163673db082155b62e09b9fb41bb9247c7c9f73acc9a68d", "source_sha256": "c68034c85ce14f18292f1162828a6ecd1766818c4fcd0a7a0db8737a45528f27", "target_language": "fsharp"}
// 3d_5ebda0.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_5ebda0.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

type ColorScheme = Light | Dark

type CssVariable = {
    Name: string
    LightValue: string
    DarkValue: string
}

type CssRule = {
    Selector: string
    Properties: Map<string, string>
}

type MediaQuery = {
    Condition: string
    Rules: CssRule list
}

type StyleSheet = {
    Variables: CssVariable list
    Rules: CssRule list
    MediaQueries: MediaQuery list
}

let createVariables () = [
    { Name = "--bg"; LightValue = "#fbfaf7"; DarkValue = "#0f1115" }
    { Name = "--panel"; LightValue = "#fff"; DarkValue = "#171a21" }
    { Name = "--line"; LightValue = "#e6e3dc"; DarkValue = "#262b36" }
    { Name = "--text"; LightValue = "#16191d"; DarkValue = "#f2f4f8" }
    { Name = "--muted"; LightValue = "#5f6773"; DarkValue = "#9aa3b2" }
    { Name = "--ac"; LightValue = "#6d5bd0"; DarkValue = "#6d5bd0" }
    { Name = "--buehne"; LightValue = "#0e1420"; DarkValue = "#0e1420" }
    { Name = "--buehne-line"; LightValue = "#1d2739"; DarkValue = "#1d2739" }
]

let createRules (variables: CssVariable list) = [
    { Selector = ":root"
      Properties = 
        Map [
            yield ("color-scheme", "light")
            for v in variables -> (v.Name, v.LightValue)
        ] }
    
    { Selector = "*"
      Properties = Map [("box-sizing", "border-box")] }
    
    { Selector = "body"
      Properties = 
        Map [ 
            ("margin", "0")
            ("background", "var(--bg)")
            ("color", "var(--text)")
            ("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
        ] }
    
    { Selector = ".wrap"
      Properties = 
        Map [
            ("max-width", "1240px")
            ("margin", "0 auto")
            ("padding", "34px 22px 60px")
        ] }
    
    { Selector = ".technik"
      Properties = 
        Map [
            ("font-size", "12px")
            ("font-weight", "700")
            ("letter-spacing", ".1em")
            ("text-transform", "uppercase")
            ("color", "var(--ac)")
            ("margin", "0 0 10px")
        ] }
    
    { Selector = "h1"
      Properties = 
        Map [
            ("font-size", "clamp(30px,5vw,52px)")
            ("line-height", "1.05")
            ("margin", "0 0 14px")
            ("letter-spacing", "-.03em")
        ] }
    
    { Selector = ".lede"
      Properties = 
        Map [
            ("font-size", "16.5px")
            ("color", "var(--muted)")
            ("max-width", "62ch")
            ("margin", "0 0 26px")
        ] }
    
    { Selector = ".raster"
      Properties = 
        Map [
            ("display", "grid")
            ("grid-template-columns", "minmax(0,1fr) 288px")
            ("gap", "18px")
            ("align-items", "start")
        ] }
    
    { Selector = ".buehne"
      Properties = 
        Map [
            ("position", "relative")
            ("background", "var(--buehne)")
            ("border-radius", "14px")
            ("overflow", "hidden")
            ("min-height", "520px")
            ("aspect-ratio", "16/11")
        ] }
    
    { Selector = ".buehne canvas"
      Properties = 
        Map [
            ("display", "block")
            ("width", "100%")
            ("height", "100%")
        ] }
    
    { Selector = ".knoepfe"
      Properties = 
        Map [
            ("position", "absolute")
            ("top", "14px")
            ("right", "14px")
            ("display", "flex")
            ("gap", "8px")
            ("z-index", "2")
        ] }
    
    { Selector = "button"
      Properties = 
        Map [
            ("font", "inherit")
            ("font-size", "14px")
            ("font-weight", "650")
            ("padding", "9px 14px")
            ("border-radius", "9px")
            ("border", "1px solid var(--line)")
            ("background", "var(--panel)")
            ("color", "var(--text)")
            ("cursor", "pointer")
        ] }
    
    { Selector = "button:hover"
      Properties = 
        Map [
            ("border-color", "var(--ac)")
        ] }
    
    { Selector = "button[aria-pressed=\"true\"]"
      Properties = 
        Map [
            ("background", "var(--ac)")
            ("border-color", "var(--ac)")
            ("color", "#fff")
        ] }
    
    { Selector = ".karte"
      Properties = 
        Map [
            ("background", "var(--panel)")
            ("border", "1px solid var(--line)")
            ("border-radius", "14px")
            ("padding", "20px")
        ] }
    
    { Selector = ".karte h2"
      Properties = 
        Map [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".09em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 12px")
        ] }
    
    { Selector = ".karte h3"
      Properties = 
        Map [
            ("font-size", "23px")
            ("margin", "0 0 4px")
            ("letter-spacing", "-.02em")
        ] }
    
    { Selector = ".karte .sub"
      Properties = 
        Map [
            ("color", "var(--muted)")
            ("margin", "0 0 18px")
            ("font-size", "14.5px")
        ] }
    
    { Selector = ".feld"
      Properties = 
        Map [
            ("border-top", "1px solid var(--line)")
            ("padding", "12px 0 0")
            ("margin", "0 0 12px")
        ] }
    
    { Selector = ".feld dt"
      Properties = 
        Map [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".08em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 3px")
        ] }
    
    { Selector = ".feld dd"
      Properties = 
        Map [
            ("margin", "0")
            ("font-weight", "650")
        ] }
    
    { Selector = ".blaettern"
      Properties = 
        Map [
            ("display", "flex")
            ("gap", "8px")
            ("margin-top", "16px")
        ] }
    
    { Selector = ".blaettern button"
      Properties = 
        Map [
            ("flex", "1")
            ("text-align", "center")
            ("line-height", "1.25")
            ("padding", "11px 8px")
        ] }
    
    { Selector = ".legende"
      Properties = 
        Map [
            ("display", "flex")
            ("gap", "22px")
            ("flex-wrap", "wrap")
            ("margin", "16px 0 0")
            ("font-size", "13.5px")
            ("color", "var(--muted)")
        ] }
    
    { Selector = ".legende span"
      Properties = 
        Map [
            ("display", "inline-flex")
            ("align-items", "center")
            ("gap", "9px")
        ] }
    
    { Selector = ".strich"
      Properties = 
        Map [
            ("width", "30px")
            ("height", "0")
            ("border-top-width", "3px")
            ("border-top-style", "solid")
            ("display", "inline-block")
        ] }
    
    { Selector = ".fuss"
      Properties = 
        Map [
            ("margin", "14px 0 0")
            ("font-size", "13px")
            ("color", "var(--muted)")
            ("max-width", "80ch")
        ] }
    
    { Selector = ".fehler"
      Properties = 
        Map [
            ("padding", "40px")
            ("text-align", "center")
            ("color", "var(--muted)")
        ] }
    
    { Selector = "a"
      Properties = 
        Map [
            ("color", "var(--ac)")
        ] }
]

let createMediaQueries () = [
    { Condition = "(prefers-color-scheme: dark)"
      Rules = [
        { Selector = ":root"
          Properties = 
            Map [
                ("--bg", "#0f1115")
                ("--panel", "#171a21")
                ("--line", "#262b36")
                ("--text", "#f2f4f8")
                ("--muted", "#9aa3b2")
                ("color-scheme", "dark") ] }
      ] }
      
    { Condition = "(max-width:880px)"
      Rules = [
        { Selector = ".raster"
          Properties = 
            Map [
                ("grid-template-columns", "1fr")
            ] }
      ] }
]

let formatCssProperty (key: string) (value: string) =
    $"  {key}: {value};"

let formatCssRule (rule: CssRule) =
    let properties = 
        rule.Properties
        |> Map.toList
        |> List.map (fun (k, v) -> formatCssProperty k v)
        |> String.concat "\n"
    
    $"{rule.Selector} {{\n{properties}\n}}"

let formatMediaQuery (mediaQuery: MediaQuery) =
    let rules = 
        mediaQuery.Rules
        |> List.map formatCssRule
        |> String.concat "\n\n"
    
    $"@media {mediaQuery.Condition} {{\n{rules}\n}}"

let generateCss (styleSheet: StyleSheet) =
    let header = 
        "/* abstraction-provenance: {\"artifact_sha256\": \"b3690f4550f653ea3353aa8abe80e84390f2317f17e4c79709bb6f130450ae5f\", \"source_sha256\": \"5ebda0c91861b9d8d2ae99f5398be5d1575d3455820afa453f98b6f6cb14312f\", \"target_language\": \"css\"} */\n/* 3d.html — portiert nach css */\n/* Quelle: html, Projects@Program-Derivation:public/3d.html */\n/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n"
    
    let rootRules = styleSheet.Rules |> List.map formatCssRule |> String.concat "\n\n"
    let mediaQuerySections = styleSheet.MediaQueries |> List.map formatMediaQuery |> String.concat "\n\n"
    
    $"{header}{rootRules}\n\n{mediaQuerySections}"

let createStyleSheet () = {
    Variables = createVariables()
    Rules = createRules (createVariables())
    MediaQueries = createMediaQueries()
}

let writeCssToFile (filePath: string) =
    let styleSheet = createStyleSheet()
    let cssContent = generateCss styleSheet
    File.WriteAllText(filePath, cssContent)

[<EntryPoint>]
let main args =
    let filePath = 
        if args.Length > 0 then args.[0]
        else "3d_5ebda0.css"
    
    writeCssToFile filePath
    printfn $"CSS file written to {filePath}"
    0
