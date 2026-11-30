// abstraction-provenance: {"artifact_sha256": "b71d6bb1f31c4215e6d57dc2f27d2817f8ad02e05f6a89ec02a2c4d0227a19aa", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "fsharp"}
// 3d_8fe323.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_8fe323.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO

type CssVariable = {
    Name: string
    LightValue: string
    DarkValue: string option
}

type CssRule = {
    Selector: string
    Properties: (string * string) list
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

let createStyleSheet () = {
    Variables = [
        { Name = "--bg"; LightValue = "#fbfaf7"; DarkValue = Some "#0f1115" }
        { Name = "--panel"; LightValue = "#fff"; DarkValue = Some "#171a21" }
        { Name = "--line"; LightValue = "#e6e3dc"; DarkValue = Some "#262b36" }
        { Name = "--text"; LightValue = "#16191d"; DarkValue = Some "#f2f4f8" }
        { Name = "--muted"; LightValue = "#5f6773"; DarkValue = Some "#9aa3b2" }
        { Name = "--ac"; LightValue = "#0f766e"; DarkValue = None }
        { Name = "--buehne"; LightValue = "#0e1420"; DarkValue = None }
        { Name = "--buehne-line"; LightValue = "#1d2739"; DarkValue = None }
    ]
    
    Rules = [
        { Selector = ":root"
          Properties = [
              ("color-scheme", "light")
          ] }
          
        { Selector = "*"
          Properties = [
              ("box-sizing", "border-box")
          ] }
          
        { Selector = "body"
          Properties = [
              ("margin", "0")
              ("background", "var(--bg)")
              ("color", "var(--text)")
              ("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
          ] }
          
        { Selector = ".wrap"
          Properties = [
              ("max-width", "1240px")
              ("margin", "0 auto")
              ("padding", "34px 22px 60px")
          ] }
          
        { Selector = ".technik"
          Properties = [
              ("font-size", "12px")
              ("font-weight", "700")
              ("letter-spacing", ".1em")
              ("text-transform", "uppercase")
              ("color", "var(--ac)")
              ("margin", "0 0 10px")
          ] }
          
        { Selector = "h1"
          Properties = [
              ("font-size", "clamp(30px,5vw,52px)")
              ("line-height", "1.05")
              ("margin", "0 0 14px")
              ("letter-spacing", "-.03em")
          ] }
          
        { Selector = ".lede"
          Properties = [
              ("font-size", "16.5px")
              ("color", "var(--muted)")
              ("max-width", "62ch")
              ("margin", "0 0 26px")
          ] }
          
        { Selector = ".raster"
          Properties = [
              ("display", "grid")
              ("grid-template-columns", "minmax(0,1fr) 288px")
              ("gap", "18px")
              ("align-items", "start")
          ] }
          
        { Selector = ".buehne"
          Properties = [
              ("position", "relative")
              ("background", "var(--buehne)")
              ("border-radius", "14px")
              ("overflow", "hidden")
              ("min-height", "520px")
              ("aspect-ratio", "16/11")
          ] }
          
        { Selector = ".buehne canvas"
          Properties = [
              ("display", "block")
              ("width", "100%")
              ("height", "100%")
          ] }
          
        { Selector = ".knoepfe"
          Properties = [
              ("position", "absolute")
              ("top", "14px")
              ("right", "14px")
              ("display", "flex")
              ("gap", "8px")
              ("z-index", "2")
          ] }
          
        { Selector = "button"
          Properties = [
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
          Properties = [
              ("border-color", "var(--ac)")
          ] }
          
        { Selector = "button[aria-pressed=\"true\"]"
          Properties = [
              ("background", "var(--ac)")
              ("border-color", "var(--ac)")
              ("color", "#fff")
          ] }
          
        { Selector = ".karte"
          Properties = [
              ("background", "var(--panel)")
              ("border", "1px solid var(--line)")
              ("border-radius", "14px")
              ("padding", "20px")
          ] }
          
        { Selector = ".karte h2"
          Properties = [
              ("font-size", "11px")
              ("font-weight", "700")
              ("letter-spacing", ".09em")
              ("text-transform", "uppercase")
              ("color", "var(--muted)")
              ("margin", "0 0 12px")
          ] }
          
        { Selector = ".karte h3"
          Properties = [
              ("font-size", "23px")
              ("margin", "0 0 4px")
              ("letter-spacing", "-.02em")
          ] }
          
        { Selector = ".karte .sub"
          Properties = [
              ("color", "var(--muted)")
              ("margin", "0 0 18px")
              ("font-size", "14.5px")
          ] }
          
        { Selector = ".feld"
          Properties = [
              ("border-top", "1px solid var(--line)")
              ("padding", "12px 0 0")
              ("margin", "0 0 12px")
          ] }
          
        { Selector = ".feld dt"
          Properties = [
              ("font-size", "11px")
              ("font-weight", "700")
              ("letter-spacing", ".08em")
              ("text-transform", "uppercase")
              ("color", "var(--muted)")
              ("margin", "0 0 3px")
          ] }
          
        { Selector = ".feld dd"
          Properties = [
              ("margin", "0")
              ("font-weight", "650")
          ] }
          
        { Selector = ".blaettern"
          Properties = [
              ("display", "flex")
              ("gap", "8px")
              ("margin-top", "16px")
          ] }
          
        { Selector = ".blaettern button"
          Properties = [
              ("flex", "1")
              ("text-align", "center")
              ("line-height", "1.25")
              ("padding", "11px 8px")
          ] }
          
        { Selector = ".legende"
          Properties = [
              ("display", "flex")
              ("gap", "22px")
              ("flex-wrap", "wrap")
              ("margin", "16px 0 0")
              ("font-size", "13.5px")
              ("color", "var(--muted)")
          ] }
          
        { Selector = ".legende span"
          Properties = [
              ("display", "inline-flex")
              ("align-items", "center")
              ("gap", "9px")
          ] }
          
        { Selector = ".strich"
          Properties = [
              ("width", "30px")
              ("height", "0")
              ("border-top-width", "3px")
              ("border-top-style", "solid")
              ("display", "inline-block")
          ] }
          
        { Selector = ".fuss"
          Properties = [
              ("margin", "14px 0 0")
              ("font-size", "13px")
              ("color", "var(--muted)")
              ("max-width", "80ch")
          ] }
          
        { Selector = ".fehler"
          Properties = [
              ("padding", "40px")
              ("text-align", "center")
              ("color", "var(--muted)")
          ] }
          
        { Selector = "a"
          Properties = [
              ("color", "var(--ac)")
          ] }
    ]
    
    MediaQueries = [
        { Condition = "(prefers-color-scheme: dark)"
          Rules = [
              { Selector = ":root"
                Properties = [
                    ("color-scheme", "dark")
                ] }
          ] }
          
        { Condition = "(max-width:880px)"
          Rules = [
              { Selector = ".raster"
                Properties = [
                    ("grid-template-columns", "1fr")
                ] }
          ] }
    ]
}

let formatCssProperty (property: string, value: string) =
    sprintf "  %s: %s;" property value

let formatCssRule (rule: CssRule) =
    let properties = 
        rule.Properties
        |> List.map formatCssProperty
        |> String.concat "\n"
    sprintf "%s{\n%s\n}" rule.Selector properties

let formatMediaQuery (mediaQuery: MediaQuery) =
    let rules = 
        mediaQuery.Rules
        |> List.map formatCssRule
        |> String.concat "\n"
    sprintf "@media %s{\n%s\n}" mediaQuery.Condition rules

let generateCssContent (styleSheet: StyleSheet) =
    let variableDeclarations = 
        styleSheet.Variables
        |> List.map (fun v -> sprintf "  %s:%s;" v.Name v.LightValue)
        |> String.concat ""
        
    let rootRule = sprintf ":root{\n%s\n  color-scheme: light;\n}" variableDeclarations
    
    let mainRules = 
        styleSheet.Rules
        |> List.filter (fun r -> r.Selector <> ":root")
        |> List.map formatCssRule
        |> String.concat "\n\n"
        
    let mediaQueries = 
        styleSheet.MediaQueries
        |> List.map formatMediaQuery
        |> String.concat "\n\n"
    
    let headerComment = """/* abstraction-provenance: {"artifact_sha256": "e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@abstractions:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */"""
    
    [headerComment; rootRule; mainRules; mediaQueries]
    |> String.concat "\n\n"

let writeCssToFile (filePath: string) =
    let styleSheet = createStyleSheet()
    let cssContent = generateCssContent styleSheet
    File.WriteAllText(filePath, cssContent)

[<EntryPoint>]
let main args =
    let filePath = if args.Length > 0 then args.[0] else "3d_8fe323.css"
    writeCssToFile filePath
    printfn "CSS file written to %s" filePath
    0
