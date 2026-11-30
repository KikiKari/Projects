// abstraction-provenance: {"artifact_sha256": "2c7e8e07ffea812434808d7484e91634c08507614c90b8f6650c8311060344bc", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "fsharp"}
// 3d_6d5dca.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_6d5dca.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module CSS3D

open System
open System.IO

type CSSVariable = {
    Name: string
    Value: string
}

type MediaQuery = {
    Condition: string
    Variables: CSSVariable list
}

type CSSRule = {
    Selector: string
    Properties: (string * string) list
}

type CSSDocument = {
    RootVariables: CSSVariable list
    MediaQueries: MediaQuery list
    Rules: CSSRule list
}

let createCSSVariable name value = { Name = name; Value = value }

let createMediaQuery condition variables = { Condition = condition; Variables = variables }

let createCSSRule selector properties = { Selector = selector; Properties = properties }

let createCSSDocument rootVars mediaQueries rules = { 
    RootVariables = rootVars
    MediaQueries = mediaQueries
    Rules = rules
}

let formatCSSVariable (variable: CSSVariable) =
    $"--{variable.Name}: {variable.Value};"

let formatMediaQuery (mq: MediaQuery) =
    let vars = mq.Variables |> List.map formatCSSVariable |> String.concat " "
    $"@media ({mq.Condition}) {{ :root {{ {vars} }} }}"

let formatCSSRule (rule: CSSRule) =
    let props = rule.Properties |> List.map (fun (name, value) -> $"{name}: {value}") |> String.concat "; "
    $"{rule.Selector} {{ {props} }}"

let generateCSS (doc: CSSDocument) =
    let rootVars = doc.RootVariables |> List.map formatCSSVariable |> String.concat " "
    let mediaQueries = doc.MediaQueries |> List.map formatMediaQuery |> String.concat "\n"
    let rules = doc.Rules |> List.map formatCSSRule |> String.concat "\n"
    
    $":root {{ {rootVars} }}\n{mediaQueries}\n{rules}"

let document = createCSSDocument
    [ // Root variables
        createCSSVariable "bg" "#fbfaf7"
        createCSSVariable "panel" "#fff"
        createCSSVariable "line" "#e6e3dc"
        createCSSVariable "text" "#16191d"
        createCSSVariable "muted" "#5f6773"
        createCSSVariable "ac" "#fe2c55"
        createCSSVariable "buehne" "#0e1420"
        createCSSVariable "buehne-line" "#1d2739"
    ]
    [ // Media queries
        createMediaQuery "prefers-color-scheme: dark" [
            createCSSVariable "bg" "#0f1115"
            createCSSVariable "panel" "#171a21"
            createCSSVariable "line" "#262b36"
            createCSSVariable "text" "#f2f4f8"
            createCSSVariable "muted" "#9aa3b2"
        ]
    ]
    [ // CSS rules
        createCSSRule "*" [("box-sizing", "border-box")]
        
        createCSSRule "body" [
            ("margin", "0")
            ("background", "var(--bg)")
            ("color", "var(--text)")
            ("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
        ]
        
        createCSSRule ".wrap" [
            ("max-width", "1240px")
            ("margin", "0 auto")
            ("padding", "34px 22px 60px")
        ]
        
        createCSSRule ".technik" [
            ("font-size", "12px")
            ("font-weight", "700")
            ("letter-spacing", ".1em")
            ("text-transform", "uppercase")
            ("color", "var(--ac)")
            ("margin", "0 0 10px")
        ]
        
        createCSSRule "h1" [
            ("font-size", "clamp(30px,5vw,52px)")
            ("line-height", "1.05")
            ("margin", "0 0 14px")
            ("letter-spacing", "-.03em")
        ]
        
        createCSSRule ".lede" [
            ("font-size", "16.5px")
            ("color", "var(--muted)")
            ("max-width", "62ch")
            ("margin", "0 0 26px")
        ]
        
        createCSSRule ".raster" [
            ("display", "grid")
            ("grid-template-columns", "minmax(0,1fr) 288px")
            ("gap", "18px")
            ("align-items", "start")
        ]
        
        createCSSRule "@media (max-width:880px)" [
            ("selector", ".raster")
            ("grid-template-columns", "1fr")
        ] |> fun r -> { r with Selector = "@media (max-width:880px) { .raster" } // Special handling for nested rule
        
        createCSSRule ".buehne" [
            ("position", "relative")
            ("background", "var(--buehne)")
            ("border-radius", "14px")
            ("overflow", "hidden")
            ("min-height", "520px")
            ("aspect-ratio", "16/11")
        ]
        
        createCSSRule ".buehne canvas" [
            ("display", "block")
            ("width", "100%")
            ("height", "100%")
        ]
        
        createCSSRule ".knoepfe" [
            ("position", "absolute")
            ("top", "14px")
            ("right", "14px")
            ("display", "flex")
            ("gap", "8px")
            ("z-index", "2")
        ]
        
        createCSSRule "button" [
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
        
        createCSSRule "button:hover" [
            ("border-color", "var(--ac)")
        ]
        
        createCSSRule "button[aria-pressed=\"true\"]" [
            ("background", "var(--ac)")
            ("border-color", "var(--ac)")
            ("color", "#fff")
        ]
        
        createCSSRule ".karte" [
            ("background", "var(--panel)")
            ("border", "1px solid var(--line)")
            ("border-radius", "14px")
            ("padding", "20px")
        ]
        
        createCSSRule ".karte h2" [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".09em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 12px")
        ]
        
        createCSSRule ".karte h3" [
            ("font-size", "23px")
            ("margin", "0 0 4px")
            ("letter-spacing", "-.02em")
        ]
        
        createCSSRule ".karte .sub" [
            ("color", "var(--muted)")
            ("margin", "0 0 18px")
            ("font-size", "14.5px")
        ]
        
        createCSSRule ".feld" [
            ("border-top", "1px solid var(--line)")
            ("padding", "12px 0 0")
            ("margin", "0 0 12px")
        ]
        
        createCSSRule ".feld dt" [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".08em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 3px")
        ]
        
        createCSSRule ".feld dd" [
            ("margin", "0")
            ("font-weight", "650")
        ]
        
        createCSSRule ".blaettern" [
            ("display", "flex")
            ("gap", "8px")
            ("margin-top", "16px")
        ]
        
        createCSSRule ".blaettern button" [
            ("flex", "1")
            ("text-align", "center")
            ("line-height", "1.25")
            ("padding", "11px 8px")
        ]
        
        createCSSRule ".legende" [
            ("display", "flex")
            ("gap", "22px")
            ("flex-wrap", "wrap")
            ("margin", "16px 0 0")
            ("font-size", "13.5px")
            ("color", "var(--muted)")
        ]
        
        createCSSRule ".legende span" [
            ("display", "inline-flex")
            ("align-items", "center")
            ("gap", "9px")
        ]
        
        createCSSRule ".strich" [
            ("width", "30px")
            ("height", "0")
            ("border-top-width", "3px")
            ("border-top-style", "solid")
            ("display", "inline-block")
        ]
        
        createCSSRule ".fuss" [
            ("margin", "14px 0 0")
            ("font-size", "13px")
            ("color", "var(--muted)")
            ("max-width", "80ch")
        ]
        
        createCSSRule ".fehler" [
            ("padding", "40px")
            ("text-align", "center")
            ("color", "var(--muted)")
        ]
        
        createCSSRule "a" [
            ("color", "var(--ac)")
        ]
    ]

// Add the special media query rule separately since it's nested
let additionalRules = "
@media (max-width:880px) {
  .raster {
    grid-template-columns: 1fr;
  }
}"

let writeToFile filename =
    let cssContent = generateCSS document + additionalRules
    File.WriteAllText(filename, cssContent)
    printfn "CSS file written to %s" filename

[<EntryPoint>]
let main argv =
    let filename = if argv.Length > 0 then argv.[0] else "output.css"
    writeToFile filename
    0
