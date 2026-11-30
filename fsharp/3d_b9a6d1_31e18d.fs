// abstraction-provenance: {"artifact_sha256": "d2ccfe072a286abb3e928ba3d9f92b33699ce3cba1ebd8ccbbf434f7986cc12d", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "fsharp"}
// 3d_b9a6d1.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module Style3D

open System
open System.IO
open System.Text

type ColorScheme = Light | Dark

type Variables = {
    bg: string
    panel: string
    line: string
    text: string
    muted: string
    ac: string
    buehne: string
    buehneLine: string
    colorScheme: ColorScheme
}

type Rule = {
    Selector: string
    Properties: Map<string, string>
}

type MediaQuery = {
    Condition: string
    Rules: Rule list
}

type StyleSheet = {
    RootRules: Rule list
    MediaQueries: MediaQuery list
    RegularRules: Rule list
}

let createVariables (scheme: ColorScheme) =
    match scheme with
    | Light -> {
        bg = "#fbfaf7"
        panel = "#fff"
        line = "#e6e3dc"
        text = "#16191d"
        muted = "#5f6773"
        ac = "#f5654a"
        buehne = "#0e1420"
        buehneLine = "#1d2739"
        colorScheme = Light
      }
    | Dark -> {
        bg = "#0f1115"
        panel = "#171a21"
        line = "#262b36"
        text = "#f2f4f8"
        muted = "#9aa3b2"
        ac = "#f5654a"
        buehne = "#0f1115"
        buehneLine = "#262b36"
        colorScheme = Dark
      }

let cssVariable (name: string) (value: string) =
    $"--{name}: {value}"

let rule selector properties =
    { Selector = selector; Properties = Map properties }

let mediaQuery condition rules =
    { Condition = condition; Rules = rules }

let property (name: string) (value: string) = (name, value)

let renderRule (rule: Rule) =
    let sb = StringBuilder()
    sb.AppendLine($"{rule.Selector}{{") |> ignore
    for KeyValue(key, value) in rule.Properties do
        sb.AppendLine($"  {key}: {value};") |> ignore
    sb.Append("}") |> ignore
    sb.ToString()

let renderMediaQuery (mq: MediaQuery) =
    let sb = StringBuilder()
    sb.AppendLine($"@media ({mq.Condition}){{") |> ignore
    for r in mq.Rules do
        sb.AppendLine(renderRule r) |> ignore
    sb.Append("}") |> ignore
    sb.ToString()

let renderStyleSheet (sheet: StyleSheet) =
    let sb = StringBuilder()
    
    // Render root rules first
    for r in sheet.RootRules do
        sb.AppendLine(renderRule r) |> ignore
    
    sb.AppendLine() |> ignore
    
    // Render media queries
    for mq in sheet.MediaQueries do
        sb.AppendLine(renderMediaQuery mq) |> ignore
    
    sb.AppendLine() |> ignore
    
    // Render regular rules
    for r in sheet.RegularRules do
        sb.AppendLine(renderRule r) |> ignore
    
    sb.ToString()

let createStyleSheet (vars: Variables) =
    let rootVars = [
        cssVariable "bg" vars.bg
        cssVariable "panel" vars.panel
        cssVariable "line" vars.line
        cssVariable "text" vars.text
        cssVariable "muted" vars.muted
        cssVariable "ac" vars.ac
        cssVariable "buehne" vars.buehne
        cssVariable "buehne-line" vars.buehneLine
        property "color-scheme" (match vars.colorScheme with | Light -> "light" | Dark -> "dark")
    ]
    
    {
        RootRules = [
            rule ":root" rootVars
        ]
        
        MediaQueries = [
            mediaQuery "prefers-color-scheme: dark" [
                rule ":root" [
                    cssVariable "bg" "#0f1115"
                    cssVariable "panel" "#171a21"
                    cssVariable "line" "#262b36"
                    cssVariable "text" "#f2f4f8"
                    cssVariable "muted" "#9aa3b2"
                    cssVariable "ac" "#f5654a"
                    cssVariable "buehne" "#0f1115"
                    cssVariable "buehne-line" "#262b36"
                    property "color-scheme" "dark"
                ]
            ]
        ]
        
        RegularRules = [
            rule "*" [
                property "box-sizing" "border-box"
            ]
            
            rule "body" [
                property "margin" "0"
                property "background" "var(--bg)"
                property "color" "var(--text)"
                property "font" "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
            ]
            
            rule ".wrap" [
                property "max-width" "1240px"
                property "margin" "0 auto"
                property "padding" "34px 22px 60px"
            ]
            
            rule ".technik" [
                property "font-size" "12px"
                property "font-weight" "700"
                property "letter-spacing" ".1em"
                property "text-transform" "uppercase"
                property "color" "var(--ac)"
                property "margin" "0 0 10px"
            ]
            
            rule "h1" [
                property "font-size" "clamp(30px,5vw,52px)"
                property "line-height" "1.05"
                property "margin" "0 0 14px"
                property "letter-spacing" "-.03em"
            ]
            
            rule ".lede" [
                property "font-size" "16.5px"
                property "color" "var(--muted)"
                property "max-width" "62ch"
                property "margin" "0 0 26px"
            ]
            
            rule ".raster" [
                property "display" "grid"
                property "grid-template-columns" "minmax(0,1fr) 288px"
                property "gap" "18px"
                property "align-items" "start"
            ]
            
            mediaQuery "max-width:880px" [
                rule ".raster" [
                    property "grid-template-columns" "1fr"
                ]
            ]
            
            rule ".buehne" [
                property "position" "relative"
                property "background" "var(--buehne)"
                property "border-radius" "14px"
                property "overflow" "hidden"
                property "min-height" "520px"
                property "aspect-ratio" "16/11"
            ]
            
            rule ".buehne canvas" [
                property "display" "block"
                property "width" "100%"
                property "height" "100%"
            ]
            
            rule ".knoepfe" [
                property "position" "absolute"
                property "top" "14px"
                property "right" "14px"
                property "display" "flex"
                property "gap" "8px"
                property "z-index" "2"
            ]
            
            rule "button" [
                property "font" "inherit"
                property "font-size" "14px"
                property "font-weight" "650"
                property "padding" "9px 14px"
                property "border-radius" "9px"
                property "border" "1px solid var(--line)"
                property "background" "var(--panel)"
                property "color" "var(--text)"
                property "cursor" "pointer"
            ]
            
            rule "button:hover" [
                property "border-color" "var(--ac)"
            ]
            
            rule "button[aria-pressed=\"true\"]" [
                property "background" "var(--ac)"
                property "border-color" "var(--ac)"
                property "color" "#fff"
            ]
            
            rule ".karte" [
                property "background" "var(--panel)"
                property "border" "1px solid var(--line)"
                property "border-radius" "14px"
                property "padding" "20px"
            ]
            
            rule ".karte h2" [
                property "font-size" "11px"
                property "font-weight" "700"
                property "letter-spacing" ".09em"
                property "text-transform" "uppercase"
                property "color" "var(--muted)"
                property "margin" "0 0 12px"
            ]
            
            rule ".karte h3" [
                property "font-size" "23px"
                property "margin" "0 0 4px"
                property "letter-spacing" "-.02em"
            ]
            
            rule ".karte .sub" [
                property "color" "var(--muted)"
                property "margin" "0 0 18px"
                property "font-size" "14.5px"
            ]
            
            rule ".feld" [
                property "border-top" "1px solid var(--line)"
                property "padding" "12px 0 0"
                property "margin" "0 0 12px"
            ]
            
            rule ".feld dt" [
                property "font-size" "11px"
                property "font-weight" "700"
                property "letter-spacing" ".08em"
                property "text-transform" "uppercase"
                property "color" "var(--muted)"
                property "margin" "0 0 3px"
            ]
            
            rule ".feld dd" [
                property "margin" "0"
                property "font-weight" "650"
            ]
            
            rule ".blaettern" [
                property "display" "flex"
                property "gap" "8px"
                property "margin-top" "16px"
            ]
            
            rule ".blaettern button" [
                property "flex" "1"
                property "text-align" "center"
                property "line-height" "1.25"
                property "padding" "11px 8px"
            ]
            
            rule ".legende" [
                property "display" "flex"
                property "gap" "22px"
                property "flex-wrap" "wrap"
                property "margin" "16px 0 0"
                property "font-size" "13.5px"
                property "color" "var(--muted)"
            ]
            
            rule ".legende span" [
                property "display" "inline-flex"
                property "align-items" "center"
                property "gap" "9px"
            ]
            
            rule ".strich" [
                property "width" "30px"
                property "height" "0"
                property "border-top-width" "3px"
                property "border-top-style" "solid"
                property "display" "inline-block"
            ]
            
            rule ".fuss" [
                property "margin" "14px 0 0"
                property "font-size" "13px"
                property "color" "var(--muted)"
                property "max-width" "80ch"
            ]
            
            rule ".fehler" [
                property "padding" "40px"
                property "text-align" "center"
                property "color" "var(--muted)"
            ]
            
            rule "a" [
                property "color" "var(--ac)"
            ]
        ]
    }

let generateCSS () =
    let lightSheet = createStyleSheet (createVariables Light)
    renderStyleSheet lightSheet

let writeToFile filename =
    let cssContent = generateCSS()
    File.WriteAllText(filename, cssContent)

// Main entry point
[<EntryPoint>]
let main argv =
    let filename = 
        if argv.Length > 0 then argv.[0]
        else "3d_b9a6d1.css"
    
    writeToFile filename
    printfn "CSS file generated: %s" filename
    0
