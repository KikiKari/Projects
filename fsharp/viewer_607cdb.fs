// abstraction-provenance: {"artifact_sha256": "7cec6097644dd63c90738156eb77427e3e0afe0116ac07fc4c062dd734d88a19", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "fsharp"}
// viewer.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/viewer.css
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

open System.IO
open System.Collections.Generic

type CssRule = 
    | Simple of selector: string * properties: string list
    | Media of query: string * rules: CssRule list
    | Keyframes of name: string * steps: (string * string list) list

let rec renderRule rule indent =
    match rule with
    | Simple(selector, props) ->
        let propLines = props |> List.map (fun p -> indent + "  " + p + ";") |> String.concat "\n"
        selector + " {\n" + propLines + "\n" + indent + "}"
    | Media(query, rules) ->
        let innerRules = rules |> List.map (fun r -> renderRule r (indent + "  ")) |> String.concat "\n\n"
        "@media (" + query + ") {\n" + innerRules + "\n" + indent + "}"
    | Keyframes(name, steps) ->
        let stepLines = steps |> List.map (fun (step, props) -> 
            let pLines = props |> List.map (fun p -> indent + "    " + p + ";") |> String.concat "\n"
            step + " {\n" + pLines + "\n" + indent + "  }") |> String.concat "\n"
        "@keyframes " + name + " {\n" + stepLines + "\n" + indent + "}"

let generateCss () =
    let headerComments = [
        "/* abstraction-provenance: {\"artifact_sha256\": \"3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45\", \"source_sha256\": \"0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d\", \"target_language\": \"css\"} */"
        "/* viewer.html — portiert nach css */"
        "/* Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html */"
        "/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */"
    ]

    let rules = [
        Simple(":root", [
            "--bg: #0f1115"
            "--card: #171a21"
            "--line: #262b36"
            "--text: #f2f4f8"
            "--muted: #9aa3b2"
            "--tt: #fe2c55"
            "--ok: #22c55e"
            "--warn: #f59e0b"
            "color-scheme: dark"
        ])
        Media("prefers-color-scheme: light", [
            Simple(":root", [
                "--bg: #f6f7f9"
                "--card: #fff"
                "--line: #e3e6ea"
                "--text: #16191d"
                "--muted: #6b7280"
            ])
        ])
        Simple("*", ["box-sizing: border-box"])
        Simple("body", [
            "margin: 0"
            "background: var(--bg)"
            "color: var(--text)"
            "font: 15px/1.5 -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto, sans-serif"
        ])
        Simple(".wrap", [
            "max-width: 1180px"
            "margin: 0 auto"
            "padding: 16px"
        ])
        Simple("header", [
            "display: flex"
            "gap: 12px"
            "align-items: center"
            "flex-wrap: wrap"
            "margin-bottom: 12px"
        ])
        Simple("h1", [
            "font-size: 17px"
            "margin: 0"
            "font-weight: 650"
        ])
        Simple(".badge", [
            "display: inline-flex"
            "align-items: center"
            "gap: 6px"
            "font-size: 11.5px"
            "font-weight: 700"
            "padding: 3px 10px"
            "border-radius: 99px"
            "background: #2a2f3a"
            "color: var(--muted)"
        ])
        Simple(".badge.live", [
            "background: var(--tt)"
            "color: #fff"
        ])
        Simple(".badge .dot", [
            "width: 6px"
            "height: 6px"
            "border-radius: 50%"
            "background: currentColor"
        ])
        Simple(".badge.live .dot", ["animation: pulse 1.6s infinite"])
        Keyframes("pulse", [
            ("0%, 100%", ["opacity: 1"])
            ("50%", ["opacity: .25"])
        ])
        Simple("input, select, button", [
            "font: inherit"
            "border-radius: 8px"
            "border: 1px solid var(--line)"
            "background: var(--card)"
            "color: var(--text)"
            "padding: 9px 12px"
        ])
        Simple("input", ["min-width: 220px"])
        Simple("button", [
            "cursor: pointer"
            "font-weight: 600"
        ])
        Simple("button.primary", [
            "background: var(--tt)"
            "border-color: var(--tt)"
            "color: #fff"
        ])
        Simple(".row", [
            "display: flex"
            "gap: 8px"
            "flex-wrap: wrap"
            "align-items: center"
            "margin-bottom: 10px"
        ])
        Simple(".grid", [
            "display: grid"
            "grid-template-columns: minmax(0, 2fr) minmax(280px, 1fr)"
            "gap: 14px"
        ])
        Media("max-width: 900px", [
            Simple(".grid", ["grid-template-columns: 1fr"])
        ])
        Simple(".card", [
            "background: var(--card)"
            "border: 1px solid var(--line)"
            "border-radius: 12px"
            "padding: 14px"
        ])
        Simple(".player", [
            "position: relative"
            "width: 100%"
            "aspect-ratio: 9/16"
            "max-height: 80vh"
            "background: #000"
            "border-radius: 12px"
            "overflow: hidden"
            "border: 1px solid var(--line)"
        ])
        Simple(".player iframe", [
            "position: absolute"
            "inset: 0"
            "width: 100%"
            "height: 100%"
            "border: 0"
        ])
        Simple(".ph", [
            "position: absolute"
            "inset: 0"
            "display: flex"
            "flex-direction: column"
            "gap: 10px"
            "align-items: center"
            "justify-content: center"
            "color: var(--muted)"
            "text-align: center"
            "padding: 26px"
        ])
        Simple("h2", [
            "font-size: 11.5px"
            "text-transform: uppercase"
            "letter-spacing: .05em"
            "color: var(--muted)"
            "margin: 0 0 8px"
            "font-weight: 650"
        ])
        Simple(".meta", [
            "color: var(--muted)"
            "font-size: 13px"
        ])
        Simple(".strong", [
            "color: var(--text)"
            "font-weight: 600"
        ])
        Simple(".stream", [
            "display: flex"
            "gap: 10px"
            "padding: 6px 0"
            "border-bottom: 1px solid var(--line)"
            "font-size: 13px"
        ])
        Simple(".stream:last-child", ["border-bottom: 0"])
        Simple(".stream .when", [
            "color: var(--muted)"
            "white-space: nowrap"
            "font-variant-numeric: tabular-nums"
        ])
        Simple(".stream .t", [
            "flex: 1"
            "min-width: 0"
            "overflow: hidden"
            "text-overflow: ellipsis"
            "white-space: nowrap"
        ])
        Simple(".stream.now", [
            "color: var(--tt)"
            "font-weight: 650"
        ])
        Simple(".hint", [
            "font-size: 12.5px"
            "color: var(--muted)"
            "line-height: 1.45"
            "margin-top: 10px"
        ])
        Simple("a", ["color: var(--tt)"])
        Simple("a:hover", ["text-decoration: underline"])
        Simple("code", [
            "background: rgba(127, 127, 127, .15)"
            "padding: 1px 5px"
            "border-radius: 4px"
            "font-size: 12.5px"
            "font-family: ui-monospace, SFMono-Regular, Menlo, monospace"
        ])
    ]

    let output = String.concat [
        String.concat (headerComments |> List.map (fun c -> c + "\n"))
        "\n"
        String.concat (rules |> List.map (fun r -> renderRule r "" + "\n\n"))
    ]
    output.TrimEnd()

[<EntryPoint>]
let main args =
    if args.Length = 0 then
        printfn "Usage: viewer_gen <output-file>"
        1
    else
        let filePath = args.[0]
        let cssContent = generateCss()
        File.WriteAllText(filePath, cssContent)
        0
