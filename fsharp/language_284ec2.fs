// abstraction-provenance: {"artifact_sha256": "6f26518842e10080864cdfa7a34765258b06c980d5c7be3c303059064b44e4c7", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "fsharp"}
// language.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/language.css
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO

type CssRule =
    | Selector of string * (string * string) list
    | MediaQuery of string * CssRule list

let generateBaseStyles () : CssRule list =
    [
        Selector("html", [ ("scroll-padding-top", "60px") ])
        Selector("body",
            [ ("font-family", "Arial, sans-serif")
              ("margin", "0")
              ("padding", "0")
              ("background-color", "#fff")
              ("color", "#333") ])
    ]

let generateNavbarStyles () : CssRule list =
    [
        Selector(".navbar",
            [ ("position", "fixed")
              ("top", "0")
              ("width", "100%")
              ("background-color", "#333")
              ("z-index", "1000")
              ("display", "flex")
              ("flex-wrap", "wrap")
              ("align-items", "center")
              ("justify-content", "space-between") ])
        Selector(".navbar-item", [ ("padding", "0.5rem 1rem") ])
        Selector(".navbar-logo",
            [ ("display", "flex")
              ("align-items", "center") ])
        Selector(".navbar-logo img",
            [ ("height", "38px")
              ("width", "52.83px") ])
        Selector(".navbar-logo-tm",
            [ ("font-size", "0.8rem")
              ("margin-left", "0.5rem")
              ("color", "#fff") ])
        Selector(".navbar-menu",
            [ ("display", "flex")
              ("flex-grow", "1")
              ("justify-content", "space-between") ])
        Selector(".navbar-start", [ ("display", "flex"); ("align-items", "center") ])
        Selector(".navbar-end", [ ("display", "flex"); ("align-items", "center") ])
        Selector(".navbar-dropdown",
            [ ("background-color", "#333")
              ("border-radius", "4px")
              ("display", "none")
              ("min-width", "160px")
              ("position", "absolute")
              ("z-index", "1") ])
        Selector(".navbar-dropdown.is-right", [ ("right", "0") ])
        Selector(".navbar-dropdown.is-rounded", [ ("border-radius", "4px") ])
        Selector(".navbar-link:hover + .navbar-dropdown", [ ("display", "block") ])
        Selector(".navbar-dropdown:hover", [ ("display", "block") ])
        Selector(".navbar-divider",
            [ ("background-color", "#666")
              ("border", "none")
              ("height", "1px")
              ("margin", "0.5rem 0") ])
        Selector(".navbar-item.has-dropdown",
            [ ("position", "relative") ])
        Selector(".navbar-item.has-dropdown:hover .navbar-dropdown", [ ("display", "block") ])
    ]

let generateFieldStyles () : CssRule list =
    [
        Selector(".field.has-addons", [ ("display", "flex") ])
        Selector(".control", [ ("position", "relative") ])
        Selector(".input",
            [ ("padding", "0.5rem")
              ("border", "1px solid #ccc")
              ("border-radius", "4px") ])
        Selector(".button",
            [ ("padding", "0.5rem 1rem")
              ("background-color", "#007bff")
              ("color", "white")
              ("border", "none")
              ("border-radius", "4px")
              ("cursor", "pointer") ])
        Selector(".button:hover", [ ("background-color", "#0056b3") ])
    ]

let generateModalStyles () : CssRule list =
    [
        Selector(".modal",
            [ ("display", "none")
              ("position", "fixed")
              ("z-index", "1001")
              ("left", "0")
              ("top", "0")
              ("width", "100%")
              ("height", "100%")
              ("overflow", "auto")
              ("background-color", "rgba(0,0,0,0.4)") ])
        Selector(".modal-background",
            [ ("position", "fixed")
              ("top", "0")
              ("left", "0")
              ("width", "100%")
              ("height", "100%")
              ("background-color", "rgba(0,0,0,0.4)") ])
        Selector(".modal-content",
            [ ("background-color", "#fefefe")
              ("margin", "15% auto")
              ("padding", "20px")
              ("border", "1px solid #888")
              ("width", "80%")
              ("max-width", "600px")
              ("border-radius", "4px") ])
        Selector(".modal-close",
            [ ("color", "#aaa")
              ("float", "right")
              ("font-size", "28px")
              ("font-weight", "bold")
              ("cursor", "pointer") ])
        Selector(".modal-close:hover, .modal-close:focus", [ ("color", "black") ])
    ]

let generateLayoutStyles () : CssRule list =
    [
        Selector(".tile",
            [ ("display", "flex")
              ("flex-wrap", "wrap") ])
        Selector(".tile.is-ancestor", [ ("margin", "0 -0.75rem") ])
        Selector(".tile.is-parent", [ ("padding", "0.75rem") ])
        Selector(".tile.is-2",
            [ ("flex", "none")
              ("width", "16.66667%") ])
        Selector(".tile.is-hidden", [ ("display", "none") ])
        Selector(".section", [ ("padding", "3rem 0") ])
        Selector(".container",
            [ ("max-width", "1200px")
              ("margin", "0 auto")
              ("padding", "0 1rem") ])
        Selector(".columns", [ ("display", "flex"); ("flex-wrap", "wrap") ])
        Selector(".one-col", [ ("width", "100%") ])
    ]

let generateContentStyles () : CssRule list =
    [
        Selector(".page-header",
            [ ("text-align", "center")
              ("padding", "2rem 0") ])
        Selector(".page-title",
            [ ("font-size", "2.5rem")
              ("font-weight", "bold")
              ("margin-bottom", "1rem") ])
        Selector(".page-subtitle",
            [ ("font-size", "1.2rem")
              ("color", "#666") ])
        Selector(".camelia",
            [ ("display", "block")
              ("margin", "2rem auto")
              ("max-width", "300px")
              ("height", "auto") ])
        Selector(".raku-h2",
            [ ("font-size", "2rem")
              ("margin", "2rem 0 1rem 0")
              ("color", "#333") ])
        Selector(".raku-anchor",
            [ ("text-decoration", "none")
              ("color", "#007bff")
              ("margin-left", "0.5rem") ])
        Selector(".raku-anchor:hover", [ ("text-decoration", "underline") ])
    ]

let generateFooterStyles () : CssRule list =
    [
        Selector(".footer",
            [ ("background-color", "#f8f9fa")
              ("padding", "2rem 0")
              ("border-top", "1px solid #dee2e6") ])
        Selector(".level",
            [ ("display", "flex")
              ("justify-content", "space-between")
              ("align-items", "center") ])
        Selector(".level-left", [ ("display", "flex"); ("align-items", "center") ])
        Selector(".level-right", [ ("display", "flex"); ("align-items", "center") ])
        Selector(".level-item", [ ("margin", "0 1rem") ])
    ]

let generateToggleStyles () : CssRule list =
    [
        Selector(".chyronToggle, .centreToggle",
            [ ("display", "inline-block")
              ("position", "relative")
              ("width", "var(--switch-width, 8em)")
              ("height", "2em")
              ("background-color", "#ddd")
              ("border-radius", "1em")
              ("cursor", "pointer") ])
        Selector(".chyronToggle input, .centreToggle input",
            [ ("opacity", "0")
              ("width", "0")
              ("height", "0") ])
        Selector(".chyronToggle .text, .centreToggle .text",
            [ ("position", "absolute")
              ("top", "50%")
              ("left", "50%")
              ("transform", "translate(-50%, -50%)")
              ("font-size", "0.8rem")
              ("font-weight", "bold")
              ("color", "#333") ])
        Selector(".chyronToggle .on, .chyronToggle .off, .centreToggle .on, .centreToggle .off",
            [ ("position", "absolute")
              ("top", "50%")
              ("transform", "translateY(-50%)")
              ("font-size", "0.7rem")
              ("color", "#666") ])
        Selector(".chyronToggle .on, .centreToggle .on", [ ("left", "0.5em") ])
        Selector(".chyronToggle .off, .centreToggle .off", [ ("right", "0.5em") ])
    ]

let generateSearchStyles () : CssRule list =
    [
        Selector(".autoComplete_options", [ ("position", "relative") ])
        Selector(".ss-selected", [ ("font-weight", "bold"); ("color", "#007bff") ])
        Selector(".options-search-controls",
            [ ("display", "flex")
              ("flex-direction", "column")
              ("gap", "1rem") ])
    ]

let generateEditButtonStyles () : CssRule list =
    [
        Selector(".page-edit",
            [ ("position", "absolute")
              ("top", "1rem")
              ("right", "1rem")
              ("z-index", "100") ])
        Selector(".page-edit-button",
            [ ("background-color", "#007bff")
              ("color", "white")
              ("border", "none")
              ("border-radius", "4px")
              ("padding", "0.5rem")
              ("cursor", "pointer")
              ("text-decoration", "none")
              ("display", "inline-block") ])
        Selector(".page-edit-button:hover", [ ("background-color", "#0056b3") ])
        Selector(".icon", [ ("display", "inline-block") ])
    ]

let generateResponsiveStyles () : CssRule =
    let mediaQuery = "screen and (max-width: 768px)"
    let rules =
        [
            Selector(".navbar-menu", [ ("flex-direction", "column") ])
            Selector(".navbar-start", [ ("flex-direction", "column"); ("align-items", "flex-start") ])
            Selector(".navbar-end", [ ("flex-direction", "column"); ("align-items", "flex-start") ])
            Selector(".tile.is-2", [ ("width", "100%") ])
        ]
    MediaQuery(mediaQuery, rules)

let cssRuleToString (rule: CssRule) : string =
    match rule with
    | Selector(selector, properties) ->
        let props =
            properties
            |> List.map (fun (k, v) -> sprintf "    %s: %s;" k v)
            |> String.concat Environment.NewLine
        sprintf "%s {%s}" selector props
    | MediaQuery(query, rules) ->
        let rulesStr =
            rules
            |> List.map cssRuleToString
            |> String.concat Environment.NewLine
        sprintf "@media %s {%s}" query rulesStr

let generateAllStyles () : string =
    let allRules =
        [
            yield! generateBaseStyles()
            yield! generateNavbarStyles()
            yield! generateFieldStyles()
            yield! generateModalStyles()
            yield! generateLayoutStyles()
            yield! generateContentStyles()
            yield! generateFooterStyles()
            yield! generateToggleStyles()
            yield! generateSearchStyles()
            yield! generateEditButtonStyles()
            yield generateResponsiveStyles()
        ]
    allRules
    |> List.map cssRuleToString
    |> String.concat Environment.NewLine

[<EntryPoint>]
let main args =
    let outputFile =
        match args with
        | [| file |] -> file
        | _ ->
            eprintfn "Usage: LanguageCssGenerator <output-file.css>"
            1
            |> exit

    let cssContent = generateAllStyles()
    File.WriteAllText(outputFile, cssContent)
    printfn "CSS file generated: %s" outputFile
    0
