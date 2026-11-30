// abstraction-provenance: {"artifact_sha256": "9a4f8d3f4aae2d0e5c82c0ed801eecad0edcf4dc797eb6e2641f7e3b5bac659a", "source_sha256": "6a75c99c60db4154a2a0f765da8126d4f34bba61eb74e6beb379994d505544fd", "target_language": "fsharp"}
// 3d_44b946.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_44b946.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module CSSGenerator

open System
open System.IO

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

type CSSRule = {
    selector: string
    properties: Map<string, string>
}

let createVariables (scheme: ColorScheme) =
    match scheme with
    | Light -> 
        { bg = "#fbfaf7"; panel = "#fff"; line = "#e6e3dc"; text = "#16191d"; muted = "#5f6773"
          ac = "#0f766e"; buehne = "#0e1420"; buehneLine = "#1d2739"; colorScheme = Light }
    | Dark -> 
        { bg = "#0f1115"; panel = "#171a21"; line = "#262b36"; text = "#f2f4f8"; muted = "#9aa3b2"
          ac = "#0f766e"; buehne = "#0e1420"; buehneLine = "#1d2739"; colorScheme = Dark }

let createRule selector props = 
    { selector = selector; properties = Map.ofList props }

let generateCSSRules () =
    let rootLight = createRule ":root" [
        "--bg", "#fbfaf7"
        "--panel", "#fff"
        "--line", "#e6e3dc"
        "--text", "#16191d"
        "--muted", "#5f6773"
        "--ac", "#0f766e"
        "--buehne", "#0e1420"
        "--buehne-line", "#1d2739"
        "color-scheme", "light"
    ]
    
    let mediaDark = createRule "@media (prefers-color-scheme: dark)" [
        ":root", "--bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2; color-scheme: dark;"
    ]
    
    let universal = createRule "*" [
        "box-sizing", "border-box"
    ]
    
    let body = createRule "body" [
        "margin", "0"
        "background", "var(--bg)"
        "color", "var(--text)"
        "font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
    ]
    
    let wrap = createRule ".wrap" [
        "max-width", "1240px"
        "margin", "0 auto"
        "padding", "34px 22px 60px"
    ]
    
    let technik = createRule ".technik" [
        "font-size", "12px"
        "font-weight", "700"
        "letter-spacing", ".1em"
        "text-transform", "uppercase"
        "color", "var(--ac)"
        "margin", "0 0 10px"
    ]
    
    let h1 = createRule "h1" [
        "font-size", "clamp(30px,5vw,52px)"
        "line-height", "1.05"
        "margin", "0 0 14px"
        "letter-spacing", "-.03em"
    ]
    
    let lede = createRule ".lede" [
        "font-size", "16.5px"
        "color", "var(--muted)"
        "max-width", "62ch"
        "margin", "0 0 26px"
    ]
    
    let raster = createRule ".raster" [
        "display", "grid"
        "grid-template-columns", "minmax(0,1fr) 288px"
        "gap", "18px"
        "align-items", "start"
    ]
    
    let rasterMedia = createRule "@media (max-width:880px)" [
        ".raster", "grid-template-columns:1fr"
    ]
    
    let buehne = createRule ".buehne" [
        "position", "relative"
        "background", "var(--buehne)"
        "border-radius", "14px"
        "overflow", "hidden"
        "min-height", "520px"
        "aspect-ratio", "16/11"
    ]
    
    let canvas = createRule ".buehne canvas" [
        "display", "block"
        "width", "100%"
        "height", "100%"
    ]
    
    let knoepfe = createRule ".knoepfe" [
        "position", "absolute"
        "top", "14px"
        "right", "14px"
        "display", "flex"
        "gap", "8px"
        "z-index", "2"
    ]
    
    let button = createRule "button" [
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
    
    let buttonHover = createRule "button:hover" [
        "border-color", "var(--ac)"
    ]
    
    let buttonPressed = createRule "button[aria-pressed=\"true\"]" [
        "background", "var(--ac)"
        "border-color", "var(--ac)"
        "color", "#fff"
    ]
    
    let karte = createRule ".karte" [
        "background", "var(--panel)"
        "border", "1px solid var(--line)"
        "border-radius", "14px"
        "padding", "20px"
    ]
    
    let karteH2 = createRule ".karte h2" [
        "font-size", "11px"
        "font-weight", "700"
        "letter-spacing", ".09em"
        "text-transform", "uppercase"
        "color", "var(--muted)"
        "margin", "0 0 12px"
    ]
    
    let karteH3 = createRule ".karte h3" [
        "font-size", "23px"
        "margin", "0 0 4px"
        "letter-spacing", "-.02em"
    ]
    
    let karteSub = createRule ".karte .sub" [
        "color", "var(--muted)"
        "margin", "0 0 18px"
        "font-size", "14.5px"
    ]
    
    let feld = createRule ".feld" [
        "border-top", "1px solid var(--line)"
        "padding", "12px 0 0"
        "margin", "0 0 12px"
    ]
    
    let feldDt = createRule ".feld dt" [
        "font-size", "11px"
        "font-weight", "700"
        "letter-spacing", ".08em"
        "text-transform", "uppercase"
        "color", "var(--muted)"
        "margin", "0 0 3px"
    ]
    
    let feldDd = createRule ".feld dd" [
        "margin", "0"
        "font-weight", "650"
    ]
    
    let blattern = createRule ".blaettern" [
        "display", "flex"
        "gap", "8px"
        "margin-top", "16px"
    ]
    
    let blatternButton = createRule ".blaettern button" [
        "flex", "1"
        "text-align", "center"
        "line-height", "1.25"
        "padding", "11px 8px"
    ]
    
    let legende = createRule ".legende" [
        "display", "flex"
        "gap", "22px"
        "flex-wrap", "wrap"
        "margin", "16px 0 0"
        "font-size", "13.5px"
        "color", "var(--muted)"
    ]
    
    let legendeSpan = createRule ".legende span" [
        "display", "inline-flex"
        "align-items", "center"
        "gap", "9px"
    ]
    
    let strich = createRule ".strich" [
        "width", "30px"
        "height", "0"
        "border-top-width", "3px"
        "border-top-style", "solid"
        "display", "inline-block"
    ]
    
    let fuss = createRule ".fuss" [
        "margin", "14px 0 0"
        "font-size", "13px"
        "color", "var(--muted)"
        "max-width", "80ch"
    ]
    
    let fehler = createRule ".fehler" [
        "padding", "40px"
        "text-align", "center"
        "color", "var(--muted)"
    ]
    
    let a = createRule "a" [
        "color", "var(--ac)"
    ]
    
    [rootLight; mediaDark; universal; body; wrap; technik; h1; lede; raster; rasterMedia; 
     buehne; canvas; knoepfe; button; buttonHover; buttonPressed; karte; karteH2; karteH3; 
     karteSub; feld; feldDt; feldDd; blattern; blatternButton; legende; legendeSpan; 
     strich; fuss; fehler; a]

let formatRule (rule: CSSRule) =
    if rule.selector.StartsWith("@") then
        sprintf "%s{ %s }" rule.selector (Map.find rule.selector rule.properties)
    else
        let props = rule.properties |> Map.toList |> List.map (fun (k,v) -> sprintf "  %s:%s" k v) |> String.concat ";\n"
        sprintf "%s{\n%s;\n}" rule.selector props

let generateCSS () =
    let header = """/* abstraction-provenance: {"artifact_sha256": "1f978e8c21c98d37fe72bb3120cfa483a0ba69f101e4593c56df63ddf36cdebf", "source_sha256": "44b94693f002cdbf68dac4e3bb32cff2600b7ff9320fbd036ebc07aa0df7f30a", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@Vision-Check:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

"""
    let rules = generateCSSRules() |> List.map formatRule |> String.concat "\n\n"
    header + rules

[<EntryPoint>]
let main argv =
    let outputPath = 
        if argv.Length > 0 then argv.[0] 
        else "output.css"
    
    let cssContent = generateCSS()
    File.WriteAllText(outputPath, cssContent)
    printfn "CSS file generated at: %s" outputPath
    0
