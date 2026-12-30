// abstraction-provenance: {"artifact_sha256": "33b1f776ef86cef879e96bbe58a69f88019848c45c243097cb0bf0e6ef981fa7", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "fsharp"}
// OnboardingandProjects_canvablock.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

type CssValue =
    | Literal of string
    | Var of string
    | Color of string
    | Length of float * string
    | Number of float
    | Percentage of float
    | Function of string * CssValue list
    | List of CssValue list

type CssDeclaration = string * CssValue

type CssRule =
    | StyleRule of string * CssDeclaration list
    | AtRule of string * string option * CssRule list
    | KeyframesRule of string * (string * CssDeclaration list) list

type CssSheet = CssRule list

let renderValue = function
    | Literal s -> s
    | Var name -> $"var(--{name})"
    | Color c -> c
    | Length (v, u) -> $"{v}{u}"
    | Number v -> string v
    | Percentage v -> $"{v}%"
    | Function (name, args) -> $"{name}({String.Join(", ", args |> List.map renderValue)})"
    | List items -> String.Join(", ", items |> List.map renderValue)

let renderDeclaration (prop, value) = $"  {prop}: {renderValue value};"

let rec renderRule indent = function
    | StyleRule (selector, decls) ->
        let sel = selector
        let body = decls |> List.map renderDeclaration |> String.Join "\n"
        $"{indent}{sel} {{\n{body}\n{indent}}}"
    | AtRule (name, params, rules) ->
        let paramStr = params |> Option.map (sprintf " %s") |> Option.defaultValue ""
        let inner = rules |> List.map (renderRule (indent + "  ")) |> String.Join "\n"
        $"{indent}@{name}{paramStr} {{\n{inner}\n{indent}}}"
    | KeyframesRule (name, frames) ->
        let frameStrs = frames |> List.map (fun (key, decls) ->
            let body = decls |> List.map renderDeclaration |> String.Join "\n"
            $"{indent}  {key} {{\n{body}\n{indent}  }}"
        ) |> String.Join "\n"
        $"{indent}@keyframes {name} {{\n{frameStrs}\n{indent}}}"

let renderSheet (sheet: CssSheet) =
    sheet |> List.map (renderRule "") |> String.Join "\n\n"

let rootVars = [
    "--bg", Color "#FAF8F4"
    "--surface", Color "#FFFFFF"
    "--surface-2", Color "#F1EEE7"
    "--ink", Color "#1B1A17"
    "--ink-2", Color "#3C3A34"
    "--muted", Color "#6E6A61"
    "--line", Color "#E5E1D8"
    "--line-strong", Color "#D4CFC3"
    "--accent", Color "#A8542F"
    "--accent-press", Color "#8E4526"
    "--accent-tint", Color "#F1E5DD"
    "--on-accent", Color "#FFFFFF"
    "--accent-2", Color "#2E7D7B"
    "--accent-2-press", Color "#225E5B"
    "--accent-3", Color "#C77D2E"
    "--footer-bg", Color "#191815"
    "--footer-fg", Color "#EFEAE0"
    "--footer-muted", Color "#9A958A"
    "--font-display", Literal "'Newsreader', Georgia, 'Times New Roman', serif"
    "--font-sans", Literal "'Hanken Grotesk', system-ui, -apple-system, sans-serif"
    "--font-mono", Literal "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace"
    "--radius-sm", Length (6.0, "px")
    "--radius-md", Length (10.0, "px")
    "--radius-lg", Length (18.0, "px")
    "--radius-pill", Length (999.0, "px")
    "--shadow-sm", Literal "0 1px 2px rgba(27, 26, 23, .06)"
    "--shadow-md", Literal "0 10px 30px -16px rgba(27, 26, 23, .22)"
    "--shadow-lg", Literal "0 34px 70px -34px rgba(27, 26, 23, .32)"
]

let keyframes = [
    "verbIn", [
        "from", [ "opacity", Number 0.0; "transform", Literal "translateY(.55em)" ]
        "to", [ "opacity", Number 1.0; "transform", Literal "none" ]
    ]
    "orbFloat", [
        "0%, 100%", [ "transform", Literal "translateY(0)" ]
        "50%", [ "transform", Literal "translateY(-9px)" ]
    ]
    "orbShimmer", [
        "from", [ "transform", Literal "rotate(0deg)" ]
        "to", [ "transform", Literal "rotate(360deg)" ]
    ]
    "stripeMove", [
        "from", [ "background-position", Literal "0 0" ]
        "to", [ "background-position", Literal "12px 0" ]
    ]
    "softGlow", [
        "0%, 100%", [ "opacity", Number 0.55 ]
        "50%", [ "opacity", Number 0.9 ]
    ]
    "auroraFlicker", [
        "0%", [ "opacity", Number 0.32 ]
        "12%", [ "opacity", Number 0.72 ]
        "24%", [ "opacity", Number 0.4 ]
        "38%", [ "opacity", Number 0.85 ]
        "52%", [ "opacity", Number 0.46 ]
        "66%", [ "opacity", Number 0.78 ]
        "80%", [ "opacity", Number 0.5 ]
        "100%", [ "opacity", Number 0.34 ]
    ]
    "auroraDrift", [
        "0%, 100%", [ "transform", Literal "translateY(0) rotate(0deg) scale(1)" ]
        "50%", [ "transform", Literal "translateY(-6%) rotate(9deg) scale(1.09)" ]
    ]
    "auroraHue", [
        "from", [ "filter", Literal "blur(7px) hue-rotate(-22deg)" ]
        "to", [ "filter", Literal "blur(10px) hue-rotate(46deg)" ]
    ]
    "heroKenburns", [
        "0%", [ "transform", Literal "scale(1.06) translate(0, 0)" ]
        "50%", [ "transform", Literal "scale(1.14) translate(-2.5%, -2%)" ]
        "100%", [ "transform", Literal "scale(1.06) translate(0, 0)" ]
    ]
    "cloudDrift1", [
        "0%, 100%", [ "transform", Literal "translate(0, 0)" ]
        "50%", [ "transform", Literal "translate(10%, -6%)" ]
    ]
    "cloudDrift2", [
        "0%, 100%", [ "transform", Literal "translate(0, 0)" ]
        "50%", [ "transform", Literal "translate(-9%, 5%)" ]
    ]
    "cloudDrift3", [
        "0%, 100%", [ "transform", Literal "translate(0, 0)" ]
        "50%", [ "transform", Literal "translate(6%, 8%)" ]
    ]
    "auroraSpin", [
        "from", [ "transform", Literal "rotate(0deg)" ]
        "to", [ "transform", Literal "rotate(360deg)" ]
    ]
    "cloudOrbit", [
        "from", [ "transform", Literal "rotate(0deg)" ]
        "to", [ "transform", Literal "rotate(360deg)" ]
    ]
]

let buildSheet () =
    let rootDecls = rootVars |> List.map (fun (k, v) -> (k, v))
    let rules = [
        StyleRule (":root", rootDecls)
        StyleRule ("*", [ "box-sizing", Literal "border-box" ])
        StyleRule ("html, body", [ "margin", Number 0.0; "padding", Number 0.0 ])
        StyleRule ("body", [ "background", Var "bg" ])
        StyleRule ("a", [ "color", Literal "inherit" ])
    ] @ (keyframes |> List.map (fun (name, frames) ->
        KeyframesRule (name, frames |> List.map (fun (key, decls) -> (key, decls)))
    )) @ [
        StyleRule ("::selection", [ "background", Var "accent-tint"; "color", Var "ink" ])
    ]
    rules

[<EntryPoint>]
let main args =
    let outputPath =
        match args with
        | [| path |] -> path
        | _ -> "OnboardingandProjects_canvablock.css"
    
    let sheet = buildSheet ()
    let css = renderSheet sheet
    
    // Prepend the provenance comments
    let header = 
        "/* abstraction-provenance: {\"artifact_sha256\": \"780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d\", \"source_sha256\": \"96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836\", \"target_language\": \"css\"} */\n" +
        "/* OnboardingandProjects_canvablock.html — portiert nach css */\n" +
        "/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */\n" +
        "/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */\n\n"
    
    File.WriteAllText(outputPath, header + css, Encoding.UTF8)
    printfn "Generated %s" outputPath
    0
