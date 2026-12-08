// abstraction-provenance: {"artifact_sha256": "aa12ea05e149432ec21db04fea6355000ddc2681c1e21cdd44d37c06443ac9b6", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "fsharp"}
// TikTok-Live-Viewer.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

// Ein kleiner CSS-Baum, damit das Dokument nachvollziehbar aufgebaut wird
// und nicht als fertige Zeichenkette im Programm steht.
type CssNode =
    | Comment of string
    | Rule of selector: string * decls: (string * string) list
    | Media of query: string * nodes: CssNode list
    | Keyframes of name: string * frames: (string * (string * string) list) list

let rec render (indent: int) (node: CssNode) : string list =
    let pad = String.replicate indent "  "
    match node with
    | Comment text ->
        [ pad + "/* " + text + " */" ]
    | Rule (sel, decls) ->
        [ yield pad + sel + " {"
          for (p, v) in decls do
              yield pad + "  " + p + ": " + v + ";"
          yield pad + "}" ]
    | Media (q, nodes) ->
        [ yield pad + "@media " + q + " {"
          for n in nodes do
              yield! render (indent + 1) n
          yield pad + "}" ]
    | Keyframes (name, frames) ->
        [ yield pad + "@keyframes " + name + " {"
          for (sel, decls) in frames do
              yield pad + "  " + sel + " {"
              for (p, v) in decls do
                  yield pad + "    " + p + ": " + v + ";"
              yield pad + "  }"
          yield pad + "}" ]

let renderSheet (nodes: CssNode list) : string =
    let sb = StringBuilder()
    let isComment n =
        match n with
        | Comment _ -> true
        | _ -> false
    nodes
    |> List.iteri (fun i n ->
        if i > 0 then
            let sep =
                if isComment nodes.[i - 1] && isComment n then "\n"
                else "\n\n"
            sb.Append(sep) |> ignore
        render 0 n |> String.concat "\n" |> sb.Append |> ignore)
    sb.Append("\n") |> ignore
    sb.ToString()

let document : CssNode list =
    [ Comment "abstraction-provenance: {\"artifact_sha256\": \"70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf\", \"source_sha256\": \"83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a\", \"target_language\": \"css\"}"
      Comment "TikTok-Live-Viewer.html — portiert nach css"
      Comment "Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html"
      Comment "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"

      Rule (":root", [
          ("--bg", "#0f1115")
          ("--card", "#171a21")
          ("--line", "#262b36")
          ("--text", "#f2f4f8")
          ("--muted", "#9aa3b2")
          ("--tt", "#fe2c55")
          ("--ok", "#22c55e")
          ("--warn", "#f59e0b")
          ("color-scheme", "dark")
      ])

      Media ("(prefers-color-scheme: light)", [
          Rule (":root", [
              ("--bg", "#f6f7f9")
              ("--card", "#fff")
              ("--line", "#e3e6ea")
              ("--text", "#16191d")
              ("--muted", "#6b7280")
          ])
      ])

      Rule ("*", [
          ("box-sizing", "border-box")
      ])

      Rule ("body", [
          ("margin", "0")
          ("background", "var(--bg)")
          ("color", "var(--text)")
          ("font", "15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif")
      ])

      Rule (".wrap", [
          ("max-width", "1180px")
          ("margin", "0 auto")
          ("padding", "16px")
      ])

      Rule ("header", [
          ("display", "flex")
          ("gap", "12px")
          ("align-items", "center")
          ("flex-wrap", "wrap")
          ("margin-bottom", "12px")
      ])

      Rule ("h1", [
          ("font-size", "17px")
          ("margin", "0")
          ("font-weight", "650")
      ])

      Rule (".badge", [
          ("display", "inline-flex")
          ("align-items", "center")
          ("gap", "6px")
          ("font-size", "11.5px")
          ("font-weight", "700")
          ("padding", "3px 10px")
          ("border-radius", "99px")
          ("background", "#2a2f3a")
          ("color", "var(--muted)")
      ])

      Rule (".badge.live", [
          ("background", "var(--tt)")
          ("color", "#fff")
      ])

      Rule (".badge .dot", [
          ("width", "6px")
          ("height", "6px")
          ("border-radius", "50%")
          ("background", "currentColor")
      ])

      Rule (".badge.live .dot", [
          ("animation", "pulse 1.6s infinite")
      ])

      Keyframes ("pulse", [
          ("0%, 100%", [ ("opacity", "1") ])
          ("50%", [ ("opacity", ".25") ])
      ])

      Rule ("input, select, button", [
          ("font", "inherit")
          ("border-radius", "8px")
          ("border", "1px solid var(--line)")
          ("background", "var(--card)")
          ("color", "var(--text)")
          ("padding", "9px 12px")
      ])

      Rule ("input", [
          ("min-width", "220px")
      ])

      Rule ("button", [
          ("cursor", "pointer")
          ("font-weight", "600")
      ])

      Rule ("button.primary", [
          ("background", "var(--tt)")
          ("border-color", "var(--tt)")
          ("color", "#fff")
      ])

      Rule (".row", [
          ("display", "flex")
          ("gap", "8px")
          ("flex-wrap", "wrap")
          ("align-items", "center")
          ("margin-bottom", "10px")
      ])

      Rule (".grid", [
          ("display", "grid")
          ("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)")
          ("gap", "14px")
      ])

      Media ("(max-width: 900px)", [
          Rule (".grid", [
              ("grid-template-columns", "1fr")
          ])
      ])

      Rule (".card", [
          ("background", "var(--card)")
          ("border", "1px solid var(--line)")
          ("border-radius", "12px")
          ("padding", "14px")
      ])

      Rule (".player", [
          ("position", "relative")
          ("width", "100%")
          ("aspect-ratio", "9/16")
          ("max-height", "80vh")
          ("background", "#000")
          ("border-radius", "12px")
          ("overflow", "hidden")
          ("border", "1px solid var(--line)")
      ])

      Rule (".player iframe", [
          ("position", "absolute")
          ("inset", "0")
          ("width", "100%")
          ("height", "100%")
          ("border", "0")
      ])

      Rule (".ph", [
          ("position", "absolute")
          ("inset", "0")
          ("display", "flex")
          ("flex-direction", "column")
          ("gap", "10px")
          ("align-items", "center")
          ("justify-content", "center")
          ("color", "var(--muted)")
          ("text-align", "center")
          ("padding", "26px")
      ])

      Rule ("h2", [
          ("font-size", "11.5px")
          ("text-transform", "uppercase")
          ("letter-spacing", ".05em")
          ("color", "var(--muted)")
          ("margin", "0 0 8px")
          ("font-weight", "650")
      ])

      Rule (".meta", [
          ("color", "var(--muted)")
          ("font-size", "13px")
      ])

      Rule (".strong", [
          ("color", "var(--text)")
          ("font-weight", "600")
      ])

      Rule (".stream", [
          ("display", "flex")
          ("gap", "10px")
          ("padding", "6px 0")
          ("border-bottom", "1px solid var(--line)")
          ("font-size", "13px")
      ])

      Rule (".stream:last-child", [
          ("border-bottom", "0")
      ])

      Rule (".stream .when", [
          ("color", "var(--muted)")
          ("white-space", "nowrap")
          ("font-variant-numeric", "tabular-nums")
      ])

      Rule (".stream .t", [
          ("flex", "1")
          ("min-width", "0")
          ("overflow", "hidden")
          ("text-overflow", "ellipsis")
          ("white-space", "nowrap")
      ])

      Rule (".stream.now", [
          ("color", "var(--tt)")
          ("font-weight", "650")
      ])

      Rule (".hint", [
          ("font-size", "12.5px")
          ("color", "var(--muted)")
          ("line-height", "1.45")
          ("margin-top", "10px")
      ])

      Rule ("a", [
          ("color", "var(--tt)")
      ])

      Rule ("a:hover", [
          ("text-decoration", "underline")
      ])

      Rule ("code", [
          ("background", "rgba(127, 127, 127, .15)")
          ("padding", "1px 5px")
          ("border-radius", "4px")
          ("font-size", "12.5px")
          ("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace")
      ])
    ]

[<EntryPoint>]
let main argv =
    let path =
        if argv.Length > 0 then argv.[0]
        else "TikTok-Live-Viewer.css"
    File.WriteAllText(path, renderSheet document, UTF8Encoding(false))
    0
