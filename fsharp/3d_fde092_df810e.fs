// abstraction-provenance: {"artifact_sha256": "71a938958bec16fd79036645054da65ab682f36525f93edb0986498d0ad73c0e", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "fsharp"}
// 3d_fde092.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/3d_fde092.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

// Ein minimales CSS-Modell: Kommentare, Regeln und Media-Queries.
type Decl = { Prop: string; Value: string }

type Node =
    | Comment of string
    | Rule of string * Decl list
    | Media of string * Node list

let d prop value = { Prop = prop; Value = value }
let r selector decls = Rule(selector, decls)

// Das Dokument als Struktur, nicht als Zeichenkette.
let stylesheet : Node list =
    [ Comment "abstraction-provenance: {\"artifact_sha256\": \"2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057\", \"source_sha256\": \"fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4\", \"target_language\": \"css\"}"
      Comment "3d.html — portiert nach css"
      Comment "Quelle: html, Projects@secret-vault-public:public/3d.html"
      Comment "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"

      r ":root"
        [ d "--bg" "#fbfaf7"
          d "--panel" "#fff"
          d "--line" "#e6e3dc"
          d "--text" "#16191d"
          d "--muted" "#5f6773"
          d "--ac" "#5b5bd6"
          d "--buehne" "#0e1420"
          d "--buehne-line" "#1d2739"
          d "color-scheme" "light" ]

      Media("(prefers-color-scheme: dark)",
            [ r ":root"
                [ d "--bg" "#0f1115"
                  d "--panel" "#171a21"
                  d "--line" "#262b36"
                  d "--text" "#f2f4f8"
                  d "--muted" "#9aa3b2"
                  d "color-scheme" "dark" ] ])

      r "*" [ d "box-sizing" "border-box" ]

      r "body"
        [ d "margin" "0"
          d "background" "var(--bg)"
          d "color" "var(--text)"
          d "font" "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif" ]

      r ".wrap"
        [ d "max-width" "1240px"
          d "margin" "0 auto"
          d "padding" "34px 22px 60px" ]

      r ".technik"
        [ d "font-size" "12px"
          d "font-weight" "700"
          d "letter-spacing" ".1em"
          d "text-transform" "uppercase"
          d "color" "var(--ac)"
          d "margin" "0 0 10px" ]

      r "h1"
        [ d "font-size" "clamp(30px,5vw,52px)"
          d "line-height" "1.05"
          d "margin" "0 0 14px"
          d "letter-spacing" "-.03em" ]

      r ".lede"
        [ d "font-size" "16.5px"
          d "color" "var(--muted)"
          d "max-width" "62ch"
          d "margin" "0 0 26px" ]

      r ".raster"
        [ d "display" "grid"
          d "grid-template-columns" "minmax(0,1fr) 288px"
          d "gap" "18px"
          d "align-items" "start" ]

      Media("(max-width:880px)",
            [ r ".raster" [ d "grid-template-columns" "1fr" ] ])

      r ".buehne"
        [ d "position" "relative"
          d "background" "var(--buehne)"
          d "border-radius" "14px"
          d "overflow" "hidden"
          d "min-height" "520px"
          d "aspect-ratio" "16/11" ]

      r ".buehne canvas"
        [ d "display" "block"
          d "width" "100%"
          d "height" "100%" ]

      r ".knoepfe"
        [ d "position" "absolute"
          d "top" "14px"
          d "right" "14px"
          d "display" "flex"
          d "gap" "8px"
          d "z-index" "2" ]

      r "button"
        [ d "font" "inherit"
          d "font-size" "14px"
          d "font-weight" "650"
          d "padding" "9px 14px"
          d "border-radius" "9px"
          d "border" "1px solid var(--line)"
          d "background" "var(--panel)"
          d "color" "var(--text)"
          d "cursor" "pointer" ]

      r "button:hover" [ d "border-color" "var(--ac)" ]

      r "button[aria-pressed=\"true\"]"
        [ d "background" "var(--ac)"
          d "border-color" "var(--ac)"
          d "color" "#fff" ]

      r ".karte"
        [ d "background" "var(--panel)"
          d "border" "1px solid var(--line)"
          d "border-radius" "14px"
          d "padding" "20px" ]

      r ".karte h2"
        [ d "font-size" "11px"
          d "font-weight" "700"
          d "letter-spacing" ".09em"
          d "text-transform" "uppercase"
          d "color" "var(--muted)"
          d "margin" "0 0 12px" ]

      r ".karte h3"
        [ d "font-size" "23px"
          d "margin" "0 0 4px"
          d "letter-spacing" "-.02em" ]

      r ".karte .sub"
        [ d "color" "var(--muted)"
          d "margin" "0 0 18px"
          d "font-size" "14.5px" ]

      r ".feld"
        [ d "border-top" "1px solid var(--line)"
          d "padding" "12px 0 0"
          d "margin" "0 0 12px" ]

      r ".feld dt"
        [ d "font-size" "11px"
          d "font-weight" "700"
          d "letter-spacing" ".08em"
          d "text-transform" "uppercase"
          d "color" "var(--muted)"
          d "margin" "0 0 3px" ]

      r ".feld dd"
        [ d "margin" "0"
          d "font-weight" "650" ]

      r ".blaettern"
        [ d "display" "flex"
          d "gap" "8px"
          d "margin-top" "16px" ]

      r ".blaettern button"
        [ d "flex" "1"
          d "text-align" "center"
          d "line-height" "1.25"
          d "padding" "11px 8px" ]

      r ".legende"
        [ d "display" "flex"
          d "gap" "22px"
          d "flex-wrap" "wrap"
          d "margin" "16px 0 0"
          d "font-size" "13.5px"
          d "color" "var(--muted)" ]

      r ".legende span"
        [ d "display" "inline-flex"
          d "align-items" "center"
          d "gap" "9px" ]

      r ".strich"
        [ d "width" "30px"
          d "height" "0"
          d "border-top-width" "3px"
          d "border-top-style" "solid"
          d "display" "inline-block" ]

      r ".fuss"
        [ d "margin" "14px 0 0"
          d "font-size" "13px"
          d "color" "var(--muted)"
          d "max-width" "80ch" ]

      r ".fehler"
        [ d "padding" "40px"
          d "text-align" "center"
          d "color" "var(--muted)" ]

      r "a" [ d "color" "var(--ac)" ] ]

// Serialisierung der Struktur zu CSS-Text.
let render (nodes: Node list) =
    let sb = StringBuilder()
    let rec emit indent (items: Node list) =
        let pad = String(' ', indent)
        for item in items do
            match item with
            | Comment text ->
                sb.Append(pad).Append("/* ").Append(text).Append(" */").Append('\n') |> ignore
            | Rule(selector, decls) ->
                sb.Append(pad).Append(selector).Append('{').Append('\n') |> ignore
                for decl in decls do
                    sb.Append(pad).Append("  ")
                      .Append(decl.Prop).Append(": ").Append(decl.Value).Append(';')
                      .Append('\n') |> ignore
                sb.Append(pad).Append('}').Append('\n') |> ignore
            | Media(condition, inner) ->
                sb.Append(pad).Append("@media ").Append(condition).Append('{').Append('\n') |> ignore
                emit (indent + 2) inner
                sb.Append(pad).Append('}').Append('\n') |> ignore
    emit 0 nodes
    sb.ToString()

[<EntryPoint>]
let main argv =
    let path =
        if argv.Length > 0 then argv.[0]
        else "3d_fde092.css"
    let full = Path.GetFullPath(path)
    let dir = Path.GetDirectoryName(full)
    if not (String.IsNullOrEmpty(dir)) && not (Directory.Exists(dir)) then
        Directory.CreateDirectory(dir) |> ignore
    File.WriteAllText(full, render stylesheet, UTF8Encoding(false))
    Console.Out.WriteLine(full)
    0
