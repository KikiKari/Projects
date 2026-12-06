// abstraction-provenance: {"artifact_sha256": "a919b5a156dbe36cef5b00613217073911dc54d987aa2af96860393e9df3cf52", "source_sha256": "00c1d1d7de62d2b85d6100daf14f4f2bbdd51845b428503d510d79fb6ee5bc72", "target_language": "fsharp"}
// sidepanel.html — portiert nach fsharp
// Quelle: html, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.html
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

module SidePanelGenerator

open System
open System.IO

type HtmlElement =
    | Text of string
    | Element of string * (string * string) list * HtmlElement list

let rec renderElement (element: HtmlElement) =
    match element with
    | Text text -> text
    | Element (tag, attrs, children) ->
        let attrString = 
            attrs 
            |> List.map (fun (k, v) -> sprintf "%s=\"%s\"" k (v.Replace("\"", "&quot;")))
            |> String.concat " "
        let openingTag = 
            if String.IsNullOrEmpty attrString then
                sprintf "<%s>" tag
            else
                sprintf "<%s %s>" tag attrString
        let closingTag = sprintf "</%s>" tag
        let innerHtml = 
            children 
            |> List.map renderElement 
            |> String.concat ""
        if String.IsNullOrEmpty innerHtml && tag <> "textarea" && tag <> "input" && tag <> "br" && tag <> "hr" then
            sprintf "%s%s%s" openingTag innerHtml closingTag
        else
            sprintf "%s%s%s" openingTag innerHtml closingTag

let htmlDoc (children: HtmlElement list) =
    let docType = "<!DOCTYPE html>"
    let html = Element("html", ["lang", "de"], children)
    sprintf "%s\n%s" docType (renderElement html)

let head (children: HtmlElement list) =
    Element("head", [], children)

let body (children: HtmlElement list) =
    Element("body", [], children)

let meta (attrs: (string * string) list) =
    Element("meta", attrs, [])

let title text =
    Element("title", [], [Text text])

let link (attrs: (string * string) list) =
    Element("link", attrs, [])

let p (attrs: (string * string) list) (children: HtmlElement list) =
    Element("p", attrs, children)

let main (children: HtmlElement list) =
    Element("main", [], children)

let section (attrs: (string * string) list) (children: HtmlElement list) =
    Element("section", attrs, children)

let div (attrs: (string * string) list) (children: HtmlElement list) =
    Element("div", attrs, children)

let span (attrs: (string * string) list) (children: HtmlElement list) =
    Element("span", attrs, children)

let h2 (attrs: (string * string) list) (children: HtmlElement list) =
    Element("h2", attrs, children)

let button (attrs: (string * string) list) (children: HtmlElement list) =
    Element("button", attrs, children)

let input (attrs: (string * string) list) =
    Element("input", attrs, [])

let output (attrs: (string * string) list) (children: HtmlElement list) =
    Element("output", attrs, children)

let label (attrs: (string * string) list) (children: HtmlElement list) =
    Element("label", attrs, children)

let select (attrs: (string * string) list) (children: HtmlElement list) =
    Element("select", attrs, children)

let option (attrs: (string * string) list) (children: HtmlElement list) =
    Element("option", attrs, children)

let script (attrs: (string * string) list) =
    Element("script", attrs, [])

let renderToFile filePath (doc: HtmlElement) =
    let content = renderElement doc
    File.WriteAllText(filePath, content)

[<EntryPoint>]
let main argv =
    let doc = htmlDoc [
        head [
            meta ["charset", "utf-8"]
            meta ["name", "viewport"; "content", "width=device-width, initial-scale=1"]
            title "TikTok LIVE Companion"
            link ["rel", "stylesheet"; "href", "sidepanel.css"]
            link ["rel", "stylesheet"; "href", "icon-controls.css"]
            link ["rel", "stylesheet"; "href", "status-overview-panel.css"]
        ]
        body [
            p ["id", "page-title"; "hidden", ""] []
            main [
                section ["aria-labelledby", "chat-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "chat-heading"] [Text "Chat"]
                        div ["class", "title-actions"] [
                            span ["id", "chat-led"; "class", "status-led off"; "role", "status"; "aria-label", "Chat inaktiv"; "title", "Chat inaktiv"] []
                            button ["id", "chat-count"; "class", "count count-button"; "type", "button"; "aria-haspopup", "dialog"; "title", "Gesammelte Chatzeilen öffnen"] [Text "0"]
                            button ["id", "refresh-chat"; "class", "secondary compact"; "title", "Chatanzeige leeren"] [Text "Reset"]
                            button ["id", "toggle-speech"; "class", "secondary compact"; "aria-pressed", "false"; "aria-label", "Vorlesen"] [Text "On"]
                            span ["id", "speech-led"; "class", "status-led off"; "role", "status"; "aria-label", "Vorlesen inaktiv"; "title", "Vorlesen inaktiv"] []
                        ]
                    ]
                    div ["id", "chat-list"; "class", "chat-list empty"; "role", "log"; "aria-live", "polite"; "aria-relevant", "additions"; "aria-label", "Die letzten fünf bereinigten Chatnachrichten"] [Text "Noch keine Chatnachrichten erkannt."]
                    p ["id", "speech-status"; "role", "status"; "class", "inline-status"] [Text "Vorlesen ist ausgeschaltet."]
                    div ["class", "control-label"] [
                        label ["for", "speech-volume"] [Text "Vorleselautstärke"]
                        output ["id", "speech-volume-output"; "for", "speech-volume"] [Text "100%"]
                    ]
                    input ["id", "speech-volume"; "type", "range"; "min", "0"; "max", "100"; "step", "5"; "value", "50"] []
                    div ["class", "button-row"] [
                        button ["id", "service-action"; "class", "secondary"] [Text "Sprachdienst"]
                        button ["id", "sherpa-action"; "class", "secondary"] [Text "Sherpa"]
                        button ["id", "open-speech-settings"; "class", "secondary compact settings-button"; "type", "button"; "aria-label", "Erweiterte Einstellungen öffnen"; "aria-haspopup", "dialog"; "title", "Einstellungen"] []
                    ]
                    p ["id", "service-status"; "class", "inline-status"] [Text "Lokaler Sprachdienst noch nicht geprüft."]
                    div ["id", "service-setup"; "class", "inline-status"; "hidden", ""] [
                        button ["id", "copy-service-setup"; "class", "secondary compact"] [Text "Installation abschließen!"]
                    ]
                ]
                section ["aria-labelledby", "stats-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "stats-heading"] [Text "LIVE-Information"]
                        span ["id", "stats-live"; "class", "live-indicator"] [Text "warte"]
                    ]
                    div ["id", "live-stats"; "class", "status-grid stats-grid"] []
                    p ["id", "stats-status"; "class", "inline-status"] []
                ]
                section ["id", "page-info-section"; "aria-labelledby", "page-info-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "page-info-heading"] [Text "PROFIL-Information"]
                        div ["class", "title-actions"] [
                            span ["id", "page-info-source"; "class", "live-indicator"] [Text "Metadaten"]
                            button ["id", "refresh-page-info"; "class", "secondary compact"; "title", "Refresh"] [Text "Refresh"]
                            button ["id", "force-page-info"; "class", "secondary compact danger-outline"] [Text "Force"]
                        ]
                    ]
                    div ["id", "profile-info"; "class", "profile-info"; "hidden", ""] []
                    div ["id", "summary-info"; "class", "summary-info"] []
                ]
                section ["aria-labelledby", "hook-heading"] [
                    div ["class", "section-title header-controls"] [
                        h2 ["id", "hook-heading"] [Text "Connection"]
                        div ["class", "title-actions"] [
                            button ["id", "reset-tab"; "class", "secondary compact danger-outline"; "title", "Reset"] [Text "Reset"]
                            input ["id", "hook-autostart"; "type", "checkbox"; "aria-label", "Hook dauerhaft"; "title", "Hook dauerhaft: Off"] []
                            span ["class", "status-led off"; "data-switch-status", "hook-autostart"; "role", "status"] []
                        ]
                    ]
                    div ["class", "button-row"] [
                        button ["id", "toggle-hook"; "class", "primary"; "aria-label", "Connection"; "aria-pressed", "false"] [Text "On"]
                        button ["id", "open-connection-settings"; "class", "secondary compact settings-button"; "type", "button"; "aria-label", "Connection-Einstellungen öffnen"; "aria-haspopup", "dialog"] []
                        button ["id", "open-embed-live"; "class", "secondary"] [Text "Embed"]
                        button ["id", "open-normal-live"; "class", "secondary"] [Text "Browser"]
                        button ["id", "player-vlc-frame"; "class", "secondary compact"] [Text "Player"]
                    ]
                    div ["class", "connection-status"] [
                        span ["id", "hook-led"; "class", "status-led off"; "role", "status"; "aria-label", "Hook inaktiv"; "title", "Hook inaktiv"] []
                        p ["id", "hook-status"; "class", "inline-status"] []
                    ]
                    p ["id", "embed-startup-status"; "class", "inline-status"; "role", "status"; "aria-live", "polite"; "hidden", ""] []
                    button ["id", "cancel-embed-startup"; "class", "secondary"; "hidden", ""] [Text "Embed-Start abbrechen"]
                    p ["id", "hook-reconnect-status"; "class", "inline-status"; "role", "status"] [Text "Hook-Reconnect: aus"]
                    p ["id", "player-recovery-status"; "class", "inline-status"; "role", "status"] [Text "Player-Recovery: aus"]
                ]
                section ["aria-labelledby", "player-heading"] [
                    div ["class", "section-title header-controls"] [
                        h2 ["id", "player-heading"] [Text "Player"]
                        div ["class", "title-actions"] [
                            button ["id", "player-replay"; "class", "secondary compact"; "title", "Neu laden"] [Text "Neu laden"]
                            input ["id", "limiter-enabled"; "type", "checkbox"; "aria-label", "Pegelschutz"; "title", "Pegelschutz: Off"] []
                            span ["class", "status-led off"; "data-switch-status", "limiter-enabled"; "role", "status"] []
                        ]
                    ]
                    div ["class", "player-controls"; "role", "group"; "aria-label", "TikTok-Player steuern"] [
                        button ["id", "player-play"; "class", "secondary compact"] [Text "Play"]
                        button ["id", "player-mute"; "class", "secondary compact"] [Text "Mute"]
                        button ["id", "player-pip"; "class", "secondary compact"] [Text "Bild-in-Bild"]
                        button ["id", "player-fullscreen"; "class", "secondary compact"] [Text "Vollbild"]
                        button ["id", "player-report"; "class", "secondary compact danger-outline"] [Text "Meldung"]
                    ]
                    div ["class", "audio-controls"] [
                        div ["class", "control-label"] [
                            label ["for", "player-volume"] [Text "Lautstärke"]
                            output ["id", "player-volume-output"; "for", "player-volume"] [Text "–"]
                        ]
                        input ["id", "player-volume"; "type", "range"; "min", "0"; "max", "100"; "step", "1"; "value", "100"] []
                        div ["class", "audio-meter-row"] [
                            span [Text "Spitzenpegel"]
                            strong ["id", "player-peak"] [Text "–"]
                        ]
                        div ["class", "control-label"] [
                            label ["for", "limiter-strength"] [Text "Schutzstärke"]
                            output ["id", "limiter-strength-output"; "for", "limiter-strength"] [Text "30"]
                        ]
                        input ["id", "limiter-strength"; "type", "range"; "min", "0"; "max", "100"; "step", "1"; "value", "30"] []
                    ]
                    p ["id", "multi-guest-status"; "class", "inline-status"] [Text "Verbundene Streams: noch nicht erkannt."]
                    p ["id", "player-status"; "role", "status"; "class", "inline-status"] [Text "Warte auf den TikTok-Player."]
                    span ["id", "player-time"; "class", "player-time"; "hidden", ""] [Text "–"]
                ]
                section ["aria-labelledby", "top-chatters-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "top-chatters-heading"] [Text "Top-Chatter"]
                        button ["id", "open-audience"; "class", "secondary compact"] [Text "Zuschauer*innen"]
                    ]
                    p ["id", "team-tag-status"; "class", "inline-status"] [Text "Teamkürzel: noch nicht erkannt."]
                    div ["id", "top-chatters"; "class", "top-chatters empty"] [Text "Noch keine Personen im Chat beobachtet."]
                    div ["id", "top-chatters-actions"; "class", "top-chatters-actions"; "hidden", ""] [
                        button ["id", "top-chatters-reset"; "class", "top-chatter-link"; "type", "button"; "hidden", ""] [Text "Reset"]
                        button ["id", "top-chatters-more"; "class", "top-chatter-link"; "type", "button"] [Text "mehr…"]
                    ]
                ]
                section ["id", "recommendations-section"; "aria-labelledby", "recommendations-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "recommendations-heading"] [Text "LIVE-Empfehlungen"]
                        span ["id", "recommendation-status"; "class", "live-indicator"] [Text "bereit"]
                    ]
                    div ["class", "recommendation-controls"] [
                        label [
                            span [Text "Anzahl"]
                            input ["id", "recommendation-limit"; "type", "number"; "min", "1"; "max", "300"; "step", "1"; "value", "20"; "inputmode", "numeric"]
                        ]
                        label [
                            span [Text "Sortierung"]
                            select ["id", "recommendation-sort"] [
                                option ["value", "tiktok"] [Text "TikTok-Reihenfolge"]
                                option ["value", "viewers"] [Text "Zuschauer*innen"]
                            ]
                        ]
                    ]
                    div ["class", "button-row"] [
                        button ["id", "scan-recommendations"; "class", "primary"] [Text "Empfehlungen scannen"]
                        button ["id", "cancel-recommendations"; "class", "secondary"; "hidden", ""] [Text "Abbrechen"]
                    ]
                    p ["id", "recommendation-progress"; "class", "inline-status"; "aria-live", "polite"] [Text "Noch kein Scan gestartet."]
                    div ["id", "recommendation-list"; "class", "recommendation-list empty"] [Text "Noch keine Empfehlungen erfasst."]
                    div ["id", "recommendation-actions"; "class", "top-chatters-actions"; "hidden", ""] [
                        button ["id", "recommendation-more"; "class", "top-chatter-link"; "type", "button"] [Text "mehr…"]
                    ]
                ]
                section ["aria-labelledby", "overview-heading"] [
                    div ["class", "section-title header-controls"] [
                        h2 ["id", "overview-heading"] [Text "STATUS-Monitor"]
                        div ["class", "title-actions"] [
                            button ["id", "overview-settings"; "class", "secondary compact"; "type", "button"; "aria-label", "Monitor Einstellungen"] [Text "Monitor Einstellungen"]
                            button ["id", "overview-reset"; "class", "secondary compact"; "type", "button"; "aria-label", "Streamnamen leeren"] [Text "Streamnamen leeren"]
                            input ["id", "overview-enabled"; "type", "checkbox"; "aria-label", "LIVE-Prüfung"] []
                            span ["class", "status-led off"; "data-switch-status", "overview-enabled"; "role", "status"] []
                        ]
                    ]
                    div ["id", "overview-rows"] []
                    div ["class", "button-row overview-actions"] [
                        button ["id", "overview-check"; "class", "secondary"; "type", "button"; "aria-label", "Jetzt prüfen"; "title", "Jetzt prüfen"] []
                        button ["id", "overview-copy"; "class", "secondary"] [Text "Alle kopieren"]
                        button ["id", "overview-open"; "class", "primary"] [Text "Overview"]
                    ]
                    div ["class", "top-chatters-actions"] [
                        button ["id", "overview-collapse"; "class", "top-chatter-link"; "type", "button"; "hidden", ""] [Text "Reset"]
                        button ["id", "overview-more"; "class", "top-chatter-link"; "type", "button"] [Text "mehr…"]
                    ]
                    p ["id", "overview-message"; "class", "overview-visually-hidden"; "role", "status"] []
                ]
                section ["aria-labelledby", "caption-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "caption-heading"] [Text "Titel"]
                        button ["id", "scan"; "class", "secondary"] [Text "Status"]
                    ]
                    div ["id", "caption-status"; "class", "status-grid"] []
                    button ["id", "enable-captions"; "class", "primary"] [Text "Untertitel"]
                    p ["id", "caption-action-status"; "role", "status"; "class", "inline-status action-status"] []
                ]
                section ["aria-labelledby", "song-heading"] [
                    div ["class", "section-title header-controls"] [
                        h2 ["id", "song-heading"] [Text "Songs"]
                        div ["class", "title-actions"] [
                            input ["id", "song-enabled"; "type", "checkbox"; "aria-label", "Songerkennung"; "title", "Songerkennung: Off"] []
                            span ["id", "song-led"; "class", "status-led off"; "data-switch-status", "song-enabled"; "role", "status"; "aria-label", "Songerkennung inaktiv"] []
                        ]
                    ]
                    button ["id", "recognize-song"; "class", "primary"; "disabled", ""] [Text "Jetzt erkennen"]
                    p ["id", "song-status"; "class", "inline-status"] []
                    div ["id", "song-result"; "class", "song-result"; "hidden", ""] []
                ]
                section ["aria-labelledby", "links-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "links-heading"] [Text "HAR-Logs"]
                        span ["id", "media-count"; "class", "count"] [Text "0"]
                    ]
                    div ["id", "media-list"; "class", "list empty"] [Text "Noch keine FLV-/HLS-Links erkannt."]
                ]
                section ["aria-labelledby", "log-heading"] [
                    div ["class", "section-title header-controls"] [
                        h2 ["id", "log-heading"] [Text "LIVE-Logs"]
                        div ["class", "title-actions"] [
                            span ["class", "status-led off"; "data-counter-status", "caption-count"; "role", "status"] []
                            span ["id", "caption-count"; "class", "count"] [Text "0"]
                            button ["id", "clear"; "class", "ghost compact"; "title", "Reset"] [Text "Reset"]
                            input ["id", "live-logs-enabled"; "type", "checkbox"; "aria-label", "LIVE-Logs"; "title", "LIVE-Logs: Off"] []
                            span ["class", "status-led off"; "data-switch-status", "live-logs-enabled"; "role", "status"; "aria-label", "LIVE-Logs: deaktiviert"] []
                        ]
                    ]
                    div ["class", "button-row"] [
                        button ["id", "export-log"; "class", "secondary"] [Text "JSON-L-Export"]
                        button ["id", "export-caption-raw"; "class", "secondary"] [Text "RAW-JSON-Export"]
                    ]
                    div ["id", "caption-list"; "class", "list empty"] [Text "Noch keine CaptionMessages empfangen."]
                ]
                section ["aria-labelledby", "debug-heading"] [
                    div ["class", "section-title header-controls"] [
                        h2 ["id", "debug-heading"] [Text "Debugmodus"]
                        div ["class", "title-actions"] [
                            span ["class", "status-led off"; "data-counter-status", "debug-count"; "role", "status"] []
                            span ["id", "debug-count"; "class", "count"] [Text "0"]
                            button ["id", "clear-debug"; "class", "ghost compact"; "title", "Reset"] [Text "Reset"]
                            input ["id", "debug-enabled"; "type", "checkbox"; "aria-label", "Diagnoseereignisse für diesen Tab protokollieren"; "title", "Diagnoseereignisse für diesen Tab protokollieren: Off"] []
                            span ["class", "status-led off"; "data-switch-status", "debug-enabled"; "role", "status"] []
                        ]
                    ]
                    div ["class", "button-row"] [
                        button ["id", "export-debug"; "class", "secondary"] [Text "Debug exportieren"]
                    ]
                    p ["class", "muted small"] []
                ]
                div ["id", "audience-modal"; "class", "modal-backdrop"; "hidden", ""] [
                    section ["class", "modal"; "role", "dialog"; "aria-modal", "true"; "aria-labelledby", "audience-heading"] [
                        div ["class", "section-title"] [
                            h2 ["id", "audience-heading"] [Text "Im Chat beobachtete Personen"]
                            button ["id", "close-audience"; "class", "secondary compact"; "aria-label", "Übersicht schließen"] [Text "Schließen"]
                        ]
                        p ["id", "audience-limit"; "class", "inline-status"] []
                        div ["id", "audience-list"; "class", "audience-list"] []
                    ]
                ]
                div ["id", "speech-settings-modal"; "class", "modal-backdrop"; "hidden", ""] [
                    section ["class", "modal"; "role", "dialog"; "aria-modal", "true"; "aria-labelledby", "speech-settings-heading"] [
                        div ["class", "section-title"] [
                            h2 ["id", "speech-settings-heading"] [Text "Erweiterte Einstellungen"]
                            button ["id", "close-speech-settings"; "class", "secondary compact"; "aria-label", "Einstellungen schließen"] [Text "Schließen"]
                        ]
                        div ["class", "settings-grid speech-integration-settings"] [
                            label ["class", "icon-style-setting"] [
                                span [Text "Icon-Stil"]
                                select ["id", "icon-style"] [
                                    option ["value", "plastisch"] [Text "3D / Plastisch"]
                                    option ["value", "glass"] [Text "Glass / Realistisch"]
                                    option ["value", "linear"] [Text "Minimal / Linear"]
                                ]
                            ]
                            label [] [
                                span [Text "Sprache"]
                                select ["id", "speech-language"] [
                                    option ["value", "auto"] [Text "Auto"]
                                    option ["value", "de-DE"] [Text "Deutsch"]
                                    option ["value", "en-US"] [Text "Englisch"]
                                    option ["value", "ru-RU"] [Text "Russisch"]
                                    option ["value", "uk-UA"] [Text "Ukrainisch"]
                                    option ["value", "bg-BG"] [Text "Bulgarisch"]
                                    option ["value", "sr-RS"] [Text "Serbisch"]
                                    option ["value", "kk-KZ"] [Text "Kasachisch"]
                                    option ["value", "zh-CN"] [Text "Chinesisch"]
                                    option ["value", "ja-JP"] [Text "Japanisch"]
                                    option ["value", "ko-KR"] [Text "Koreanisch"]
                                    option ["value", "ar-JO"] [Text "Arabisch"]
                                    option ["value", "fa-IR"] [Text "Persisch"]
                                    option ["value", "ur-PK"] [Text "Urdu"]
                                    option ["value", "hi-IN"] [Text "Hindi"]
                                    option ["value", "ne-NP"] [Text "Nepali"]
                                    option ["value", "ml-IN"] [Text "Malayalam"]
                                ]
                            ]
                            label [] [
                                span [Text "Stimme"]
                                select ["id", "speech-voice"] [
                                    option ["value", ""] [Text "Standard"]
                                ]
                            ]
                            label ["id", "audd-token-setting"] [
                                span ["id", "audd-token-label"] [
                                    Text "AudD API-Token (optional - "
                                    a ["href", "https://audd.io/"; "target", "_blank"; "rel", "noopener noreferrer"] [Text "https://AudD.io"]
                                    Text " Trial/Paid)"
                                ]
                                input ["id", "audd-token"; "type", "password"; "autocomplete", "off"; "spellcheck", "false"]
                            ]
                            label ["id", "pairing-code-setting"] [
                                span [Text "Pairing-Code"]
                                input ["id", "pairing-code"; "type", "password"; "autocomplete", "off"; "spellcheck", "false"]
                            ]
                            label [] [
                                span [Text "Universal API-Key"]
                                input ["id", "universal-caption-api-key"; "type", "password"; "autocomplete", "off"; "spellcheck", "false"]
                            ]
                        ]
                        label ["class", "option-row"] [
                            input ["id", "speak-names"; "type", "checkbox"; "checked", "checked"]
                            Text " Chatnamen sprechen"
                        ]
                        label ["class", "option-row"] [
                            input ["id", "shorten-names"; "type", "checkbox"]
                            Text " Chatnamen kürzen"
                        ]
                        label ["class", "option-row auto-chat-refresh"] [
                            input ["id", "auto-chat-refresh"; "type", "checkbox"]
                            Text " Auto-Chat Refresh "
                            input ["id", "auto-chat-refresh-minutes"; "type", "number"; "min", "1"; "max", "60"; "step", "1"; "value", "5"; "inputmode", "numeric"; "aria-label", "Auto-Chat-Refresh in Minuten"]
                            Text "min."
                        ]
                        label ["class", "option-row"] [
                            input ["id", "game-mode"; "type", "checkbox"]
                            Text " Game-Mode (Spam-, Emoji, usw. Chatfilter)"
                        ]
                        div ["class", "option-row external-speech-trigger-row"] [
                            label [
                                input ["id", "filter-external-speech-triggers"; "type", "checkbox"]
                                Text " Trigger filtern (ext. Sprachdienste)"
                            ]
                            input ["id", "external-speech-trigger-characters"; "type", "text"; "value", "."; "maxlength", "10"; "aria-label", "Triggerzeichen, maximal fünf Sonderzeichen"; "autocomplete", "off"; "spellcheck", "false"]
                        ]
                        label ["class", "option-row"] [
                            input ["id", "keep-speech-active"; "type", "checkbox"; "aria-label", "Vorlesen dauerhaft"; "title", "Vorlesen dauerhaft: Off"]
                            Text " Vorlesen dauerhaft"
                        ]
                    ]
                ]
                div ["id", "chat-history-modal"; "class", "modal-backdrop"; "hidden", ""] [
                    section ["class", "modal"; "role", "dialog"; "aria-modal", "true"; "aria-labelledby", "chat-history-heading"] [
                        div ["class", "section-title"] [
                            h2 ["id", "chat-history-heading"] [Text "Gesammelte Chatnachrichten"]
                            button ["id", "close-chat-history"; "class", "secondary compact"; "aria-label", "Chatzeilen schließen"] [Text "Schließen"]
                        ]
                        p ["id", "chat-history-limit"; "class", "inline-status"] []
                        div ["id", "chat-history-list"; "class", "chat-history-list"] []
                    ]
                ]
                div ["id", "recommendation-modal"; "class", "modal-backdrop"; "hidden", ""] [
                    section ["class", "modal"; "role", "dialog"; "aria-modal", "true"; "aria-labelledby", "recommendation-modal-heading"] [
                        div ["class", "section-title"] [
                            h2 ["id", "recommendation-modal-heading"] [Text "Gescannte LIVE-Empfehlungen"]
                            button ["id", "close-recommendations"; "class", "secondary compact"; "aria-label", "Empfehlungen schließen"] [Text "Schließen"]
                        ]
                        div ["id", "recommendation-modal-list"; "class", "recommendation-list"] []
                    ]
                ]
                p ["id", "notice"; "role", "alert"; "class", "notice"] []
            ]
            div ["id", "connection-settings-modal"; "class", "modal-backdrop"; "hidden", ""] [
                section ["class", "modal"; "role", "dialog"; "aria-modal", "true"; "aria-labelledby", "connection-settings-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "connection-settings-heading"] [Text "Connection-Einstellungen"]
                        button ["id", "close-connection-settings"; "class", "secondary compact"] [Text "Schließen"]
                    ]
                    label ["class", "option-row top-setting"] [
                        input ["id", "connection-top"; "type", "checkbox"]
                        Text " Connection @ Top"
                    ]
                    label ["class", "option-row quick-recover-setting"] [
                        input ["id", "hook-reconnect"; "type", "checkbox"]
                        Text " Hook-Reconnect "
                        input ["id", "hook-reconnect-seconds"; "type", "number"; "min", "1"; "max", "59"; "step", "1"; "value", "3"; "inputmode", "numeric"; "aria-label", "Hook-Reconnect-Wartezeit in Sekunden"]
                        Text "Sek."
                    ]
                    label ["class", "option-row quick-recover-setting"] [
                        input ["id", "quick-recover"; "type", "checkbox"]
                        Text " Player-Recovery "
                        input ["id", "quick-recover-seconds"; "type", "number"; "min", "1"; "max", "59"; "step", "1"; "value", "3"; "inputmode", "numeric"; "aria-label", "Player-Recovery-Bestätigungszeit in Sekunden"]
                        Text "Sek."
                    ]
                ]
            ]
            div ["id", "overview-settings-modal"; "class", "modal-backdrop"; "hidden", ""] [
                section ["class", "modal monitor-settings"; "role", "dialog"; "aria-modal", "true"; "aria-labelledby", "overview-settings-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "overview-settings-heading"] [Text "Monitor Einstellungen"]
                        button ["id", "overview-settings-close"; "class", "secondary compact"] [Text "Schließen"]
                    ]
                    label [
                        Text "Prüfintervall (Minuten) "
                        input ["id", "overview-interval"; "type", "number"; "min", "1"; "max", "60"; "value", "5"]
                    ]
                    label [
                        Text "Maximale Links pro Stream "
                        input ["id", "overview-max-links"; "type", "number"; "min", "5"; "max", "30"; "value", "5"]
                    ]
                    label ["class", "option-row"] [
                        input ["id", "overview-top"; "type", "checkbox"]
                        Text " Monitor @ Top"
                    ]
                    label ["class", "option-row"] [
                        input ["id", "overview-show-links"; "type", "checkbox"]
                        Text " Streamlinks anzeigen"
                    ]
                    label ["class", "option-row"] [
                        input ["id", "overview-auto-sort"; "type", "checkbox"]
                        Text " Online-Streams automatisch sortieren"
                    ]
                    label ["class", "option-row"] [
                        input ["id", "overview-reverse"; "type", "checkbox"]
                        Text " Übersicht von unten nach oben"
                    ]
                    label ["class", "option-row"] [
                        input ["id", "overview-grid2"; "type", "checkbox"]
                        Text " Übersicht 2×2"
                    ]
                    label ["class", "option-row"] [
                        input ["id", "overview-skip-online"; "type", "checkbox"]
                        Text " Online-Streams nicht erneut prüfen"
                    ]
                ]
            ]
            div ["id", "overview-links-modal"; "class", "modal-backdrop"; "hidden", ""] [
                section ["class", "modal"; "role", "dialog"; "aria-modal", "true"; "aria-labelledby", "overview-links-heading"] [
                    div ["class", "section-title"] [
                        h2 ["id", "overview-links-heading"] [Text "Streamlinks"]
                        button ["id", "overview-links-close"; "class", "secondary compact"] [Text "Schließen"]
                    ]
                    div ["id", "overview-links-list"] []
                ]
            ]
        ]
    ]

    let scripts = [
        script ["src", "content-core.js"]
        script ["src", "sidepanel.js"]
        script ["src", "status-overview-panel.js"]
        script ["src", "icon-controls.js"]
    ]

    let finalDoc = 
        match doc with
        | Element ("html", attrs, children) -> 
            Element ("html", attrs, children @ scripts)
        | _ -> doc

    let outputPath = "sidepanel.html"
    renderToFile outputPath finalDoc
    printfn "Datei '%s' erfolgreich erzeugt." outputPath
    0
