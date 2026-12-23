// abstraction-provenance: {"artifact_sha256": "f6f27411691bc3cbee505a271d7f530ecdc7db53170ab159f48eb4ad59e20f2f", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "fsharp"}
// 3d_f358b1.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_f358b1.css
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

type Property = { Name: string; Value: string }

type Selector =
    | Element of string
    | Class of string
    | Id of string
    | Universal
    | PseudoClass of Selector * string
    | PseudoElement of Selector * string
    | Attribute of Selector * string * string option
    | Combinator of Selector * CombinatorType * Selector
    | Group of Selector list
    with
    override this.ToString() =
        match this with
        | Element tag -> tag
        | Class name -> "." + name
        | Id name -> "#" + name
        | Universal -> "*"
        | PseudoClass (s, pc) -> s.ToString() + ":" + pc
        | PseudoElement (s, pe) -> s.ToString() + "::" + pe
        | Attribute (s, attr, value) ->
            s.ToString() + "[" + attr + (match value with Some v -> "=\"" + v + "\"" | None -> "") + "]"
        | Combinator (a, ct, b) ->
            let op = match ct with
                     | Descendant -> " "
                     | Child -> " > "
                     | AdjacentSibling -> " + "
                     | GeneralSibling -> " ~ "
            a.ToString() + op + b.ToString()
        | Group selectors -> String.Join(", ", selectors |> List.map (fun s -> s.ToString()))

and CombinatorType = Descendant | Child | AdjacentSibling | GeneralSibling

type Rule = { Selector: Selector; Properties: Property list }

type AtRule =
    | MediaQuery of string * Rule list
    | Supports of string * Rule list
    | Keyframes of string * (string * Property list) list
    | FontFace of Property list
    | Custom of string * string

type StyleSheet = { Rules: Rule list; AtRules: AtRule list }

module Css =
    let prop name value = { Name = name; Value = value }
    let props = List.map (fun (n, v) -> prop n v)

    let elem tag = Element tag
    let cls name = Class name
    let id name = Id name
    let univ = Universal
    let pseudoClass sel pc = PseudoClass (sel, pc)
    let pseudoElement sel pe = PseudoElement (sel, pe)
    let attr sel name value = Attribute (sel, name, value)
    let descendant a b = Combinator (a, Descendant, b)
    let child a b = Combinator (a, Child, b)
    let adjacent a b = Combinator (a, AdjacentSibling, b)
    let sibling a b = Combinator (a, GeneralSibling, b)
    let group selectors = Group selectors

    let rule sel props = { Selector = sel; Properties = props }

    let media query rules = MediaQuery (query, rules)
    let supports condition rules = Supports (condition, rules)
    let keyframes name frames = Keyframes (name, frames)
    let fontFace props = FontFace props
    let custom name content = Custom (name, content)

    let sheet rules atRules = { Rules = rules; AtRules = atRules }

    let renderProperty (p: Property) = sprintf "  %s: %s;" p.Name p.Value

    let renderRule (r: Rule) =
        let sel = r.Selector.ToString()
        let props = r.Properties |> List.map renderProperty |> String.concat "\n"
        sprintf "%s {\n%s\n}" sel props

    let renderAtRule (ar: AtRule) =
        match ar with
        | MediaQuery (query, rules) ->
            let body = rules |> List.map renderRule |> String.concat "\n\n"
            sprintf "@media %s {\n%s\n}" query body
        | Supports (condition, rules) ->
            let body = rules |> List.map renderRule |> String.concat "\n\n"
            sprintf "@supports %s {\n%s\n}" condition body
        | Keyframes (name, frames) ->
            let body = frames |> List.map (fun (sel, props) ->
                let p = props |> List.map renderProperty |> String.concat "\n"
                sprintf "%s {\n%s\n}" sel p) |> String.concat "\n\n"
            sprintf "@keyframes %s {\n%s\n}" name body
        | FontFace props ->
            let body = props |> List.map renderProperty |> String.concat "\n"
            sprintf "@font-face {\n%s\n}" body
        | Custom (name, content) ->
            sprintf "@%s %s" name content

    let render (ss: StyleSheet) =
        let rulesStr = ss.Rules |> List.map renderRule |> String.concat "\n\n"
        let atRulesStr = ss.AtRules |> List.map renderAtRule |> String.concat "\n\n"
        [rulesStr; atRulesStr] |> List.filter (fun s -> s <> "") |> String.concat "\n\n"

let buildStylesheet () =
    let rootVars = [
        "--bg", "#fbfaf7"
        "--panel", "#fff"
        "--line", "#e6e3dc"
        "--text", "#16191d"
        "--muted", "#5f6773"
        "--ac", "#2481cc"
        "--buehne", "#0e1420"
        "--buehne-line", "#1d2739"
        "color-scheme", "light"
    ]

    let darkVars = [
        "--bg", "#0f1115"
        "--panel", "#171a21"
        "--line", "#262b36"
        "--text", "#f2f4f8"
        "--muted", "#9aa3b2"
        "color-scheme", "dark"
    ]

    let baseRules = [
        Css.rule Css.univ [Css.prop "box-sizing" "border-box"]

        Css.rule (Css.elem "body") [
            Css.prop "margin" "0"
            Css.prop "background" "var(--bg)"
            Css.prop "color" "var(--text)"
            Css.prop "font" "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
        ]

        Css.rule (Css.cls "wrap") [
            Css.prop "max-width" "1240px"
            Css.prop "margin" "0 auto"
            Css.prop "padding" "34px 22px 60px"
        ]

        Css.rule (Css.cls "technik") [
            Css.prop "font-size" "12px"
            Css.prop "font-weight" "700"
            Css.prop "letter-spacing" ".1em"
            Css.prop "text-transform" "uppercase"
            Css.prop "color" "var(--ac)"
            Css.prop "margin" "0 0 10px"
        ]

        Css.rule (Css.elem "h1") [
            Css.prop "font-size" "clamp(30px,5vw,52px)"
            Css.prop "line-height" "1.05"
            Css.prop "margin" "0 0 14px"
            Css.prop "letter-spacing" "-.03em"
        ]

        Css.rule (Css.cls "lede") [
            Css.prop "font-size" "16.5px"
            Css.prop "color" "var(--muted)"
            Css.prop "max-width" "62ch"
            Css.prop "margin" "0 0 26px"
        ]

        Css.rule (Css.cls "raster") [
            Css.prop "display" "grid"
            Css.prop "grid-template-columns" "minmax(0,1fr) 288px"
            Css.prop "gap" "18px"
            Css.prop "align-items" "start"
        ]

        Css.rule (Css.cls "buehne") [
            Css.prop "position" "relative"
            Css.prop "background" "var(--buehne)"
            Css.prop "border-radius" "14px"
            Css.prop "overflow" "hidden"
            Css.prop "min-height" "520px"
            Css.prop "aspect-ratio" "16/11"
        ]

        Css.rule (Css.descendant (Css.cls "buehne") (Css.elem "canvas")) [
            Css.prop "display" "block"
            Css.prop "width" "100%"
            Css.prop "height" "100%"
        ]

        Css.rule (Css.cls "knoepfe") [
            Css.prop "position" "absolute"
            Css.prop "top" "14px"
            Css.prop "right" "14px"
            Css.prop "display" "flex"
            Css.prop "gap" "8px"
            Css.prop "z-index" "2"
        ]

        Css.rule (Css.elem "button") [
            Css.prop "font" "inherit"
            Css.prop "font-size" "14px"
            Css.prop "font-weight" "650"
            Css.prop "padding" "9px 14px"
            Css.prop "border-radius" "9px"
            Css.prop "border" "1px solid var(--line)"
            Css.prop "background" "var(--panel)"
            Css.prop "color" "var(--text)"
            Css.prop "cursor" "pointer"
        ]

        Css.rule (Css.pseudoClass (Css.elem "button") "hover") [
            Css.prop "border-color" "var(--ac)"
        ]

        Css.rule (Css.attr (Css.elem "button") "aria-pressed" (Some "true")) [
            Css.prop "background" "var(--ac)"
            Css.prop "border-color" "var(--ac)"
            Css.prop "color" "#fff"
        ]

        Css.rule (Css.cls "karte") [
            Css.prop "background" "var(--panel)"
            Css.prop "border" "1px solid var(--line)"
            Css.prop "border-radius" "14px"
            Css.prop "padding" "20px"
        ]

        Css.rule (Css.descendant (Css.cls "karte") (Css.elem "h2")) [
            Css.prop "font-size" "11px"
            Css.prop "font-weight" "700"
            Css.prop "letter-spacing" ".09em"
            Css.prop "text-transform" "uppercase"
            Css.prop "color" "var(--muted)"
            Css.prop "margin" "0 0 12px"
        ]

        Css.rule (Css.descendant (Css.cls "karte") (Css.elem "h3")) [
            Css.prop "font-size" "23px"
            Css.prop "margin" "0 0 4px"
            Css.prop "letter-spacing" "-.02em"
        ]

        Css.rule (Css.descendant (Css.cls "karte") (Css.cls "sub")) [
            Css.prop "color" "var(--muted)"
            Css.prop "margin" "0 0 18px"
            Css.prop "font-size" "14.5px"
        ]

        Css.rule (Css.cls "feld") [
            Css.prop "border-top" "1px solid var(--line)"
            Css.prop "padding" "12px 0 0"
            Css.prop "margin" "0 0 12px"
        ]

        Css.rule (Css.descendant (Css.cls "feld") (Css.elem "dt")) [
            Css.prop "font-size" "11px"
            Css.prop "font-weight" "700"
            Css.prop "letter-spacing" ".08em"
            Css.prop "text-transform" "uppercase"
            Css.prop "color" "var(--muted)"
            Css.prop "margin" "0 0 3px"
        ]

        Css.rule (Css.descendant (Css.cls "feld") (Css.elem "dd")) [
            Css.prop "margin" "0"
            Css.prop "font-weight" "650"
        ]

        Css.rule (Css.cls "blaettern") [
            Css.prop "display" "flex"
            Css.prop "gap" "8px"
            Css.prop "margin-top" "16px"
        ]

        Css.rule (Css.descendant (Css.cls "blaettern") (Css.elem "button")) [
            Css.prop "flex" "1"
            Css.prop "text-align" "center"
            Css.prop "line-height" "1.25"
            Css.prop "padding" "11px 8px"
        ]

        Css.rule (Css.cls "legende") [
            Css.prop "display" "flex"
            Css.prop "gap" "22px"
            Css.prop "flex-wrap" "wrap"
            Css.prop "margin" "16px 0 0"
            Css.prop "font-size" "13.5px"
            Css.prop "color" "var(--muted)"
        ]

        Css.rule (Css.descendant (Css.cls "legende") (Css.elem "span")) [
            Css.prop "display" "inline-flex"
            Css.prop "align-items" "center"
            Css.prop "gap" "9px"
        ]

        Css.rule (Css.cls "strich") [
            Css.prop "width" "30px"
            Css.prop "height" "0"
            Css.prop "border-top-width" "3px"
            Css.prop "border-top-style" "solid"
            Css.prop "display" "inline-block"
        ]

        Css.rule (Css.cls "fuss") [
            Css.prop "margin" "14px 0 0"
            Css.prop "font-size" "13px"
            Css.prop "color" "var(--muted)"
            Css.prop "max-width" "80ch"
        ]

        Css.rule (Css.cls "fehler") [
            Css.prop "padding" "40px"
            Css.prop "text-align" "center"
            Css.prop "color" "var(--muted)"
        ]

        Css.rule (Css.elem "a") [
            Css.prop "color" "var(--ac)"
        ]
    ]

    let rootRule = Css.rule (Css.pseudoClass Css.univ "root") (rootVars |> List.map (fun (n, v) -> Css.prop n v))
    let darkMedia = Css.media "(prefers-color-scheme: dark)" [
        Css.rule (Css.pseudoClass Css.univ "root") (darkVars |> List.map (fun (n, v) -> Css.prop n v))
    ]
    let responsiveMedia = Css.media "(max-width: 880px)" [
        Css.rule (Css.cls "raster") [
            Css.prop "grid-template-columns" "1fr"
        ]
    ]

    Css.sheet (rootRule :: baseRules) [darkMedia; responsiveMedia]

[<EntryPoint>]
let main argv =
    let outputPath =
        match argv with
        | [| path |] -> path
        | _ -> "3d_f358b1.generated.css"

    let stylesheet = buildStylesheet ()
    let css = Css.render stylesheet

    let header = "/* abstraction-provenance: {\"artifact_sha256\": \"b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6\", \"source_sha256\": \"f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9\", \"target_language\": \"css\"} */\n/* 3d.html — portiert nach css */\n/* Quelle: html, Projects@Telegram-Monitor:public/3d.html */\n/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n"

    File.WriteAllText(outputPath, header + css, Encoding.UTF8)
    printfn "Generated %s" outputPath
    0
