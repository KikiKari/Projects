#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "5f8cb959f2f2174682de9c9ce819da53e711bb712d01b6de8918b9599b594876", "source_sha256": "6f0520ae03891dc25c6d08a38907c3c9c1c5f8bb7d8a33172bd65cf6a1d074d9", "target_language": "lua"}
-- sidepanel.html — portiert nach lua
-- Quelle: html, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/browser-extension/sidepanel.html
-- Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

local function E(tag, attrs, ...)
  return {
    tag = tag,
    attrs = attrs or {},
    children = { ... }
  }
end

local void_tags = {
  area = true, base = true, br = true, col = true, embed = true,
  hr = true, img = true, input = true, link = true, meta = true,
  param = true, source = true, track = true, wbr = true
}

local function escape(value, attribute)
  local result = tostring(value)
    :gsub("&", "&amp;")
    :gsub("<", "&lt;")
    :gsub(">", "&gt;")
  if attribute then
    result = result:gsub('"', "&quot;")
  end
  return result
end

local function serialize(node)
  if type(node) == "string" or type(node) == "number" then
    return escape(node, false)
  end

  local result = { "<", node.tag }
  local names = {}
  for name in pairs(node.attrs) do
    names[#names + 1] = name
  end
  table.sort(names)

  for _, name in ipairs(names) do
    local value = node.attrs[name]
    if value ~= false and value ~= nil then
      if value == true then
        result[#result + 1] = " " .. name
      else
        result[#result + 1] = " " .. name .. '="' .. escape(value, true) .. '"'
      end
    end
  end

  result[#result + 1] = ">"
  if not void_tags[node.tag] then
    for _, child in ipairs(node.children) do
      result[#result + 1] = serialize(child)
    end
    result[#result + 1] = "</" .. node.tag .. ">"
  end
  return table.concat(result)
end

local document = E("html", { lang = "de" },
  E("head", {},
    E("meta", { charset = "utf-8" }),
    E("meta", { name = "viewport", content = "width=device-width, initial-scale=1" }),
    E("title", {}, "TikTok LIVE Companion"),
    E("link", { rel = "stylesheet", href = "sidepanel.css" })
  ),
  E("body", {},
    E("header", {},
      E("p", { id = "page-title", class = "muted" }, "Kein TikTok-Tab ausgewählt")
    ),
    E("main", {},
      E("section", { ["aria-labelledby"] = "chat-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "chat-heading" }, "Chat"),
          E("div", { class = "title-actions" },
            E("span", { id = "chat-led", class = "status-led off", role = "status", ["aria-label"] = "Chat inaktiv", title = "Chat inaktiv" }),
            E("button", { id = "chat-count", class = "count count-button", type = "button", ["aria-haspopup"] = "dialog", title = "Gesammelte Chatzeilen öffnen" }, "0"),
            E("button", { id = "refresh-chat", class = "secondary compact", title = "Chatanzeige leeren" }, "Refresh"),
            E("button", { id = "toggle-speech", class = "secondary compact", ["aria-pressed"] = "false", ["aria-label"] = "Vorlesen" }, "On"),
            E("span", { id = "speech-led", class = "status-led off", role = "status", ["aria-label"] = "Vorlesen inaktiv", title = "Vorlesen inaktiv" })
          )
        ),
        E("div", { id = "chat-list", class = "chat-list empty", role = "log", ["aria-live"] = "polite", ["aria-relevant"] = "additions", ["aria-label"] = "Die letzten fünf bereinigten Chatnachrichten" }, "Noch keine Chatnachrichten erkannt."),
        E("p", { id = "speech-status", role = "status", class = "inline-status" }, "Vorlesen ist ausgeschaltet."),
        E("div", { class = "control-label" },
          E("label", { ["for"] = "speech-volume" }, "Vorleselautstärke"),
          E("output", { id = "speech-volume-output", ["for"] = "speech-volume" }, "100%")
        ),
        E("input", { id = "speech-volume", type = "range", min = "0", max = "100", step = "5", value = "50" }),
        E("div", { class = "button-row" },
          E("button", { id = "service-action", class = "secondary" }, "Sprachdienst"),
          E("button", { id = "sherpa-action", class = "secondary" }, "Sherpa"),
          E("button", { id = "open-speech-settings", class = "secondary compact settings-button", type = "button", ["aria-label"] = "Erweiterte Einstellungen öffnen", ["aria-haspopup"] = "dialog", title = "Einstellungen" }, "⚙")
        ),
        E("p", { id = "service-status", class = "inline-status" }, "Lokaler Sprachdienst noch nicht geprüft."),
        E("div", { id = "service-setup", class = "inline-status", hidden = true },
          E("button", { id = "copy-service-setup", class = "secondary compact" }, "Installation abschließen!")
        ),
        E("label", { class = "option-row" },
          E("input", { id = "keep-speech-active", type = "checkbox" }),
          " Permanent aktiv"
        )
      ),

      E("section", { ["aria-labelledby"] = "top-chatters-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "top-chatters-heading" }, "Top-Chatter"),
          E("button", { id = "open-audience", class = "secondary compact" }, "Zuschauer*innen")
        ),
        E("p", { id = "team-tag-status", class = "inline-status" }, "Teamkürzel: noch nicht erkannt."),
        E("div", { id = "top-chatters", class = "top-chatters empty" }, "Noch keine Personen im Chat beobachtet."),
        E("div", { id = "top-chatters-actions", class = "top-chatters-actions", hidden = true },
          E("button", { id = "top-chatters-reset", class = "top-chatter-link", type = "button", hidden = true }, "Reset"),
          E("button", { id = "top-chatters-more", class = "top-chatter-link", type = "button" }, "mehr…")
        )
      ),

      E("section", { id = "page-info-section", ["aria-labelledby"] = "page-info-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "page-info-heading" }, "PROFIL-Information"),
          E("div", { class = "title-actions" },
            E("span", { id = "page-info-source", class = "live-indicator" }, "Metadaten"),
            E("button", { id = "refresh-page-info", class = "secondary compact" }, "Refresh"),
            E("button", { id = "force-page-info", class = "secondary compact danger-outline" }, "Force")
          )
        ),
        E("div", { id = "profile-info", class = "profile-info", hidden = true }),
        E("div", { id = "summary-info", class = "summary-info" })
      ),

      E("section", { ["aria-labelledby"] = "stats-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "stats-heading" }, "LIVE-Information"),
          E("span", { id = "stats-live", class = "live-indicator" }, "warte")
        ),
        E("div", { id = "live-stats", class = "status-grid stats-grid" }),
        E("p", { id = "stats-status", class = "inline-status" })
      ),

      E("section", { ["aria-labelledby"] = "hook-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "hook-heading" }, "Connection"),
          E("span", { id = "hook-led", class = "status-led off", role = "status", ["aria-label"] = "Hook inaktiv", title = "Hook inaktiv" })
        ),
        E("div", { class = "button-row" },
          E("button", { id = "toggle-hook", class = "primary", ["aria-label"] = "Connection", ["aria-pressed"] = "false" }, "On"),
          E("button", { id = "reset-tab", class = "secondary danger-outline" }, "Refresh"),
          E("button", { id = "open-embed-live", class = "secondary" }, "Embed"),
          E("button", { id = "open-normal-live", class = "secondary" }, "Browser"),
          E("button", { id = "player-vlc-frame", class = "secondary compact" }, "Player"),
          E("button", { id = "open-connection-settings", class = "secondary compact settings-button", type = "button", ["aria-label"] = "Connection-Einstellungen öffnen", ["aria-haspopup"] = "dialog" }, "⚙")
        ),
        E("p", { id = "hook-status", class = "inline-status" }),
        E("p", { id = "embed-startup-status", class = "inline-status", role = "status", ["aria-live"] = "polite", hidden = true }),
        E("button", { id = "cancel-embed-startup", class = "secondary", hidden = true }, "Embed-Start abbrechen"),
        E("label", { class = "option-row" },
          E("input", { id = "hook-autostart", type = "checkbox" }),
          " Permanent Hook"
        ),
        E("p", { id = "hook-reconnect-status", class = "inline-status", role = "status" }, "Hook-Reconnect: aus"),
        E("p", { id = "player-recovery-status", class = "inline-status", role = "status" }, "Player-Recovery: aus")
      ),

      E("section", { id = "recommendations-section", ["aria-labelledby"] = "recommendations-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "recommendations-heading" }, "LIVE-Empfehlungen"),
          E("span", { id = "recommendation-status", class = "live-indicator" }, "bereit")
        ),
        E("div", { class = "recommendation-controls" },
          E("label", {},
            E("span", {}, "Anzahl"),
            E("input", { id = "recommendation-limit", type = "number", min = "1", max = "50", step = "1", value = "20", inputmode = "numeric" })
          ),
          E("label", {},
            E("span", {}, "Sortierung"),
            E("select", { id = "recommendation-sort" },
              E("option", { value = "tiktok" }, "TikTok-Reihenfolge"),
              E("option", { value = "viewers" }, "Zuschauer*innen")
            )
          )
        ),
        E("div", { class = "button-row" },
          E("button", { id = "scan-recommendations", class = "primary" }, "Empfehlungen scannen"),
          E("button", { id = "cancel-recommendations", class = "secondary", hidden = true }, "Abbrechen")
        ),
        E("p", { id = "recommendation-progress", class = "inline-status", ["aria-live"] = "polite" }, "Noch kein Scan gestartet."),
        E("div", { id = "recommendation-list", class = "recommendation-list empty" }, "Noch keine Empfehlungen erfasst."),
        E("div", { id = "recommendation-actions", class = "top-chatters-actions", hidden = true },
          E("button", { id = "recommendation-more", class = "top-chatter-link", type = "button" }, "mehr…")
        )
      ),

      E("section", { ["aria-labelledby"] = "caption-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "caption-heading" }, "Titel"),
          E("button", { id = "scan", class = "secondary" }, "Seite prüfen")
        ),
        E("div", { id = "caption-status", class = "status-grid" }),
        E("button", { id = "enable-captions", class = "primary" }, "Untertitel aktivieren"),
        E("p", { id = "caption-action-status", role = "status", class = "inline-status action-status" })
      ),

      E("section", { ["aria-labelledby"] = "player-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "player-heading" }, "Player"),
          E("span", { id = "player-time", class = "player-time" }, "–")
        ),
        E("div", { class = "player-controls", role = "group", ["aria-label"] = "TikTok-Player steuern" },
          E("button", { id = "player-play", class = "secondary compact" }, "Pause"),
          E("button", { id = "player-replay", class = "secondary compact" }, "Neu laden"),
          E("button", { id = "player-mute", class = "secondary compact" }, "Stumm"),
          E("button", { id = "player-pip", class = "secondary compact" }, "Bild-in-Bild"),
          E("button", { id = "player-fullscreen", class = "secondary compact" }, "Vollbild"),
          E("button", { id = "player-report", class = "secondary compact danger-outline" }, "Melden öffnen")
        ),
        E("div", { class = "audio-controls" },
          E("div", { class = "control-label" },
            E("label", { ["for"] = "player-volume" }, "Lautstärke"),
            E("output", { id = "player-volume-output", ["for"] = "player-volume" }, "–")
          ),
          E("input", { id = "player-volume", type = "range", min = "0", max = "100", step = "1", value = "100" }),
          E("div", { class = "audio-meter-row" },
            E("span", {}, "Spitzenpegel"),
            E("strong", { id = "player-peak" }, "–")
          ),
          E("label", { class = "option-row" },
            E("input", { id = "limiter-enabled", type = "checkbox" }),
            " Pegelschutz aktivieren"
          ),
          E("div", { class = "control-label" },
            E("label", { ["for"] = "limiter-strength" }, "Schutzstärke"),
            E("output", { id = "limiter-strength-output", ["for"] = "limiter-strength" }, "30")
          ),
          E("input", { id = "limiter-strength", type = "range", min = "0", max = "100", step = "1", value = "30" })
        ),
        E("p", { id = "multi-guest-status", class = "inline-status" }, "Verbundene Streams: noch nicht erkannt."),
        E("p", { id = "player-status", role = "status", class = "inline-status" }, "Warte auf den TikTok-Player.")
      ),

      E("section", { ["aria-labelledby"] = "song-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "song-heading" }, "Songs"),
          E("span", { id = "song-led", class = "status-led off", role = "status", ["aria-label"] = "Songerkennung inaktiv" })
        ),
        E("label", { class = "option-row" },
          E("input", { id = "song-enabled", type = "checkbox" }),
          " Songerkennung aktivieren"
        ),
        E("button", { id = "recognize-song", class = "primary", disabled = true }, "Jetzt erkennen"),
        E("p", { id = "song-status", class = "inline-status" }),
        E("div", { id = "song-result", class = "song-result", hidden = true })
      ),

      E("section", { ["aria-labelledby"] = "links-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "links-heading" }, "HAR-Logs"),
          E("span", { id = "media-count", class = "count" }, "0")
        ),
        E("div", { id = "media-list", class = "list empty" }, "Noch keine FLV-/HLS-Links erkannt."),
        E("p", { class = "hint" }, "Extern gestarteter VLC liegt außerhalb des Companion-Pegelschutzes.")
      ),

      E("section", { ["aria-labelledby"] = "log-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "log-heading" }, "LIVE-Logs"),
          E("span", { id = "caption-count", class = "count" }, "0")
        ),
        E("div", { class = "button-row" },
          E("button", { id = "export-log", class = "secondary" }, "JSON-L-Export"),
          E("button", { id = "export-caption-raw", class = "secondary" }, "RAW-JSON-Export"),
          E("button", { id = "clear", class = "ghost" }, "Anzeige leeren")
        ),
        E("div", { id = "caption-list", class = "list empty" }, "Noch keine CaptionMessages empfangen.")
      ),

      E("section", { ["aria-labelledby"] = "debug-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "debug-heading" }, "Debugmodus"),
          E("span", { id = "debug-count", class = "count" }, "0")
        ),
        E("label", { class = "option-row" },
          E("input", { id = "debug-enabled", type = "checkbox" }),
          " Diagnoseereignisse für diesen Tab protokollieren"
        ),
        E("div", { class = "button-row" },
          E("button", { id = "export-debug", class = "secondary" }, "Debug exportieren"),
          E("button", { id = "clear-debug", class = "ghost" }, "Debug leeren")
        ),
        E("p", { class = "muted small" })
      ),

      E("div", { id = "audience-modal", class = "modal-backdrop", hidden = true },
        E("section", { class = "modal", role = "dialog", ["aria-modal"] = "true", ["aria-labelledby"] = "audience-heading" },
          E("div", { class = "section-title" },
            E("h2", { id = "audience-heading" }, "Im Chat beobachtete Personen"),
            E("button", { id = "close-audience", class = "secondary compact", ["aria-label"] = "Übersicht schließen" }, "Schließen")
          ),
          E("p", { id = "audience-limit", class = "inline-status" }),
          E("div", { id = "audience-list", class = "audience-list" })
        )
      ),

      E("div", { id = "speech-settings-modal", class = "modal-backdrop", hidden = true },
        E("section", { class = "modal", role = "dialog", ["aria-modal"] = "true", ["aria-labelledby"] = "speech-settings-heading" },
          E("div", { class = "section-title" },
            E("h2", { id = "speech-settings-heading" }, "Erweiterte Einstellungen"),
            E("button", { id = "close-speech-settings", class = "secondary compact", ["aria-label"] = "Einstellungen schließen" }, "Schließen")
          ),
          E("div", { class = "settings-grid speech-integration-settings" },
            E("label", {},
              E("span", {}, "Sprache"),
              E("select", { id = "speech-language" },
                E("option", { value = "auto" }, "Auto"),
                E("option", { value = "de-DE" }, "Deutsch"),
                E("option", { value = "en-US" }, "Englisch"),
                E("option", { value = "ru-RU" }, "Russisch"),
                E("option", { value = "uk-UA" }, "Ukrainisch"),
                E("option", { value = "bg-BG" }, "Bulgarisch"),
                E("option", { value = "sr-RS" }, "Serbisch"),
                E("option", { value = "kk-KZ" }, "Kasachisch"),
                E("option", { value = "zh-CN" }, "Chinesisch"),
                E("option", { value = "ja-JP" }, "Japanisch"),
                E("option", { value = "ko-KR" }, "Koreanisch"),
                E("option", { value = "ar-JO" }, "Arabisch"),
                E("option", { value = "fa-IR" }, "Persisch"),
                E("option", { value = "ur-PK" }, "Urdu"),
                E("option", { value = "hi-IN" }, "Hindi"),
                E("option", { value = "ne-NP" }, "Nepali"),
                E("option", { value = "ml-IN" }, "Malayalam")
              )
            ),
            E("label", {},
              E("span", {}, "Stimme"),
              E("select", { id = "speech-voice" },
                E("option", { value = "" }, "Standard")
              )
            ),
            E("label", { id = "audd-token-setting" },
              E("span", { id = "audd-token-label" },
                "AudD API-Token (optional - ",
                E("a", { href = "https://audd.io/", target = "_blank", rel = "noopener noreferrer" }, "https://AudD.io"),
                " Trial/Paid)"
              ),
              E("input", { id = "audd-token", type = "password", autocomplete = "off", spellcheck = "false" })
            ),
            E("label", { id = "pairing-code-setting" },
              E("span", {}, "Pairing-Code"),
              E("input", { id = "pairing-code", type = "password", autocomplete = "off", spellcheck = "false" })
            ),
            E("label", {},
              E("span", {}, "Universal API-Key"),
              E("input", { id = "universal-caption-api-key", type = "password", autocomplete = "off", spellcheck = "false" })
            )
          ),
          E("label", { class = "option-row" },
            E("input", { id = "speak-names", type = "checkbox", checked = true }),
            " Chatnamen sprechen"
          ),
          E("label", { class = "option-row" },
            E("input", { id = "shorten-names", type = "checkbox" }),
            " Chatnamen kürzen"
          ),
          E("label", { class = "option-row auto-chat-refresh" },
            E("input", { id = "auto-chat-refresh", type = "checkbox" }),
            " Auto-Chat Refresh ",
            E("input", { id = "auto-chat-refresh-minutes", type = "number", min = "1", max = "60", step = "1", value = "5", inputmode = "numeric", ["aria-label"] = "Auto-Chat-Refresh in Minuten" }),
            E("span", {}, "min.")
          ),
          E("label", { class = "option-row" },
            E("input", { id = "game-mode", type = "checkbox" }),
            " Game-Mode"
          ),
          E("label", { class = "option-row" },
            E("input", { id = "filter-external-speech-triggers", type = "checkbox" }),
            " Trigger externer Sprachdienste filtern"
          )
        )
      ),

      E("div", { id = "chat-history-modal", class = "modal-backdrop", hidden = true },
        E("section", { class = "modal", role = "dialog", ["aria-modal"] = "true", ["aria-labelledby"] = "chat-history-heading" },
          E("div", { class = "section-title" },
            E("h2", { id = "chat-history-heading" }, "Gesammelte Chatnachrichten"),
            E("button", { id = "close-chat-history", class = "secondary compact", ["aria-label"] = "Chatzeilen schließen" }, "Schließen")
          ),
          E("p", { id = "chat-history-limit", class = "inline-status" }),
          E("div", { id = "chat-history-list", class = "chat-history-list" })
        )
      ),

      E("div", { id = "recommendation-modal", class = "modal-backdrop", hidden = true },
        E("section", { class = "modal", role = "dialog", ["aria-modal"] = "true", ["aria-labelledby"] = "recommendation-modal-heading" },
          E("div", { class = "section-title" },
            E("h2", { id = "recommendation-modal-heading" }, "Gescannte LIVE-Empfehlungen"),
            E("button", { id = "close-recommendations", class = "secondary compact", ["aria-label"] = "Empfehlungen schließen" }, "Schließen")
          ),
          E("div", { id = "recommendation-modal-list", class = "recommendation-list" })
        )
      ),

      E("p", { id = "notice", role = "alert", class = "notice" })
    ),

    E("div", { id = "connection-settings-modal", class = "modal-backdrop", hidden = true },
      E("section", { class = "modal", role = "dialog", ["aria-modal"] = "true", ["aria-labelledby"] = "connection-settings-heading" },
        E("div", { class = "section-title" },
          E("h2", { id = "connection-settings-heading" }, "Connection-Einstellungen"),
          E("button", { id = "close-connection-settings", class = "secondary compact" }, "Schließen")
        ),
        E("label", { class = "option-row quick-recover-setting" },
          E("input", { id = "hook-reconnect", type = "checkbox" }),
          " Hook-Reconnect ",
          E("input", { id = "hook-reconnect-seconds", type = "number", min = "1", max = "59", step = "1", value = "3", inputmode = "numeric", ["aria-label"] = "Hook-Reconnect-Wartezeit in Sekunden" }),
          E("span", {}, "Sek.")
        ),
        E("label", { class = "option-row quick-recover-setting" },
          E("input", { id = "quick-recover", type = "checkbox" }),
          " Player-Recovery ",
          E("input", { id = "quick-recover-seconds", type = "number", min = "1", max = "59", step = "1", value = "3", inputmode = "numeric", ["aria-label"] = "Player-Recovery-Bestätigungszeit in Sekunden" }),
          E("span", {}, "Sek.")
        )
      )
    ),

    E("script", { src = "content-core.js" }),
    E("script", { src = "sidepanel.js" })
  )
)

local output_path = arg[1]
if not output_path or output_path == "" then
  io.stderr:write("Verwendung: lua sidepanel.lua <Ausgabedatei>\n")
  os.exit(1)
end

local file, err = io.open(output_path, "wb")
if not file then
  io.stderr:write("Datei kann nicht geschrieben werden: " .. tostring(err) .. "\n")
  os.exit(1)
end

file:write("<!doctype html>\n", serialize(document), "\n")
file:close()
