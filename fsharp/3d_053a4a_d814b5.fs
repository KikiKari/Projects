// abstraction-provenance: {"artifact_sha256": "6d922d83e1ba4f2a33fb03e2f9667fdf3b8088dec22e728090d50523dcf8eeeb", "source_sha256": "d814b5fa581b3080572e19531ba742ecaaed31a441357b0bd0b5136aaeffef55", "target_language": "fsharp"}
// 3d_053a4a.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_053a4a.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module CSSGenerator

open System
open System.IO
open System.Text

type CSSRule = {
    Selector: string
    Properties: Map<string, string>
}

type MediaQuery = {
    Condition: string
    Rules: CSSRule list
}

type StyleSheet = {
    Rules: CSSRule list
    MediaQueries: MediaQuery list
}

let createRule selector properties =
    { Selector = selector; Properties = Map.ofList properties }

let createMediaQuery condition rules =
    { Condition = condition; Rules = rules }

let formatRule rule =
    let sb = StringBuilder()
    sb.Append(rule.Selector).Append("{") |> ignore
    rule.Properties 
    |> Map.iter (fun prop value -> 
        sb.Append(prop).Append(":").Append(value).Append(";") |> ignore)
    sb.Append("}") |> ignore
    sb.ToString()

let formatMediaQuery mq =
    let sb = StringBuilder()
    sb.Append("@media ").Append(mq.Condition).Append("{") |> ignore
    mq.Rules |> List.iter (fun rule -> 
        sb.Append(formatRule rule) |> ignore)
    sb.Append("}") |> ignore
    sb.ToString()

let generateCSS (stylesheet: StyleSheet) =
    let sb = StringBuilder()
    
    stylesheet.Rules |> List.iter (fun rule -> 
        sb.Append(formatRule rule) |> ignore)
    
    stylesheet.MediaQueries |> List.iter (fun mq -> 
        sb.Append(formatMediaQuery mq) |> ignore)
    
    sb.ToString()

let main args =
    if Array.length args <> 1 then
        printfn "Usage: program <output-file>"
        1
    else
        let outputFile = args.[0]
        
        let rootRules = [
            createRule ":root" [
                "--bg", "#fbfaf7"
                "--panel", "#fff"
                "--line", "#e6e3dc"
                "--text", "#16191d"
                "--muted", "#5f6773"
                "--ac", "#b45309"
                "--buehne", "#0e1420"
                "--buehne-line", "#1d2739"
                "color-scheme", "light"
            ]
        ]
        
        let mediaQueries = [
            createMediaQuery "(prefers-color-scheme: dark)" [
                createRule ":root" [
                    "--bg", "#0f1115"
                    "--panel", "#171a21"
                    "--line", "#262b36"
                    "--text", "#f2f4f8"
                    "--muted", "#9aa3b2"
                    "color-scheme", "dark"
                ]
            ]
            
            createMediaQuery "(max-width:880px)" [
                createRule ".raster" [
                    "grid-template-columns", "1fr"
                ]
            ]
        ]
        
        let otherRules = [
            createRule "*" [
                "box-sizing", "border-box"
            ]
            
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
            
            createRule "a" [
                "color", "var(--ac)"
            ]
        ]
        
        let stylesheet = {
            Rules = rootRules @ otherRules
            MediaQueries = mediaQueries
        }
        
        let cssContent = generateCSS stylesheet
        
        try
            File.WriteAllText(outputFile, cssContent)
            printfn "CSS file generated successfully: %s" outputFile
            0
        with
        | ex ->
            printfn "Error writing file: %s" ex.Message
            1

exit(main Environment.GetCommandLineArgs())
