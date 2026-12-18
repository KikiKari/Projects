// abstraction-provenance: {"artifact_sha256": "18eb5676dcb1a12c49fc9801a2d9b7b189b2cd9e641c8be6ebd7f6dcddd5e14e", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "fsharp"}
// status-overview-panel.css — portiert nach fsharp
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO

type Declaration = string * string

type Rule =
    { Selector: string
      Declarations: Declaration list }

let rule selector declarations =
    { Selector = selector; Declarations = declarations }

let renderDeclaration (property, value) =
    property + ":" + value + "; "

let renderRule (r: Rule) =
    let body =
        r.Declarations
        |> List.map renderDeclaration
        |> String.concat ""
    r.Selector + " { " + body + "}"

let renderGroups (groups: Rule list list) =
    let rendered =
        groups
        |> List.map (fun group ->
            group
            |> List.map renderRule
            |> String.concat "\n")
        |> String.concat "\n\n"
    rendered + "\n"

let groups : Rule list list =
    [ [ rule ".overview-row"
            [ "display", "grid";
              "grid-template-columns", "24px minmax(0,1fr) 11px 22px auto";
              "gap", "7px";
              "align-items", "center";
              "margin", "6px 0" ];
        rule ".overview-row input"
            [ "min-width", "0";
              "width", "100%" ];
        rule ".overview-state"
            [ "width", "11px";
              "height", "11px";
              "border-radius", "50%";
              "background", "#888" ];
        rule ".overview-state.online"
            [ "background", "var(--good)";
              "box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)" ];
        rule ".overview-state.offline"
            [ "background", "var(--bad)";
              "box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)" ];
        rule ".overview-state.checking"
            [ "background", "var(--warn)" ];
        rule ".overview-state.error"
            [ "background", "#e6c200" ];
        rule ".overview-count"
            [ "font-size", "11px";
              "text-align", "center";
              "font-variant-numeric", "tabular-nums" ];
        rule ".overview-actions"
            [ "display", "grid";
              "grid-template-columns", "44px repeat(2,minmax(0,1fr))";
              "gap", "6px";
              "align-items", "stretch" ];
        rule ".overview-actions button"
            [ "min-width", "0";
              "padding", "8px 2px";
              "font-size", "11px";
              "white-space", "nowrap" ] ];
      [ rule "#overview-rows"
            [ "display", "flex";
              "flex-direction", "column" ];
        rule ".monitor-settings > label:not(.option-row)"
            [ "display", "block";
              "margin", "12px 0" ];
        rule ".monitor-settings .option-row input"
            [ "appearance", "auto";
              "width", "13px";
              "height", "13px";
              "min-width", "13px";
              "background", "none" ];
        rule ".overview-link"
            [ "padding", "8px 0";
              "border-bottom", "1px solid #bbb";
              "overflow-wrap", "anywhere" ];
        rule ".overview-link p"
            [ "margin", "4px 0" ] ];
      [ rule ".overview-row .overview-retry"
            [ "width", "24px";
              "min-width", "24px";
              "height", "26px";
              "min-height", "26px";
              "padding", "0";
              "background-image", "var(--icon-reset)";
              "background-size", "20px";
              "background-position", "center";
              "background-repeat", "no-repeat" ] ];
      [ rule ".top-setting input"
            [ "appearance", "auto";
              "-webkit-appearance", "checkbox";
              "width", "13px";
              "height", "13px";
              "min-width", "13px";
              "background", "none" ] ];
      [ rule ".overview-visually-hidden"
            [ "position", "absolute";
              "width", "1px";
              "height", "1px";
              "padding", "0";
              "margin", "-1px";
              "overflow", "hidden";
              "clip", "rect(0,0,0,0)";
              "white-space", "nowrap";
              "border", "0" ];
        rule ".overview-row[hidden]"
            [ "display", "none" ] ] ]

[<EntryPoint>]
let main argv =
    match argv with
    | [| path |] ->
        let css = renderGroups groups
        File.WriteAllText(path, css)
        0
    | _ ->
        eprintfn "Usage: %s <output-file>" (AppDomain.CurrentDomain.FriendlyName)
        1
