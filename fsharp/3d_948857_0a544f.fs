// abstraction-provenance: {"artifact_sha256": "d8b1ad9b5c4a0e177d3cc9ec7b2a1d73b1d73d3bded5e8855071da99b6b02c14", "source_sha256": "0a544f696fa6adcfd2abc921a34651e3da8c00330caa5cc5c57bf5db23a967c0", "target_language": "fsharp"}
// 3d_948857.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_948857.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module CSS3D

open System
open System.IO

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

type Stylesheet = {
    Variables: CSSVariable list
    Rules: CSSRule list
    MediaQueries: MediaQuery list
}

let createStylesheet () : Stylesheet = {
    Variables = [
        { Name = "--bg"; LightValue = "#fbfaf7"; DarkValue = "#0f1115" }
        { Name = "--panel"; LightValue = "#fff"; DarkValue = "#171a21" }
        { Name = "--line"; LightValue = "#e6e3dc"; DarkValue = "#262b36" }
        { Name = "--text"; LightValue = "#16191d"; DarkValue = "#f2f4f8" }
        { Name = "--muted"; LightValue = "#5f6773"; DarkValue = "#9aa3b2" }
        { Name = "--ac"; LightValue = "#fe2c55"; DarkValue = "#fe2c55" }
        { Name = "--buehne"; LightValue = "#0e1420"; DarkValue = "#0e1420" }
        { Name = "--buehne-line"; LightValue = "#1d2739"; DarkValue = "#1d2739" }
    ]
    Rules = [
        { Selector = ":root"; Properties = Map [("color-scheme", "light")] }
        { Selector = "*"; Properties = Map [("box-sizing", "border-box")] }
        { Selector = "body"; Properties = Map [
            ("margin", "0")
            ("background", "var(--bg)")
            ("color", "var(--text)")
            ("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
        ]}
        { Selector = ".wrap"; Properties = Map [
            ("max-width", "1240px")
            ("margin", "0 auto")
            ("padding", "34px 22px 60px")
        ]}
        { Selector = ".technik"; Properties = Map [
            ("font-size", "12px")
            ("font-weight", "700")
            ("letter-spacing", ".1em")
            ("text-transform", "uppercase")
            ("color", "var(--ac)")
            ("margin", "0 0 10px")
        ]}
        { Selector = "h1"; Properties = Map [
            ("font-size", "clamp(30px,5vw,52px)")
            ("line-height", "1.05")
            ("margin", "0 0 14px")
            ("letter-spacing", "-.03em")
        ]}
        { Selector = ".lede"; Properties = Map [
            ("font-size", "16.5px")
            ("color", "var(--muted)")
            ("max-width", "62ch")
            ("margin", "0 0 26px")
        ]}
        { Selector = ".raster"; Properties = Map [
            ("display", "grid")
            ("grid-template-columns", "minmax(0,1fr) 288px")
            ("gap", "18px")
            ("align-items", "start")
        ]}
        { Selector = ".buehne"; Properties = Map [
            ("position", "relative")
            ("background", "var(--buehne)")
            ("border-radius", "14px")
            ("overflow", "hidden")
            ("min-height", "520px")
            ("aspect-ratio", "16/11")
        ]}
        { Selector = ".buehne canvas"; Properties = Map [
            ("display", "block")
            ("width", "100%")
            ("height", "100%")
        ]}
        { Selector = ".knoepfe"; Properties = Map [
            ("position", "absolute")
            ("top", "14px")
            ("right", "14px")
            ("display", "flex")
            ("gap", "8px")
            ("z-index", "2")
        ]}
        { Selector = "button"; Properties = Map [
            ("font", "inherit")
            ("font-size", "14px")
            ("font-weight", "650")
            ("padding", "9px 14px")
            ("border-radius", "9px")
            ("border", "1px solid var(--line)")
            ("background", "var(--panel)")
            ("color", "var(--text)")
            ("cursor", "pointer")
        ]}
        { Selector = "button:hover"; Properties = Map [
            ("border-color", "var(--ac)")
        ]}
        { Selector = "button[aria-pressed=\"true\"]"; Properties = Map [
            ("background", "var(--ac)")
            ("border-color", "var(--ac)")
            ("color", "#fff")
        ]}
        { Selector = ".karte"; Properties = Map [
            ("background", "var(--panel)")
            ("border", "1px solid var(--line)")
            ("border-radius", "14px")
            ("padding", "20px")
        ]}
        { Selector = ".karte h2"; Properties = Map [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".09em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 12px")
        ]}
        { Selector = ".karte h3"; Properties = Map [
            ("font-size", "23px")
            ("margin", "0 0 4px")
            ("letter-spacing", "-.02em")
        ]}
        { Selector = ".karte .sub"; Properties = Map [
            ("color", "var(--muted)")
            ("margin", "0 0 18px")
            ("font-size", "14.5px")
        ]}
        { Selector = ".feld"; Properties = Map [
            ("border-top", "1px solid var(--line)")
            ("padding", "12px 0 0")
            ("margin", "0 0 12px")
        ]}
        { Selector = ".feld dt"; Properties = Map [
            ("font-size", "11px")
            ("font-weight", "700")
            ("letter-spacing", ".08em")
            ("text-transform", "uppercase")
            ("color", "var(--muted)")
            ("margin", "0 0 3px")
        ]}
        { Selector = ".feld dd"; Properties = Map [
            ("margin", "0")
            ("font-weight", "650")
        ]}
        { Selector = ".blaettern"; Properties = Map [
            ("display", "flex")
            ("gap", "8px")
            ("margin-top", "16px")
        ]}
        { Selector = ".blaettern button"; Properties = Map [
            ("flex", "1")
            ("text-align", "center")
            ("line-height", "1.25")
            ("padding", "11px 8px")
        ]}
        { Selector = ".legende"; Properties = Map [
            ("display", "flex")
            ("gap", "22px")
            ("flex-wrap", "wrap")
            ("margin", "16px 0 0")
            ("font-size", "13.5px")
            ("color", "var(--muted)")
        ]}
        { Selector = ".legende span"; Properties = Map [
            ("display", "inline-flex")
            ("align-items", "center")
            ("gap", "9px")
        ]}
        { Selector = ".strich"; Properties = Map [
            ("width", "30px")
            ("height", "0")
            ("border-top-width", "3px")
            ("border-top-style", "solid")
            ("display", "inline-block")
        ]}
        { Selector = ".fuss"; Properties = Map [
            ("margin", "14px 0 0")
            ("font-size", "13px")
            ("color", "var(--muted)")
            ("max-width", "80ch")
        ]}
        { Selector = ".fehler"; Properties = Map [
            ("padding", "40px")
            ("text-align", "center")
            ("color", "var(--muted)")
        ]}
        { Selector = "a"; Properties = Map [
            ("color", "var(--ac)")
        ]}
    ]
    MediaQueries = [
        { Condition = "(prefers-color-scheme: dark)"; Rules = [{ Selector = ":root"; Properties = Map [("color-scheme", "dark")] }] }
        { Condition = "(max-width:880px)"; Rules = [{ Selector = ".raster"; Properties = Map [("grid-template-columns", "1fr")] }] }
    ]
}

let generateCSS (stylesheet: Stylesheet) : string =
    let formatProperties (properties: Map<string, string>) : string =
        properties
        |> Map.toList
        |> List.map (fun (key, value) -> $"  {key}: {value};")
        |> String.concat "\n"

    let formatRule (rule: CSSRule) : string =
        if rule.Properties.IsEmpty then
            $"{rule.Selector}{{}}"
        else
            $"{rule.Selector}{{\n{formatProperties rule.Properties}\n}}"

    let formatMediaQuery (mq: MediaQuery) : string =
        let rules = mq.Rules |> List.map formatRule |> String.concat "\n"
        $"@media {mq.Condition}{{\n{rules}\n}}"

    let variablesLight = 
        stylesheet.Variables 
        |> List.map (fun v -> $"  {v.Name}:{v.LightValue};") 
        |> String.concat "\n"

    let variablesDark = 
        stylesheet.Variables 
        |> List.map (fun v -> $"         {v.Name}:{v.DarkValue};") 
        |> String.concat "\n"

    let rootRules = stylesheet.Rules |> List.filter (fun r -> r.Selector = ":root")
    let otherRules = stylesheet.Rules |> List.filter (fun r -> r.Selector <> ":root")

    let rootRuleFormatted = 
        match rootRules with
        | [] -> ""
        | [rootRule] -> 
            let props = 
                (rootRule.Properties |> Map.toList |> List.map fst, stylesheet.Variables |> List.map (fun v -> v.Name))
                ||> List.fold (fun acc name -> 
                    match Map.tryFind name rootRule.Properties with
                    | Some value -> (name, value) :: acc
                    | None -> acc)
                |> List.rev
                |> List.map (fun (key, value) -> $"  {key}: {value};")
            $":root{{\n{String.concat "\n" props}\n{variablesLight}\n}}\n"
        | _ -> failwith "Multiple :root rules not supported"

    let otherRulesFormatted = otherRules |> List.map formatRule |> String.concat "\n\n"
    let mediaQueriesFormatted = stylesheet.MediaQueries |> List.map formatMediaQuery |> String.concat "\n\n"

    let header = """/* abstraction-provenance: {"artifact_sha256": "53a49e111e71471caba88613b8b30aa7d1b36d0e3a85061120424c4596cfd917", "source_sha256": "94885729e4ba377ddf2cb9714fce69ca5f9b052fac60946fde97fad90b92060b", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@tiktok-monitor:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

"""

    header + rootRuleFormatted + "\n\n" + otherRulesFormatted + "\n\n" + mediaQueriesFormatted

let writeCSSFile (filePath: string) : unit =
    let stylesheet = createStylesheet()
    let cssContent = generateCSS stylesheet
    File.WriteAllText(filePath, cssContent)

[<EntryPoint>]
let main argv =
    let filePath = 
        match argv with
        | [|path|] -> path
        | _ -> "3d_948857.css"
    
    writeCSSFile filePath
    0
