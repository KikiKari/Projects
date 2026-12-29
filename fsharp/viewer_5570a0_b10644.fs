// abstraction-provenance: {"artifact_sha256": "729a8f6c859c085ff24231e51d966fb413d192610934cf6cf76c0079b928ec57", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "fsharp"}
// viewer_5570a0.css — portiert nach fsharp
// Quelle: css, Projects@abstractions:css/viewer_5570a0.css
// Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Text

type CssValue =
    | Raw of string
    | Var of string
    | Px of int
    | Pct of float
    | Color of string
    | Auto
    | Inherit
    | Initial
    | Unset

    override this.ToString() =
        match this with
        | Raw s -> s
        | Var name -> $"var(--{name})"
        | Px v -> $"{v}px"
        | Pct v -> $"{v}%"
        | Color c -> c
        | Auto -> "auto"
        | Inherit -> "inherit"
        | Initial -> "initial"
        | Unset -> "unset"

type CssProperty = { Name: string; Value: CssValue }

type Selector =
    | Element of string
    | Class of string
    | Id of string
    | Universal
    | Attribute of string * string option
    | PseudoClass of string * string option
    | PseudoElement of string
    | Combinator of Selector * string * Selector
    | Group of Selector list

    static member (>>=) (a: Selector, b: Selector) = Combinator(a, " ", b)
    static member (>>>) (a: Selector, b: Selector) = Combinator(a, " > ", b)
    static member (+>) (a: Selector, b: Selector) = Combinator(a, " + ", b)
    static member (~>) (a: Selector, b: Selector) = Combinator(a, " ~ ", b)

    override this.ToString() =
        let rec fmt = function
            | Element tag -> tag
            | Class name -> $".{name}"
            | Id name -> $"#{name}"
            | Universal -> "*"
            | Attribute (name, None) -> $"[{name}]"
            | Attribute (name, Some value) -> $"[{name}=\"{value}\"]"
            | PseudoClass (name, None) -> $":{name}"
            | PseudoClass (name, Some arg) -> $":{name}({arg})"
            | PseudoElement name -> $"::{name}"
            | Combinator (left, comb, right) -> $"{fmt left}{comb}{fmt right}"
            | Group selectors -> String.Join(", ", selectors |> List.map fmt)
        fmt this

type AtRule =
    | Media of string * RuleSet list
    | Keyframes of string * Keyframe list
    | Supports of string * RuleSet list
    | Custom of string * string

and RuleSet = { Selector: Selector; Properties: CssProperty list }

and Keyframe = { Selector: string; Properties: CssProperty list }

type CssDocument = { Rules: RuleSet list; AtRules: AtRule list }

let cssVar name = Var name
let px v = Px v
let pct v = Pct v
let color c = Color c
let raw s = Raw s
let auto = Auto

let prop name value = { Name = name; Value = value }

let ruleSet selector props = { Selector = selector; Properties = props }

let media query rules = Media (query, rules)
let keyframes name frames = Keyframes (name, frames)
let supports condition rules = Supports (condition, rules)

let renderValue (v: CssValue) = v.ToString()

let renderProperty (p: CssProperty) = $"{p.Name}: {renderValue p.Value};"

let renderRuleSet (rs: RuleSet) =
    $"{rs.Selector} {{\n  {String.Join("\n  ", rs.Properties |> List.map renderProperty)}\n}}"

let renderKeyframe (kf: Keyframe) =
    $"{kf.Selector} {{\n  {String.Join("\n  ", kf.Properties |> List.map renderProperty)}\n}}"

let rec renderAtRule = function
    | Media (query, rules) ->
        $"@media {query} {{\n{String.Join("\n\n", rules |> List.map renderRuleSet)}\n}}"
    | Keyframes (name, frames) ->
        $"@keyframes {name} {{\n{String.Join("\n\n", frames |> List.map renderKeyframe)}\n}}"
    | Supports (condition, rules) ->
        $"@supports {condition} {{\n{String.Join("\n\n", rules |> List.map renderRuleSet)}\n}}"
    | Custom (name, value) ->
        $"@{name} {value};"

let renderDocument (doc: CssDocument) =
    let rulesStr = String.Join("\n\n", doc.Rules |> List.map renderRuleSet)
    let atRulesStr = String.Join("\n\n", doc.AtRules |> List.map renderAtRule)
    if doc.AtRules.IsEmpty then rulesStr
    elif doc.Rules.IsEmpty then atRulesStr
    else $"{rulesStr}\n\n{atRulesStr}"

let buildViewerCss () =
    let rootVars = [
        prop "--bg" (color "#0f1115")
        prop "--card" (color "#171a21")
        prop "--line" (color "#262b36")
        prop "--text" (color "#f2f4f8")
        prop "--muted" (color "#9aa3b2")
        prop "--tt" (color "#fe2c55")
        prop "--ok" (color "#22c55e")
        prop "--warn" (color "#f59e0b")
        prop "color-scheme" (raw "dark")
    ]

    let lightVars = [
        prop "--bg" (color "#f6f7f9")
        prop "--card" (color "#fff")
        prop "--line" (color "#e3e6ea")
        prop "--text" (color "#16191d")
        prop "--muted" (color "#6b7280")
    ]

    let universalRule = ruleSet Selector.Universal [
        prop "box-sizing" (raw "border-box")
    ]

    let bodyRule = ruleSet (Selector.Element "body") [
        prop "margin" (px 0)
        prop "background" (cssVar "bg")
        prop "color" (cssVar "text")
        prop "font" (raw "15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif")
    ]

    let wrapRule = ruleSet (Selector.Class "wrap") [
        prop "max-width" (px 1180)
        prop "margin" (raw "0 auto")
        prop "padding" (px 16)
    ]

    let headerRule = ruleSet (Selector.Class "header") [
        prop "display" (raw "flex")
        prop "gap" (px 12)
        prop "align-items" (raw "center")
        prop "flex-wrap" (raw "wrap")
        prop "margin-bottom" (px 12)
    ]

    let h1Rule = ruleSet (Selector.Element "h1") [
        prop "font-size" (px 17)
        prop "margin" (px 0)
        prop "font-weight" (raw "650")
    ]

    let badgeRule = ruleSet (Selector.Class "badge") [
        prop "display" (raw "inline-flex")
        prop "align-items" (raw "center")
        prop "gap" (px 6)
        prop "font-size" (raw "11.5px")
        prop "font-weight" (raw "700")
        prop "padding" (raw "3px 10px")
        prop "border-radius" (px 99)
        prop "background" (color "#2a2f3a")
        prop "color" (cssVar "muted")
    ]

    let badgeLiveRule = ruleSet (Selector.Class "badge" >>> Selector.Class "live") [
        prop "background" (cssVar "tt")
        prop "color" (color "#fff")
    ]

    let badgeDotRule = ruleSet (Selector.Class "badge" >>> Selector.Class "dot") [
        prop "width" (px 6)
        prop "height" (px 6)
        prop "border-radius" (raw "50%")
        prop "background" (raw "currentColor")
    ]

    let badgeLiveDotRule = ruleSet (Selector.Class "badge" >>> Selector.Class "live" >>> Selector.Class "dot") [
        prop "animation" (raw "pulse 1.6s infinite")
    ]

    let inputSelectButtonRule = ruleSet (Selector.Group [Selector.Element "input"; Selector.Element "select"; Selector.Element "button"]) [
        prop "font" (raw "inherit")
        prop "border-radius" (px 8)
        prop "border" (raw "1px solid var(--line)")
        prop "background" (cssVar "card")
        prop "color" (cssVar "text")
        prop "padding" (raw "9px 12px")
    ]

    let inputRule = ruleSet (Selector.Element "input") [
        prop "min-width" (px 220)
    ]

    let buttonRule = ruleSet (Selector.Element "button") [
        prop "cursor" (raw "pointer")
        prop "font-weight" (raw "600")
    ]

    let buttonPrimaryRule = ruleSet (Selector.Class "button" >>> Selector.Class "primary") [
        prop "background" (cssVar "tt")
        prop "border-color" (cssVar "tt")
        prop "color" (color "#fff")
    ]

    let rowRule = ruleSet (Selector.Class "row") [
        prop "display" (raw "flex")
        prop "gap" (px 8)
        prop "flex-wrap" (raw "wrap")
        prop "align-items" (raw "center")
        prop "margin-bottom" (px 10)
    ]

    let gridRule = ruleSet (Selector.Class "grid") [
        prop "display" (raw "grid")
        prop "grid-template-columns" (raw "minmax(0,2fr) minmax(280px,1fr)")
        prop "gap" (px 14)
    ]

    let cardRule = ruleSet (Selector.Class "card") [
        prop "background" (cssVar "card")
        prop "border" (raw "1px solid var(--line)")
        prop "border-radius" (px 12)
        prop "padding" (px 14)
    ]

    let playerRule = ruleSet (Selector.Class "player") [
        prop "position" (raw "relative")
        prop "width" (raw "100%")
        prop "aspect-ratio" (raw "9/16")
        prop "max-height" (raw "80vh")
        prop "background" (color "#000")
        prop "border-radius" (px 12)
        prop "overflow" (raw "hidden")
        prop "border" (raw "1px solid var(--line)")
    ]

    let playerIframeRule = ruleSet (Selector.Class "player" >>> Selector.Element "iframe") [
        prop "position" (raw "absolute")
        prop "inset" (px 0)
        prop "width" (raw "100%")
        prop "height" (raw "100%")
        prop "border" (px 0)
    ]

    let phRule = ruleSet (Selector.Class "ph") [
        prop "position" (raw "absolute")
        prop "inset" (px 0)
        prop "display" (raw "flex")
        prop "flex-direction" (raw "column")
        prop "gap" (px 10)
        prop "align-items" (raw "center")
        prop "justify-content" (raw "center")
        prop "color" (cssVar "muted")
        prop "text-align" (raw "center")
        prop "padding" (px 26)
    ]

    let h2Rule = ruleSet (Selector.Element "h2") [
        prop "font-size" (raw "11.5px")
        prop "text-transform" (raw "uppercase")
        prop "letter-spacing" (raw ".05em")
        prop "color" (cssVar "muted")
        prop "margin" (raw "0 0 8px")
        prop "font-weight" (raw "650")
    ]

    let metaRule = ruleSet (Selector.Class "meta") [
        prop "color" (cssVar "muted")
        prop "font-size" (px 13)
    ]

    let strongRule = ruleSet (Selector.Class "strong") [
        prop "color" (cssVar "text")
        prop "font-weight" (raw "600")
    ]

    let streamRule = ruleSet (Selector.Class "stream") [
        prop "display" (raw "flex")
        prop "gap" (px 10)
        prop "padding" (raw "6px 0")
        prop "border-bottom" (raw "1px solid var(--line)")
        prop "font-size" (px 13)
    ]

    let streamLastChildRule = ruleSet (Selector.Class "stream" >>> Selector.PseudoClass ("last-child", None)) [
        prop "border-bottom" (px 0)
    ]

    let streamWhenRule = ruleSet (Selector.Class "stream" >>> Selector.Class "when") [
        prop "color" (cssVar "muted")
        prop "white-space" (raw "nowrap")
        prop "font-variant-numeric" (raw "tabular-nums")
    ]

    let streamTRule = ruleSet (Selector.Class "stream" >>> Selector.Class "t") [
        prop "flex" (raw "1")
        prop "min-width" (px 0)
        prop "overflow" (raw "hidden")
        prop "text-overflow" (raw "ellipsis")
        prop "white-space" (raw "nowrap")
    ]

    let streamNowRule = ruleSet (Selector.Class "stream" >>> Selector.Class "now") [
        prop "color" (cssVar "tt")
        prop "font-weight" (raw "650")
    ]

    let hintRule = ruleSet (Selector.Class "hint") [
        prop "font-size" (raw "12.5px")
        prop "color" (cssVar "muted")
        prop "line-height" (raw "1.45")
        prop "margin-top" (px 10)
    ]

    let aRule = ruleSet (Selector.Element "a") [
        prop "color" (cssVar "tt")
    ]

    let aHoverRule = ruleSet (Selector.Element "a" >>> Selector.PseudoClass ("hover", None)) [
        prop "text-decoration" (raw "underline")
    ]

    let codeRule = ruleSet (Selector.Element "code") [
        prop "background" (raw "rgba(127,127,127,.15)")
        prop "padding" (raw "1px 5px")
        prop "border-radius" (px 4)
        prop "font-size" (raw "12.5px")
        prop "font-family" (raw "ui-monospace,SFMono-Regular,Menlo,monospace")
    ]

    let pulseKeyframes = keyframes "pulse" [
        { Selector = "0%, 100%"; Properties = [ prop "opacity" (raw "1") ] }
        { Selector = "50%"; Properties = [ prop "opacity" (raw ".25") ] }
    ]

    let lightMedia = media "(prefers-color-scheme: light)" [
        ruleSet (Selector.PseudoClass ("root", None)) lightVars
    ]

    let gridMedia = media "(max-width: 900px)" [
        ruleSet (Selector.Class "grid") [
            prop "grid-template-columns" (raw "1fr")
        ]
    ]

    { Rules = [
        ruleSet (Selector.PseudoClass ("root", None)) rootVars
        universalRule
        bodyRule
        wrapRule
        headerRule
        h1Rule
        badgeRule
        badgeLiveRule
        badgeDotRule
        badgeLiveDotRule
        inputSelectButtonRule
        inputRule
        buttonRule
        buttonPrimaryRule
        rowRule
        gridRule
        cardRule
        playerRule
        playerIframeRule
        phRule
        h2Rule
        metaRule
        strongRule
        streamRule
        streamLastChildRule
        streamWhenRule
        streamTRule
        streamNowRule
        hintRule
        aRule
        aHoverRule
        codeRule
    ]; AtRules = [ pulseKeyframes; lightMedia; gridMedia ] }

[<EntryPoint>]
let main args =
    let outputPath =
        match args with
        | [| path |] -> path
        | _ -> "viewer_5570a0.css"

    let doc = buildViewerCss ()
    let css = renderDocument doc
    File.WriteAllText(outputPath, css, Encoding.UTF8)
    printfn "Generated %s (%d bytes)" outputPath css.Length
    0
