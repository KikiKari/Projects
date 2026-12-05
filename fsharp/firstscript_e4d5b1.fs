// abstraction-provenance: {"artifact_sha256": "ff0e0785dfef1ab83970c487e08b7a909ac8dc847682cabc07211861eef36a5e", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "fsharp"}
// firstscript.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/firstscript.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

module FirstScriptCssGenerator

open System
open System.IO

type CssRule =
    { Selector: string
      Properties: (string * string) list }

type CssDocument = CssRule list

let generateCss (rules: CssDocument) =
    let formatProperty (name, value) = sprintf "  %s: %s;" name value
    let formatRule rule =
        [ sprintf "%s {" rule.Selector
          rule.Properties |> List.map formatProperty |> String.concat "\n"
          "}" ]
        |> String.concat "\n"
    rules |> List.map formatRule |> String.concat "\n\n"

let writeCssToFile filePath (rules: CssDocument) =
    let cssContent = generateCss rules
    File.WriteAllText(filePath, cssContent)

[<EntryPoint>]
let main argv =
    let rules =
        [ { Selector = "body"
            Properties = [ ("margin", "0")
                           ("padding", "0")
                           ("font-family", "sans-serif") ] }
          { Selector = ".header-wrapper"
            Properties = [ ("role", "banner") ] }
          { Selector = ".header"
            Properties = [ ("display", "flex")
                           ("justify-content", "space-between")
                           ("align-items", "center")
                           ("padding", "10px") ] }
          { Selector = ".headertitle a"
            Properties = [ ("text-decoration", "none")
                           ("color", "inherit") ] }
          { Selector = ".rel"
            Properties = [ ("role", "navigation")
                           ("aria-label", "related navigation") ] }
          { Selector = ".content-wrapper"
            Properties = [ ("display", "flex") ] }
          { Selector = ".content"
            Properties = [ ("display", "flex") ] }
          { Selector = ".sidebar"
            Properties = [ ("width", "250px")
                           ("padding", "20px") ] }
          { Selector = ".sidebar h3"
            Properties = [ ("margin-top", "1.5em") ] }
          { Selector = ".sidebar ul"
            Properties = [ ("list-style-type", "none")
                           ("padding-left", "0") ] }
          { Selector = ".sidebar li"
            Properties = [ ("margin-bottom", "5px") ] }
          { Selector = ".sidebar .toctree-l1 a"
            Properties = [ ("text-decoration", "none") ] }
          { Selector = ".sidebar .toctree-l1.current a"
            Properties = [ ("font-weight", "bold") ] }
          { Selector = ".sidebar .caption"
            Properties = [ ("role", "heading")
                           ("font-weight", "bold")
                           ("margin-top", "20px") ] }
          { Selector = ".search"
            Properties = [ ("margin-top", "10px") ] }
          { Selector = ".search input[type=\"text\"]"
            Properties = [ ("width", "100%")
                           ("box-sizing", "border-box") ] }
          { Selector = ".document"
            Properties = [ ("flex-grow", "1")
                           ("padding", "20px") ] }
          { Selector = ".documentwrapper"
            Properties = [ ("display", "flex") ] }
          { Selector = ".bodywrapper"
            Properties = [ ("flex-grow", "1") ] }
          { Selector = ".body"
            Properties = [ ("role", "main") ] }
          { Selector = ".section"
            Properties = [ ("margin-bottom", "30px") ] }
          { Selector = ".section h1"
            Properties = [ ("border-bottom", "1px solid #ccc")
                           ("padding-bottom", "10px") ] }
          { Selector = ".highlight-default"
            Properties = [ ("background-color", "#f5f5f5")
                           ("padding", "10px")
                           ("overflow-x", "auto") ] }
          { Selector = ".highlight pre"
            Properties = [ ("margin", "0")
                           ("white-space", "pre") ] }
          { Selector = ".footer-wrapper"
            Properties = [ ("clear", "both") ] }
          { Selector = ".footer"
            Properties = [ ("display", "flex")
                           ("justify-content", "space-between")
                           ("align-items", "center")
                           ("padding", "10px")
                           ("border-top", "1px solid #ccc") ] }
          { Selector = ".footer .left"
            Properties = [ ("flex", "1") ] }
          { Selector = ".footer .right"
            Properties = [ ("flex", "1")
                           ("text-align", "right") ] }
          { Selector = ".clearer"
            Properties = [ ("clear", "both") ] } ]

    let outputPath =
        match argv with
        | [| path |] -> path
        | _ -> "firstscript.css"

    writeCssToFile outputPath rules
    0
