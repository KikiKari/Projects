// abstraction-provenance: {"artifact_sha256": "72ab1d79b104d340ac4f66b2172f91b129a4171ea06350172e45fca450add58b", "source_sha256": "85c10749ac4985dfb3dc810211a5e3ccc7a7f2467f05476cc255a24ddf0989a8", "target_language": "fsharp"}
// telegram-monitor-uebersicht.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/telegram-monitor-uebersicht.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO

type CssRule = {
    Selector: string
    Properties: Map<string, string>
}

type CssDocument = {
    Comments: string list
    Rules: CssRule list
    Variables: Map<string, string>
}

let createCssRule selector properties =
    { Selector = selector; Properties = Map.ofList properties }

let createCssDocument comments variables rules =
    { Comments = comments; Variables = Map.ofList variables; Rules = rules }

let formatProperties (properties: Map<string, string>) =
    properties
    |> Map.toList
    |> List.map (fun (key, value) -> $"  {key}: {value}")
    |> String.concat ";\n"

let formatVariables (variables: Map<string, string>) =
    if Map.isEmpty variables then ""
    else
        let vars = 
            variables
            |> Map.toList
            |> List.map (fun (key, value) -> $"  {key}:{value}")
            |> String.concat "; "
        $":root{{\n  {vars};\n}}\n"

let generateCss (doc: CssDocument) =
    let comments = 
        doc.Comments 
        |> List.map (fun c -> $"/* {c} */")
        |> String.concat "\n"
    
    let variables = formatVariables doc.Variables
    
    let rules = 
        doc.Rules
        |> List.map (fun rule -> 
            $"{rule.Selector}{{{formatProperties rule.Properties}}}")
        |> String.concat "\n"
    
    if String.IsNullOrEmpty comments then
        $"{variables}{rules}"
    else
        $"{comments}\n{variables}{rules}"

let telegramMonitorCssDocument = 
    createCssDocument
        [
            "abstraction-provenance: {\"artifact_sha256\": \"5b8cfaaba77e653e13e5534372bd3b6fd0149728a758265aafaff7c082e0de88\", \"source_sha256\": \"bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4\", \"target_language\": \"css\"}";
            "telegram-monitor-uebersicht.html — portiert nach css";
            "Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html";
            "Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py"
        ]
        [
            "--bg", "#ffffff";
            "--soft", "#f6f7f9";
            "--line", "#e3e6ea";
            "--text", "#16191d";
            "--muted", "#6b7280";
            "--accent", "#2481cc";
            "--accent-soft", "#e8f2fb";
            "--discord", "#5865f2";
            "--discord-soft", "#eceefe";
            "--ok", "#15803d";
            "--ok-soft", "#e7f6ec";
            "--err", "#b91c1c";
            "--err-soft", "#fdeceb";
            "--warn", "#b45309";
            "--warn-soft", "#fdf3e3";
            "color-scheme", "light"
        ]
        [
            createCssRule "*" [("box-sizing", "border-box")];
            
            createCssRule "body" [
                ("margin", "0");
                ("background", "var(--bg)");
                ("color", "var(--text)");
                ("font", "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
            ];
            
            createCssRule ".wrap" [
                ("max-width", "940px");
                ("margin", "0 auto");
                ("padding", "4px 2px 40px")
            ];
            
            createCssRule "h1" [
                ("font-size", "20px");
                ("margin", "0 0 4px")
            ];
            
            createCssRule "h2" [
                ("font-size", "14px");
                ("margin", "26px 0 10px");
                ("text-transform", "uppercase");
                ("letter-spacing", ".05em");
                ("color", "var(--muted)");
                ("font-weight", "650")
            ];
            
            createCssRule ".sub" [
                ("color", "var(--muted)");
                ("font-size", "13px");
                ("margin", "0 0 12px")
            ];
            
            createCssRule ".bar" [
                ("display", "flex");
                ("gap", "8px");
                ("flex-wrap", "wrap");
                ("align-items", "center");
                ("margin", "12px 0 6px")
            ];
            
            createCssRule "select,input" [
                ("font", "inherit");
                ("border", "1px solid var(--line)");
                ("border-radius", "8px");
                ("padding", "7px 10px");
                ("background", "var(--bg)");
                ("color", "var(--text)")
            ];
            
            createCssRule "button" [
                ("font", "inherit");
                ("font-weight", "600");
                ("border", "1px solid var(--line)");
                ("background", "var(--bg)");
                ("color", "var(--text)");
                ("border-radius", "8px");
                ("padding", "7px 13px");
                ("cursor", "pointer")
            ];
            
            createCssRule "button.primary" [
                ("background", "var(--accent)");
                ("border-color", "var(--accent)");
                ("color", "#fff")
            ];
            
            createCssRule "button:disabled" [
                ("opacity", ".55");
                ("cursor", "default")
            ];
            
            createCssRule ".live" [
                ("display", "inline-flex");
                ("align-items", "center");
                ("gap", "7px");
                ("font-size", "12.5px");
                ("color", "var(--muted)");
                ("font-weight", "600")
            ];
            
            createCssRule ".dot" [
                ("width", "9px");
                ("height", "9px");
                ("border-radius", "50%");
                ("background", "var(--ok)");
                ("animation", "pulse 1.8s infinite")
            ];
            
            createCssRule ".dot.paused" [
                ("background", "var(--muted)");
                ("animation", "none")
            ];
            
            createCssRule ".dot.err" [
                ("background", "var(--err)");
                ("animation", "none")
            ];
            
            createCssRule "@keyframes pulse" [
                ("0%,100%", "{opacity:1}");
                ("50%", "{opacity:.3}")
            ];
            
            createCssRule ".chips" [
                ("display", "flex");
                ("gap", "6px");
                ("flex-wrap", "wrap");
                ("margin", "8px 0 4px")
            ];
            
            createCssRule ".chip" [
                ("font-size", "11.5px");
                ("padding", "3px 9px");
                ("border-radius", "99px");
                ("background", "var(--ok-soft)");
                ("color", "var(--ok)");
                ("font-weight", "650")
            ];
            
            createCssRule ".chip.off" [
                ("background", "var(--soft)");
                ("color", "var(--muted)")
            ];
            
            createCssRule ".chip.mode" [
                ("background", "var(--accent-soft)");
                ("color", "var(--accent)")
            ];
            
            createCssRule ".chip.warn" [
                ("background", "var(--warn-soft)");
                ("color", "var(--warn)")
            ];
            
            createCssRule ".card" [
                ("border", "1px solid var(--line)");
                ("border-radius", "12px");
                ("padding", "14px 16px");
                ("margin-bottom", "10px")
            ];
            
            createCssRule ".head" [
                ("display", "flex");
                ("gap", "11px");
                ("align-items", "flex-start")
            ];
            
            createCssRule ".avatar" [
                ("width", "38px");
                ("height", "38px");
                ("border-radius", "50%");
                ("object-fit", "cover");
                ("background", "var(--soft)");
                ("flex", "none")
            ];
            
            createCssRule ".title" [
                ("font-weight", "650");
                ("font-size", "15px");
                ("display", "flex");
                ("gap", "7px");
                ("align-items", "center");
                ("flex-wrap", "wrap")
            ];
            
            createCssRule ".meta" [
                ("color", "var(--muted)");
                ("font-size", "12.5px");
                ("margin-top", "2px")
            ];
            
            createCssRule ".desc" [
                ("font-size", "13.5px");
                ("margin-top", "7px");
                ("white-space", "pre-wrap")
            ];
            
            createCssRule ".tag" [
                ("font-size", "11px");
                ("padding", "2px 7px");
                ("border-radius", "5px");
                ("background", "var(--soft)");
                ("color", "var(--muted)");
                ("font-weight", "650")
            ];
            
            createCssRule ".tag.tg" [
                ("background", "var(--accent-soft)");
                ("color", "var(--accent)")
            ];
            
            createCssRule ".tag.dc" [
                ("background", "var(--discord-soft)");
                ("color", "var(--discord)")
            ];
            
            createCssRule ".tag.ok" [
                ("background", "var(--ok-soft)");
                ("color", "var(--ok)")
            ];
            
            createCssRule ".tag.no" [
                ("background", "var(--err-soft)");
                ("color", "var(--err)")
            ];
            
            createCssRule ".score" [
                ("font-variant-numeric", "tabular-nums");
                ("font-size", "11.5px");
                ("color", "var(--muted)");
                ("border", "1px solid var(--line)");
                ("border-radius", "5px");
                ("padding", "1px 6px")
            ];
            
            createCssRule ".stream" [
                ("max-height", "430px");
                ("overflow", "auto");
                ("border", "1px solid var(--line)");
                ("border-radius", "10px");
                ("padding", "4px 12px");
                ("margin-top", "11px");
                ("background", "var(--soft)")
            ];
            
            createCssRule ".post" [
                ("border-left", "3px solid var(--accent-soft)");
                ("padding", "6px 0 6px 11px");
                ("margin", "9px 0");
                ("background", "var(--bg)");
                ("border-radius", "0 6px 6px 0");
                ("padding-right", "8px")
            ];
            
            createCssRule ".post.fresh" [
                ("border-left-color", "var(--ok)");
                ("background", "#f3fbf5")
            ];
            
            createCssRule ".when" [
                ("color", "var(--muted)");
                ("font-size", "12px")
            ];
            
            createCssRule ".txt" [
                ("font-size", "13.5px");
                ("white-space", "pre-wrap");
                ("margin-top", "3px");
                ("word-break", "break-word")
            ];
            
            createCssRule ".reac" [
                ("font-size", "12px");
                ("color", "var(--muted)");
                ("margin-top", "4px")
            ];
            
            createCssRule ".new-badge" [
                ("background", "var(--ok)");
                ("color", "#fff");
                ("font-size", "10.5px");
                ("font-weight", "700");
                ("padding", "1px 6px");
                ("border-radius", "4px");
                ("margin-left", "6px")
            ];
            
            createCssRule ".empty" [
                ("color", "var(--muted)");
                ("border", "1px dashed var(--line)");
                ("border-radius", "10px");
                ("padding", "16px");
                ("text-align", "center");
                ("font-size", "13.5px")
            ];
            
            createCssRule ".errbox" [
                ("background", "var(--err-soft)");
                ("border", "1px solid #f5c6c2");
                ("color", "var(--err)");
                ("padding", "9px 12px");
                ("border-radius", "8px");
                ("font-size", "13px");
                ("margin-top", "8px")
            ];
            
            createCssRule ".note" [
                ("background", "var(--soft)");
                ("border", "1px solid var(--line)");
                ("border-radius", "10px");
                ("padding", "12px 14px");
                ("font-size", "13.5px");
                ("color", "var(--muted)");
                ("margin-top", "18px")
            ];
            
            createCssRule ".note b" [
                ("color", "var(--text)")
            ];
            
            createCssRule "code" [
                ("background", "var(--soft)");
                ("padding", "1px 5px");
                ("border-radius", "4px");
                ("font-size", "12.5px");
                ("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace")
            ];
            
            createCssRule "a" [
                ("color", "var(--accent)");
                ("text-decoration", "none")
            ];
            
            createCssRule "a:hover" [
                ("text-decoration", "underline")
            ];
            
            createCssRule "details" [
                ("margin-top", "20px");
                ("border", "1px solid var(--line)");
                ("border-radius", "12px");
                ("padding", "12px 14px")
            ];
            
            createCssRule "summary" [
                ("cursor", "pointer");
                ("font-weight", "650");
                ("font-size", "14px")
            ]
        ]

[<EntryPoint>]
let main argv =
    if argv.Length <> 1 then
        printfn "Usage: telegram-monitor-uebersicht <output-file>"
        1
    else
        let outputFile = argv.[0]
        let cssContent = generateCss telegramMonitorCssDocument
        File.WriteAllText(outputFile, cssContent)
        printfn $"CSS file generated: {outputFile}"
        0
