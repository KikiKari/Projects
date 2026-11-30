// abstraction-provenance: {"artifact_sha256": "a464334e51fe916fde7013c4cf9b4b8c29e3b40aa3faec07527c27fb27e347ae", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "fsharp"}
// 1781743218784.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/1781743218784.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

module StyleGenerator

open System
open System.IO
open System.Text

type CssRule = {
    Selector: string
    Properties: (string * string) list
}

type StyleSheet = CssRule list

let createRule selector properties = { Selector = selector; Properties = properties }

let generateCss (rules: StyleSheet) =
    let sb = StringBuilder()
    
    // Add comments
    sb.AppendLine("/* abstraction-provenance: {\"artifact_sha256\": \"0e3c4358de48ef01be55c7ac9f2668a9a05e21aab197a1e4ff11c329288d4b64\", \"source_sha256\": \"2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641\", \"target_language\": \"css\"} */") |> ignore
    sb.AppendLine("/* 1781743218784.html — portiert nach css */") |> ignore
    sb.AppendLine("/* Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html */") |> ignore
    sb.AppendLine("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */") |> ignore
    sb.AppendLine() |> ignore
    
    for rule in rules do
        sb.Append(rule.Selector).Append(" {") |> ignore
        sb.AppendLine() |> ignore
        for (prop, value) in rule.Properties do
            sb.Append("  ").Append(prop).Append(": ").Append(value).Append(";") |> ignore
            sb.AppendLine() |> ignore
        sb.AppendLine("}") |> ignore
        sb.AppendLine() |> ignore
    
    sb.ToString()

let styleSheet : StyleSheet = [
    createRule ":root" [
        ("color-scheme", "light")
        ("--ink", "#1b1c1f")
        ("--muted", "#6c6e75")
        ("--faint", "#9a9ca3")
        ("--card", "#fff")
        ("--line", "#e9eaee")
        ("--accent", "#5b5bd6")
        ("--accent2", "#7c5cff")
        ("--ok", "#22a06b")
        ("--err", "#e0533d")
        ("--radius", "16px")
        ("--shadow", "0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06)")
    ]
    
    createRule "*" [("box-sizing", "border-box")]
    
    createRule "body" [
        ("margin", "0")
        ("font-family", "-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif")
        ("color", "var(--ink)")
        ("min-height", "100vh")
        ("background", "radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%)")
        ("background-attachment", "fixed")
    ]
    
    createRule ".wrap" [
        ("max-width", "820px")
        ("margin", "0 auto")
        ("padding", "24px 18px 70px")
    ]
    
    createRule ".brand" [
        ("display", "flex")
        ("align-items", "center")
        ("gap", "12px")
        ("margin-bottom", "4px")
    ]
    
    createRule ".mark" [
        ("width", "32px")
        ("height", "32px")
        ("border-radius", "9px")
        ("background", "linear-gradient(135deg,var(--accent),var(--accent2))")
        ("box-shadow", "0 4px 12px rgba(91,91,214,.35)")
        ("position", "relative")
        ("flex", "0 0 auto")
    ]
    
    createRule ".mark:after" [
        ("content", "\"\"")
        ("position", "absolute")
        ("inset", "8px")
        ("border-radius", "4px")
        ("border", "2px solid rgba(255,255,255,.92)")
    ]
    
    createRule "h1" [
        ("font-size", "21px")
        ("margin", "0")
        ("font-weight", "700")
    ]
    
    createRule ".sub" [
        ("color", "var(--muted)")
        ("font-size", "13px")
        ("margin", "2px 0 16px")
    ]
    
    createRule ".card" [
        ("background", "var(--card)")
        ("border", "1px solid var(--line)")
        ("border-radius", "var(--radius)")
        ("box-shadow", "var(--shadow)")
        ("padding", "16px")
        ("margin-bottom", "14px")
    ]
    
    createRule ".card h2" [
        ("font-size", "14px")
        ("margin", "0 0 10px")
    ]
    
    createRule "label.lab" [
        ("display", "block")
        ("font-size", "12px")
        ("font-weight", "600")
        ("color", "var(--muted)")
        ("margin", "8px 0 3px")
    ]
    
    createRule "input, textarea" [
        ("width", "100%")
        ("font-size", "13px")
        ("padding", "8px 10px")
        ("border", "1px solid var(--line)")
        ("border-radius", "9px")
        ("font-family", "ui-monospace,Menlo,Consolas,monospace")
        ("background", "#fff")
    ]
    
    createRule "textarea" [
        ("min-height", "90px")
        ("white-space", "pre")
        ("overflow", "auto")
    ]
    
    createRule ".row" [
        ("display", "flex")
        ("gap", "8px")
        ("flex-wrap", "wrap")
        ("align-items", "center")
    ]
    
    createRule ".btn" [
        ("font-size", "13px")
        ("font-weight", "600")
        ("padding", "8px 14px")
        ("border", "1px solid var(--line)")
        ("border-radius", "10px")
        ("background", "#fff")
        ("cursor", "pointer")
        ("box-shadow", "var(--shadow)")
        ("transition", "transform .1s")
    ]
    
    createRule ".btn:hover" [("transform", "translateY(-1px)")]
    
    createRule ".btn.primary" [
        ("background", "linear-gradient(135deg,var(--accent),var(--accent2))")
        ("color", "#fff")
        ("border-color", "transparent")
    ]
    
    createRule ".btn.sm" [
        ("padding", "5px 9px")
        ("font-size", "12px")
    ]
    
    createRule ".msg" [
        ("font-size", "12px")
        ("margin-left", "6px")
    ]
    
    createRule ".msg.ok" [("color", "var(--ok)")]
    
    createRule ".msg.err" [("color", "var(--err)")]
    
    createRule ".prov" [
        ("border", "1px solid var(--line)")
        ("border-radius", "12px")
        ("padding", "10px 12px")
        ("margin-bottom", "10px")
    ]
    
    createRule ".prov h3" [
        ("margin", "0 0 6px")
        ("font-size", "13.5px")
        ("display", "flex")
        ("align-items", "center")
        ("gap", "8px")
    ]
    
    createRule ".kv" [
        ("display", "grid")
        ("grid-template-columns", "180px 1fr auto")
        ("gap", "6px")
        ("margin", "4px 0")
        ("align-items", "center")
    ]
    
    createRule ".kv input" [
        ("font-size", "12px")
        ("padding", "5px 7px")
    ]
    
    createRule ".kv .k" [
        ("color", "var(--muted)")
        ("font-weight", "600")
    ]
    
    createRule ".muted" [
        ("color", "var(--faint)")
        ("font-size", "13px")
    ]
    
    createRule ".hide" [("display", "none")]
    
    createRule ".foot" [
        ("color", "var(--faint)")
        ("font-size", "11.5px")
        ("text-align", "center")
        ("margin-top", "18px")
        ("line-height", "1.5")
    ]
    
    createRule "a" [("color", "var(--accent)")]
]

[<EntryPoint>]
let main argv =
    if argv.Length <> 1 then
        printfn "Usage: StyleGenerator <output-file>"
        1
    else
        try
            let cssContent = generateCss styleSheet
            File.WriteAllText(argv.[0], cssContent)
            printfn "CSS file generated successfully: %s" argv.[0]
            0
        with
        | ex ->
            printfn "Error generating CSS file: %s" ex.Message
            1
