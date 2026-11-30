// abstraction-provenance: {"artifact_sha256": "6588b8c23db0aaa6efe918ecceb102cdda0d2dc5188e7969218556cee8626524", "source_sha256": "1dee9e4c7412928f33a6e19e650edb274f29aefa8189fad8151327e63ec78142", "target_language": "fsharp"}
// tiktok-embed-viewer.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/tiktok-embed-viewer.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module TikTokEmbedViewer

open System
open System.IO

type CssVariable = {
    Name: string
    Value: string
}

type MediaQuery = {
    Condition: string
    Variables: CssVariable list
}

type CssRule = {
    Selector: string
    Properties: (string * string) list
}

type Keyframes = {
    Name: string
    Steps: (string * (string * string) list) list
}

type StyleSheet = {
    RootVariables: CssVariable list
    MediaQueries: MediaQuery list
    Rules: CssRule list
    Keyframes: Keyframes list
}

let private formatProperties (properties: (string * string) list) =
    properties
    |> List.map (fun (key, value) -> $"  {key}: {value};")
    |> String.concat "\n"

let private formatCssVariable (variable: CssVariable) =
    $"--{variable.Name}: {variable.Value};"

let private generateMediaQuery (mq: MediaQuery) =
    let variables = 
        mq.Variables 
        |> List.map formatCssVariable
        |> String.concat " "
    
    $"""@media ({mq.Condition}) {{
  :root {{ {variables} }}
}}"""

let private generateRule (rule: CssRule) =
    let props = formatProperties rule.Properties
    $@"{rule.Selector} {{
{props}
}}"

let private generateKeyframes (kf: Keyframes) =
    let steps = 
        kf.Steps
        |> List.map (fun (step, properties) ->
            let props = 
                properties
                |> List.map (fun (key, value) -> $"    {key}: {value};")
                |> String.concat "\n"
            $"  {step} {{\n{props}\n  }}")
        |> String.concat "\n"
    
    $@"@keyframes {kf.Name} {{
{steps}
}}"

let private generateStyleSheet (styleSheet: StyleSheet) =
    let rootVars = 
        styleSheet.RootVariables
        |> List.map formatCssVariable
        |> String.concat " "
    
    let rootSection = $":root {{\n  {rootVars}\n  color-scheme: dark;\n}}"
    
    let mediaSections = 
        styleSheet.MediaQueries
        |> List.map generateMediaQuery
        |> String.concat "\n\n"
    
    let ruleSections = 
        styleSheet.Rules
        |> List.map generateRule
        |> String.concat "\n\n"
    
    let keyframeSections = 
        styleSheet.Keyframes
        |> List.map generateKeyframes
        |> String.concat "\n\n"
    
    [rootSection; mediaSections; ruleSections; keyframeSections]
    |> List.filter (not << String.IsNullOrWhiteSpace)
    |> String.concat "\n\n"

let createStyleSheet () : StyleSheet =
    {
        RootVariables = [
            { Name = "bg"; Value = "#0f1115" }
            { Name = "card"; Value = "#171a21" }
            { Name = "line"; Value = "#262b36" }
            { Name = "text"; Value = "#f2f4f8" }
            { Name = "muted"; Value = "#9aa3b2" }
            { Name = "accent"; Value = "#25f4ee" }
            { Name = "accent2"; Value = "#fe2c55" }
            { Name = "ok"; Value = "#22c55e" }
            { Name = "off"; Value = "#6b7280" }
        ]
        
        MediaQueries = [
            {
                Condition = "prefers-color-scheme: light"
                Variables = [
                    { Name = "bg"; Value = "#f6f7f9" }
                    { Name = "card"; Value = "#fff" }
                    { Name = "line"; Value = "#e3e6ea" }
                    { Name = "text"; Value = "#16191d" }
                    { Name = "muted"; Value = "#6b7280" }
                ]
            }
        ]
        
        Rules = [
            {
                Selector = "*"
                Properties = [
                    ("box-sizing", "border-box")
                ]
            }
            
            {
                Selector = "body"
                Properties = [
                    ("margin", "0")
                    ("background", "var(--bg)")
                    ("color", "var(--text)")
                    ("font", "15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
                ]
            }
            
            {
                Selector = ".wrap"
                Properties = [
                    ("max-width", "1120px")
                    ("margin", "0 auto")
                    ("padding", "16px")
                ]
            }
            
            {
                Selector = "header"
                Properties = [
                    ("display", "flex")
                    ("gap", "12px")
                    ("align-items", "center")
                    ("flex-wrap", "wrap")
                    ("margin-bottom", "14px")
                ]
            }
            
            {
                Selector = "h1"
                Properties = [
                    ("font-size", "17px")
                    ("margin", "0")
                    ("font-weight", "650")
                ]
            }
            
            {
                Selector = ".badge"
                Properties = [
                    ("display", "inline-flex")
                    ("align-items", "center")
                    ("gap", "6px")
                    ("font-size", "12px")
                    ("font-weight", "700")
                    ("padding", "3px 10px")
                    ("border-radius", "99px")
                    ("background", "#2a2f3a")
                    ("color", "var(--muted)")
                ]
            }
            
            {
                Selector = ".badge.live"
                Properties = [
                    ("background", "var(--accent2)")
                    ("color", "#fff")
                ]
            }
            
            {
                Selector = ".badge .dot"
                Properties = [
                    ("width", "7px")
                    ("height", "7px")
                    ("border-radius", "50%")
                    ("background", "currentColor")
                ]
            }
            
            {
                Selector = ".badge.live .dot"
                Properties = [
                    ("animation", "pulse 1.6s infinite")
                ]
            }
            
            {
                Selector = "input,select,button"
                Properties = [
                    ("font", "inherit")
                    ("border-radius", "8px")
                    ("border", "1px solid var(--line)")
                    ("background", "var(--card)")
                    ("color", "var(--text)")
                    ("padding", "8px 11px")
                ]
            }
            
            {
                Selector = "button"
                Properties = [
                    ("cursor", "pointer")
                    ("font-weight", "600")
                ]
            }
            
            {
                Selector = "button.primary"
                Properties = [
                    ("background", "var(--accent2)")
                    ("border-color", "var(--accent2)")
                    ("color", "#fff")
                ]
            }
            
            {
                Selector = ".row"
                Properties = [
                    ("display", "flex")
                    ("gap", "8px")
                    ("flex-wrap", "wrap")
                    ("align-items", "center")
                    ("margin-bottom", "12px")
                ]
            }
            
            {
                Selector = ".grid"
                Properties = [
                    ("display", "grid")
                    ("grid-template-columns", "minmax(0,2fr) minmax(260px,1fr)")
                    ("gap", "14px")
                ]
            }
            
            {
                Selector = "@media (max-width:860px)"
                Properties = [
                    (".grid", "{grid-template-columns:1fr}")
                ]
            }
            
            {
                Selector = ".card"
                Properties = [
                    ("background", "var(--card)")
                    ("border", "1px solid var(--line)")
                    ("border-radius", "12px")
                    ("padding", "14px")
                ]
            }
            
            {
                Selector = ".player"
                Properties = [
                    ("position", "relative")
                    ("width", "100%")
                    ("aspect-ratio", "9/16")
                    ("max-height", "78vh")
                    ("background", "#000")
                    ("border-radius", "12px")
                    ("overflow", "hidden")
                    ("border", "1px solid var(--line)")
                ]
            }
            
            {
                Selector = ".player iframe"
                Properties = [
                    ("position", "absolute")
                    ("inset", "0")
                    ("width", "100%")
                    ("height", "100%")
                    ("border", "0")
                ]
            }
            
            {
                Selector = ".placeholder"
                Properties = [
                    ("position", "absolute")
                    ("inset", "0")
                    ("display", "flex")
                    ("flex-direction", "column")
                    ("gap", "8px")
                    ("align-items", "center")
                    ("justify-content", "center")
                    ("color", "var(--muted)")
                    ("text-align", "center")
                    ("padding", "24px")
                ]
            }
            
            {
                Selector = "h2"
                Properties = [
                    ("font-size", "12px")
                    ("text-transform", "uppercase")
                    ("letter-spacing", ".05em")
                    ("color", "var(--muted)")
                    ("margin", "0 0 8px")
                    ("font-weight", "600")
                ]
            }
            
            {
                Selector = ".meta"
                Properties = [
                    ("color", "var(--muted)")
                    ("font-size", "13px")
                ]
            }
            
            {
                Selector = ".stream"
                Properties = [
                    ("display", "flex")
                    ("gap", "10px")
                    ("padding", "7px 0")
                    ("border-bottom", "1px solid var(--line)")
                    ("font-size", "13.5px")
                ]
            }
            
            {
                Selector = ".stream:last-child"
                Properties = [
                    ("border-bottom", "0")
                ]
            }
            
            {
                Selector = ".stream .when"
                Properties = [
                    ("color", "var(--muted)")
                    ("white-space", "nowrap")
                    ("font-variant-numeric", "tabular-nums")
                ]
            }
            
            {
                Selector = ".stream .t"
                Properties = [
                    ("flex", "1")
                    ("min-width", "0")
                    ("overflow", "hidden")
                    ("text-overflow", "ellipsis")
                    ("white-space", "nowrap")
                ]
            }
            
            {
                Selector = ".stream.now"
                Properties = [
                    ("color", "var(--accent2)")
                    ("font-weight", "600")
                ]
            }
            
            {
                Selector = ".note"
                Properties = [
                    ("font-size", "12.5px")
                    ("color", "var(--muted)")
                    ("margin-top", "10px")
                    ("line-height", "1.45")
                ]
            }
            
            {
                Selector = "a"
                Properties = [
                    ("color", "var(--accent2)")
                ]
            }
            
            {
                Selector = "a:hover"
                Properties = [
                    ("text-decoration", "underline")
                ]
            }
            
            {
                Selector = ".err"
                Properties = [
                    ("background", "#3a1d22")
                    ("border", "1px solid #5c2a33")
                    ("color", "#ffb4c0")
                    ("padding", "9px 12px")
                    ("border-radius", "8px")
                    ("font-size", "13px")
                    ("margin-bottom", "10px")
                ]
            }
            
            {
                Selector = "@media (prefers-color-scheme: light)"
                Properties = [
                    (".err", "{background:#fdeceb;border-color:#f5c6c2;color:#b91c1c}")
                ]
            }
        ]
        
        Keyframes = [
            {
                Name = "pulse"
                Steps = [
                    ("0%,100%", [("opacity", "1")])
                    ("50%", [("opacity", ".25")])
                ]
            }
        ]
    }

let generateCss () : string =
    createStyleSheet ()
    |> generateStyleSheet

let writeToFile (filePath: string) : unit =
    let cssContent = generateCss()
    File.WriteAllText(filePath, cssContent)

[<EntryPoint>]
let main args =
    match args with
    | [| filePath |] -> 
        writeToFile filePath
        0
    | _ -> 
        printfn "Usage: tiktok-embed-viewer <output-file>"
        1
