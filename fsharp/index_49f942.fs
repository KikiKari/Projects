// abstraction-provenance: {"artifact_sha256": "b2db4879206526bb898ceca826695ca926e958d58907b3cfdffbf51ebc8031cb", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "fsharp"}
// index.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/index.css
// Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

module IndexCss

open System
open System.IO
open System.Text

type Declaration =
    { Property: string
      Value: string }

type Rule =
    | Style of selector: string * declarations: Declaration list
    | Media of query: string * rules: Rule list

type Section =
    { Comments: string list
      Rules: Rule list }

let decl property value =
    { Property = property; Value = value }

let style selector declarations =
    Style(selector, declarations)

let media query rules =
    Media(query, rules)

let private indent level =
    String(' ', level * 2)

let private renderDeclarations level declarations =
    declarations
    |> List.map (fun d -> sprintf "%s%s: %s;" (indent level) d.Property d.Value)
    |> String.concat "\n"

let rec private renderRule level rule =
    match rule with
    | Style (selector, declarations) ->
        String.concat "\n"
            [ sprintf "%s%s {" (indent level) selector
              renderDeclarations (level + 1) declarations
              sprintf "%s}" (indent level) ]
    | Media (query, rules) ->
        let body =
            rules
            |> List.map (renderRule (level + 1))
            |> String.concat "\n\n"
        String.concat "\n"
            [ sprintf "%s@media %s {" (indent level) query
              body
              sprintf "%s}" (indent level) ]

let private renderSection (section: Section) =
    let comments =
        section.Comments
        |> List.map (fun comment -> sprintf "/* %s */" comment)
        |> String.concat "\n"
    let rules =
        section.Rules
        |> List.map (renderRule 0)
        |> String.concat "\n\n"
    match section.Comments, section.Rules with
    | [], _ -> rules
    | _, [] -> comments
    | _ -> comments + "\n" + rules

let render (sections: Section list) =
    let body =
        sections
        |> List.map renderSection
        |> String.concat "\n\n"
    body + "\n"

let document : Section list =
    [ { Comments =
          [ "abstraction-provenance: {\"artifact_sha256\": \"1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257\", \"source_sha256\": \"e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613\", \"target_language\": \"css\"}"
            "index.html — portiert nach css"
            "Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html"
            "auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html"
            "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py" ]
        Rules = [] }

      { Comments = [ "Allgemeine Stilrichtlinien" ]
        Rules =
          [ style "body"
                [ decl "font-family" "Arial, sans-serif"
                  decl "margin" "0"
                  decl "padding" "0"
                  decl "background-color" "#f8f8f8"
                  decl "color" "#333" ] ] }

      { Comments = [ "Header-Bereich" ]
        Rules =
          [ style ".header-wrapper"
                [ decl "background-color" "#333"
                  decl "color" "white"
                  decl "padding" "10px 20px"
                  decl "box-shadow" "0 2px 4px rgba(0,0,0,0.1)" ]
            style ".header"
                [ decl "display" "flex"
                  decl "justify-content" "space-between"
                  decl "align-items" "center"
                  decl "max-width" "1200px"
                  decl "margin" "0 auto" ]
            style ".headertitle a"
                [ decl "color" "white"
                  decl "text-decoration" "none"
                  decl "font-size" "1.5em"
                  decl "font-weight" "bold" ]
            style ".rel a"
                [ decl "color" "white"
                  decl "text-decoration" "none"
                  decl "padding" "5px 10px"
                  decl "border" "1px solid #555"
                  decl "border-radius" "3px"
                  decl "transition" "background-color 0.3s" ]
            style ".rel a:hover"
                [ decl "background-color" "#555" ] ] }

      { Comments = [ "Hauptinhalt" ]
        Rules =
          [ style ".content-wrapper"
                [ decl "max-width" "1200px"
                  decl "margin" "20px auto"
                  decl "padding" "0 20px"
                  decl "display" "flex"
                  decl "gap" "20px" ] ] }

      { Comments = [ "Sidebar" ]
        Rules =
          [ style ".sidebar"
                [ decl "width" "250px"
                  decl "background-color" "#fff"
                  decl "padding" "15px"
                  decl "border-radius" "5px"
                  decl "box-shadow" "0 1px 3px rgba(0,0,0,0.1)"
                  decl "height" "fit-content" ]
            style ".sidebar h3"
                [ decl "margin-top" "0"
                  decl "color" "#333"
                  decl "border-bottom" "1px solid #eee"
                  decl "padding-bottom" "5px" ]
            style ".sidebar ul"
                [ decl "list-style-type" "none"
                  decl "padding-left" "0" ]
            style ".sidebar li"
                [ decl "margin" "5px 0" ]
            style ".sidebar a"
                [ decl "text-decoration" "none"
                  decl "color" "#0066cc" ]
            style ".sidebar a:hover"
                [ decl "text-decoration" "underline" ]
            style ".sidebar .caption"
                [ decl "font-weight" "bold"
                  decl "margin-top" "20px" ] ] }

      { Comments = [ "Dokumentenbereich" ]
        Rules =
          [ style ".document"
                [ decl "flex" "1"
                  decl "background-color" "#fff"
                  decl "padding" "20px"
                  decl "border-radius" "5px"
                  decl "box-shadow" "0 1px 3px rgba(0,0,0,0.1)" ]
            style ".document h1, .document h2, .document h3"
                [ decl "color" "#333" ]
            style ".document p"
                [ decl "line-height" "1.6" ]
            style ".document ul"
                [ decl "line-height" "1.6" ]
            style ".document a"
                [ decl "color" "#0066cc"
                  decl "text-decoration" "none" ]
            style ".document a:hover"
                [ decl "text-decoration" "underline" ]
            style ".document .headerlink"
                [ decl "visibility" "hidden"
                  decl "font-size" "0.8em"
                  decl "margin-left" "5px" ]
            style ".document h1:hover .headerlink, .document h2:hover .headerlink, .document h3:hover .headerlink"
                [ decl "visibility" "visible" ] ] }

      { Comments = [ "Suchbereich in der Sidebar" ]
        Rules =
          [ style ".sidebar .search"
                [ decl "margin-top" "20px" ]
            style ".sidebar .search input[type=\"text\"]"
                [ decl "width" "100%"
                  decl "padding" "8px"
                  decl "margin-top" "5px"
                  decl "box-sizing" "border-box"
                  decl "border" "1px solid #ccc"
                  decl "border-radius" "3px" ]
            style ".sidebar .search input[type=\"submit\"]"
                [ decl "width" "100%"
                  decl "padding" "8px"
                  decl "margin-top" "10px"
                  decl "background-color" "#0066cc"
                  decl "color" "white"
                  decl "border" "none"
                  decl "border-radius" "3px"
                  decl "cursor" "pointer" ]
            style ".sidebar .search input[type=\"submit\"]:hover"
                [ decl "background-color" "#0052a3" ] ] }

      { Comments = [ "Footer-Bereich" ]
        Rules =
          [ style ".footer-wrapper"
                [ decl "background-color" "#333"
                  decl "color" "white"
                  decl "padding" "20px 0"
                  decl "margin-top" "40px" ]
            style ".footer"
                [ decl "max-width" "1200px"
                  decl "margin" "0 auto"
                  decl "padding" "0 20px"
                  decl "display" "flex"
                  decl "justify-content" "space-between"
                  decl "align-items" "center" ]
            style ".footer a"
                [ decl "color" "white"
                  decl "text-decoration" "none" ]
            style ".footer a:hover"
                [ decl "text-decoration" "underline" ] ] }

      { Comments = [ "Responsive Design" ]
        Rules =
          [ media "(max-width: 768px)"
                [ style ".content-wrapper"
                      [ decl "flex-direction" "column" ]
                  style ".sidebar"
                      [ decl "width" "100%" ]
                  style ".header"
                      [ decl "flex-direction" "column"
                        decl "text-align" "center" ]
                  style ".rel"
                      [ decl "margin-top" "10px" ] ] ] } ]

[<EntryPoint>]
let main argv =
    match argv with
    | [| path |] ->
        let css = render document
        File.WriteAllText(path, css, UTF8Encoding(false))
        0
    | _ ->
        eprintfn "Aufruf: IndexCss <ausgabedatei>"
        1
