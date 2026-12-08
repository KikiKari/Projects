// abstraction-provenance: {"artifact_sha256": "aa73c8dcda72ec14496827444ba7700da64a0a2e52537b2e0d5fb03cbe836996", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "fsharp"}
// artifact_template.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/artifact_template.css
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

module ArtifactTemplate

open System
open System.IO
open System.Text

// Einzelne CSS-Deklaration (Eigenschaft : Wert)
type Decl =
    { Prop : string
      Value : string }

// Knoten des Stylesheets: Kommentar, Regel oder Keyframes-At-Regel
type CssNode =
    | Comment of string
    | Style of selector : string * decls : Decl list
    | Keyframes of name : string * frames : (string * Decl list) list

let d prop value : Decl = { Prop = prop; Value = value }

let private appendDecl (sb : StringBuilder) (indent : string) (decl : Decl) =
    sb.Append(indent).Append(decl.Prop).Append(':').Append(decl.Value).Append(";\n") |> ignore

// Serialisiert die Knotenliste zu gueltigem CSS
let render (nodes : CssNode list) : string =
    let sb = StringBuilder()
    for node in nodes do
        match node with
        | Comment text ->
            sb.Append("/* ").Append(text).Append(" */\n") |> ignore
        | Style (selector, decls) ->
            sb.Append(selector).Append("{\n") |> ignore
            decls |> List.iter (appendDecl sb "  ")
            sb.Append("}\n") |> ignore
        | Keyframes (name, frames) ->
            sb.Append("@keyframes ").Append(name).Append("{\n") |> ignore
            for (stop, decls) in frames do
                sb.Append("  ").Append(stop).Append("{\n") |> ignore
                decls |> List.iter (appendDecl sb "    ")
                sb.Append("  }\n") |> ignore
            sb.Append("}\n") |> ignore
    sb.ToString()

// Das vollstaendige Stylesheet als strukturierte Knotenliste
let document : CssNode list =
    [ Comment "abstraction-provenance: {\"artifact_sha256\": \"52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba\", \"source_sha256\": \"16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0\", \"target_language\": \"css\"}"
      Comment "artifact_template.html — portiert nach css"
      Comment "Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html"
      Comment "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"

      Style (":root",
             [ d "--bg" "#ffffff"
               d "--soft" "#f6f7f9"
               d "--line" "#e3e6ea"
               d "--text" "#16191d"
               d "--muted" "#6b7280"
               d "--accent" "#2481cc"
               d "--accent-soft" "#e8f2fb"
               d "--discord" "#5865f2"
               d "--discord-soft" "#eceefe"
               d "--ok" "#15803d"
               d "--ok-soft" "#e7f6ec"
               d "--err" "#b91c1c"
               d "--err-soft" "#fdeceb"
               d "--warn" "#b45309"
               d "--warn-soft" "#fdf3e3"
               d "color-scheme" "light" ])

      Style ("*", [ d "box-sizing" "border-box" ])

      Style ("body",
             [ d "margin" "0"
               d "background" "var(--bg)"
               d "color" "var(--text)"
               d "font" "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif" ])

      Style (".wrap",
             [ d "max-width" "940px"
               d "margin" "0 auto"
               d "padding" "4px 2px 40px" ])

      Style ("h1",
             [ d "font-size" "20px"
               d "margin" "0 0 4px" ])

      Style ("h2",
             [ d "font-size" "14px"
               d "margin" "26px 0 10px"
               d "text-transform" "uppercase"
               d "letter-spacing" ".05em"
               d "color" "var(--muted)"
               d "font-weight" "650" ])

      Style (".sub",
             [ d "color" "var(--muted)"
               d "font-size" "13px"
               d "margin" "0 0 12px" ])

      Style (".bar",
             [ d "display" "flex"
               d "gap" "8px"
               d "flex-wrap" "wrap"
               d "align-items" "center"
               d "margin" "12px 0 6px" ])

      Style ("select,input",
             [ d "font" "inherit"
               d "border" "1px solid var(--line)"
               d "border-radius" "8px"
               d "padding" "7px 10px"
               d "background" "var(--bg)"
               d "color" "var(--text)" ])

      Style ("button",
             [ d "font" "inherit"
               d "font-weight" "600"
               d "border" "1px solid var(--line)"
               d "background" "var(--bg)"
               d "color" "var(--text)"
               d "border-radius" "8px"
               d "padding" "7px 13px"
               d "cursor" "pointer" ])

      Style ("button.primary",
             [ d "background" "var(--accent)"
               d "border-color" "var(--accent)"
               d "color" "#fff" ])

      Style ("button:disabled",
             [ d "opacity" ".55"
               d "cursor" "default" ])

      Style (".live",
             [ d "display" "inline-flex"
               d "align-items" "center"
               d "gap" "7px"
               d "font-size" "12.5px"
               d "color" "var(--muted)"
               d "font-weight" "600" ])

      Style (".dot",
             [ d "width" "9px"
               d "height" "9px"
               d "border-radius" "50%"
               d "background" "var(--ok)"
               d "animation" "pulse 1.8s infinite" ])

      Style (".dot.paused",
             [ d "background" "var(--muted)"
               d "animation" "none" ])

      Style (".dot.err",
             [ d "background" "var(--err)"
               d "animation" "none" ])

      Keyframes ("pulse",
                 [ ("0%,100%", [ d "opacity" "1" ])
                   ("50%", [ d "opacity" ".3" ]) ])

      Style (".chips",
             [ d "display" "flex"
               d "gap" "6px"
               d "flex-wrap" "wrap"
               d "margin" "8px 0 4px" ])

      Style (".chip",
             [ d "font-size" "11.5px"
               d "padding" "3px 9px"
               d "border-radius" "99px"
               d "background" "var(--ok-soft)"
               d "color" "var(--ok)"
               d "font-weight" "650" ])

      Style (".chip.off",
             [ d "background" "var(--soft)"
               d "color" "var(--muted)" ])

      Style (".chip.mode",
             [ d "background" "var(--accent-soft)"
               d "color" "var(--accent)" ])

      Style (".chip.warn",
             [ d "background" "var(--warn-soft)"
               d "color" "var(--warn)" ])

      Style (".card",
             [ d "border" "1px solid var(--line)"
               d "border-radius" "12px"
               d "padding" "14px 16px"
               d "margin-bottom" "10px" ])

      Style (".head",
             [ d "display" "flex"
               d "gap" "11px"
               d "align-items" "flex-start" ])

      Style (".avatar",
             [ d "width" "38px"
               d "height" "38px"
               d "border-radius" "50%"
               d "object-fit" "cover"
               d "background" "var(--soft)"
               d "flex" "none" ])

      Style (".title",
             [ d "font-weight" "650"
               d "font-size" "15px"
               d "display" "flex"
               d "gap" "7px"
               d "align-items" "center"
               d "flex-wrap" "wrap" ])

      Style (".meta",
             [ d "color" "var(--muted)"
               d "font-size" "12.5px"
               d "margin-top" "2px" ])

      Style (".desc",
             [ d "font-size" "13.5px"
               d "margin-top" "7px"
               d "white-space" "pre-wrap" ])

      Style (".tag",
             [ d "font-size" "11px"
               d "padding" "2px 7px"
               d "border-radius" "5px"
               d "background" "var(--soft)"
               d "color" "var(--muted)"
               d "font-weight" "650" ])

      Style (".tag.tg",
             [ d "background" "var(--accent-soft)"
               d "color" "var(--accent)" ])

      Style (".tag.dc",
             [ d "background" "var(--discord-soft)"
               d "color" "var(--discord)" ])

      Style (".tag.ok",
             [ d "background" "var(--ok-soft)"
               d "color" "var(--ok)" ])

      Style (".tag.no",
             [ d "background" "var(--err-soft)"
               d "color" "var(--err)" ])

      Style (".score",
             [ d "font-variant-numeric" "tabular-nums"
               d "font-size" "11.5px"
               d "color" "var(--muted)"
               d "border" "1px solid var(--line)"
               d "border-radius" "5px"
               d "padding" "1px 6px" ])

      Style (".stream",
             [ d "max-height" "430px"
               d "overflow" "auto"
               d "border" "1px solid var(--line)"
               d "border-radius" "10px"
               d "padding" "4px 12px"
               d "margin-top" "11px"
               d "background" "var(--soft)" ])

      Style (".post",
             [ d "border-left" "3px solid var(--accent-soft)"
               d "padding" "6px 0 6px 11px"
               d "margin" "9px 0"
               d "background" "var(--bg)"
               d "border-radius" "0 6px 6px 0"
               d "padding-right" "8px" ])

      Style (".post.fresh",
             [ d "border-left-color" "var(--ok)"
               d "background" "#f3fbf5" ])

      Style (".when",
             [ d "color" "var(--muted)"
               d "font-size" "12px" ])

      Style (".txt",
             [ d "font-size" "13.5px"
               d "white-space" "pre-wrap"
               d "margin-top" "3px"
               d "word-break" "break-word" ])

      Style (".reac",
             [ d "font-size" "12px"
               d "color" "var(--muted)"
               d "margin-top" "4px" ])

      Style (".new-badge",
             [ d "background" "var(--ok)"
               d "color" "#fff"
               d "font-size" "10.5px"
               d "font-weight" "700"
               d "padding" "1px 6px"
               d "border-radius" "4px"
               d "margin-left" "6px" ])

      Style (".empty",
             [ d "color" "var(--muted)"
               d "border" "1px dashed var(--line)"
               d "border-radius" "10px"
               d "padding" "16px"
               d "text-align" "center"
               d "font-size" "13.5px" ])

      Style (".errbox",
             [ d "background" "var(--err-soft)"
               d "border" "1px solid #f5c6c2"
               d "color" "var(--err)"
               d "padding" "9px 12px"
               d "border-radius" "8px"
               d "font-size" "13px"
               d "margin-top" "8px" ])

      Style (".note",
             [ d "background" "var(--soft)"
               d "border" "1px solid var(--line)"
               d "border-radius" "10px"
               d "padding" "12px 14px"
               d "font-size" "13.5px"
               d "color" "var(--muted)"
               d "margin-top" "18px" ])

      Style (".note b",
             [ d "color" "var(--text)" ])

      Style ("code",
             [ d "background" "var(--soft)"
               d "padding" "1px 5px"
               d "border-radius" "4px"
               d "font-size" "12.5px"
               d "font-family" "ui-monospace,SFMono-Regular,Menlo,monospace" ])

      Style ("a",
             [ d "color" "var(--accent)"
               d "text-decoration" "none" ])

      Style ("a:hover",
             [ d "text-decoration" "underline" ])

      Style ("details",
             [ d "margin-top" "20px"
               d "border" "1px solid var(--line)"
               d "border-radius" "12px"
               d "padding" "12px 14px" ])

      Style ("summary",
             [ d "cursor" "pointer"
               d "font-weight" "650"
               d "font-size" "14px" ]) ]

[<EntryPoint>]
let main argv =
    let path =
        if argv.Length > 0 then argv.[0]
        else "artifact_template.css"

    let css = render document
    File.WriteAllText(path, css, UTF8Encoding(false))
    printfn "geschrieben: %s (%d Bytes)" path (Encoding.UTF8.GetByteCount(css))
    0
