#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "3544eead37d02e38f443540cb466e484e335c4c7f959d222a889559c7312e59e", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "lua"}
-- OnboardingandProjects_canvablock.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
-- Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

-- Erzeugt OnboardingandProjects_canvablock.css aus strukturierten Daten.

local function write_file(path, content)
  local f, err = io.open(path, "w")
  if not f then
    io.stderr:write("Fehler beim Oeffnen von " .. path .. ": " .. tostring(err) .. "\n")
    os.exit(1)
  end
  f:write(content)
  f:close()
end

-- ===== Kopfkommentare =====
local header_lines = {
  '/* abstraction-provenance: {"artifact_sha256": "780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d", "source_sha256": "96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836", "target_language": "css"} */',
  '/* OnboardingandProjects_canvablock.html — portiert nach css */',
  '/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */',
  '/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */',
}

-- ===== :root-Token-Gruppen =====
local root_sections = {
  {
    comment = "===== Color tokens =====",
    tokens = {
      { "--bg", "#FAF8F4" },
      { "--surface", "#FFFFFF" },
      { "--surface-2", "#F1EEE7" },
      { "--ink", "#1B1A17" },
      { "--ink-2", "#3C3A34" },
      { "--muted", "#6E6A61" },
      { "--line", "#E5E1D8" },
      { "--line-strong", "#D4CFC3" },
      { "--accent", "#A8542F" },
      { "--accent-press", "#8E4526" },
      { "--accent-tint", "#F1E5DD" },
      { "--on-accent", "#FFFFFF" },
      { "--accent-2", "#2E7D7B" },
      { "--accent-2-press", "#225E5B" },
      { "--accent-3", "#C77D2E" },
      { "--footer-bg", "#191815" },
      { "--footer-fg", "#EFEAE0" },
      { "--footer-muted", "#9A958A" },
    },
  },
  {
    comment = "===== Type tokens =====",
    tokens = {
      { "--font-display", "'Newsreader', Georgia, 'Times New Roman', serif" },
      { "--font-sans", "'Hanken Grotesk', system-ui, -apple-system, sans-serif" },
      { "--font-mono", "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace" },
    },
  },
  {
    comment = "===== Radius tokens =====",
    tokens = {
      { "--radius-sm", "6px" },
      { "--radius-md", "10px" },
      { "--radius-lg", "18px" },
      { "--radius-pill", "999px" },
    },
  },
  {
    comment = "===== Shadow tokens =====",
    tokens = {
      { "--shadow-sm", "0 1px 2px rgba(27, 26, 23, .06)" },
      { "--shadow-md", "0 10px 30px -16px rgba(27, 26, 23, .22)" },
      { "--shadow-lg", "0 34px 70px -34px rgba(27, 26, 23, .32)" },
    },
  },
}

-- ===== Basisregeln =====
local rules = {
  {
    selectors = { "*" },
    decls = {
      { "box-sizing", "border-box" },
    },
  },
  {
    selectors = { "html", "body" },
    decls = {
      { "margin", "0" },
      { "padding", "0" },
    },
  },
  {
    selectors = { "body" },
    decls = {
      { "background", "var(--bg)" },
    },
  },
  {
    selectors = { "a" },
    decls = {
      { "color", "inherit" },
    },
  },
}

-- ===== Keyframes =====
local keyframes = {
  {
    name = "verbIn",
    frames = {
      { selectors = { "from" }, decls = {
        { "opacity", "0" },
        { "transform", "translateY(.55em)" },
      } },
      { selectors = { "to" }, decls = {
        { "opacity", "1" },
        { "transform", "none" },
      } },
    },
  },
  {
    name = "orbFloat",
    frames = {
      { selectors = { "0%", "100%" }, decls = {
        { "transform", "translateY(0)" },
      } },
      { selectors = { "50%" }, decls = {
        { "transform", "translateY(-9px)" },
      } },
    },
  },
  {
    name = "orbShimmer",
    frames = {
      { selectors = { "from" }, decls = {
        { "transform", "rotate(0deg)" },
      } },
      { selectors = { "to" }, decls = {
        { "transform", "rotate(360deg)" },
      } },
    },
  },
  {
    name = "stripeMove",
    frames = {
      { selectors = { "from" }, decls = {
        { "background-position", "0 0" },
      } },
      { selectors = { "to" }, decls = {
        { "background-position", "12px 0" },
      } },
    },
  },
  {
    name = "softGlow",
    frames = {
      { selectors = { "0%", "100%" }, decls = {
        { "opacity", ".55" },
      } },
      { selectors = { "50%" }, decls = {
        { "opacity", ".9" },
      } },
    },
  },
  {
    name = "auroraFlicker",
    frames = {
      { selectors = { "0%" }, decls = { { "opacity", ".32" } } },
      { selectors = { "12%" }, decls = { { "opacity", ".72" } } },
      { selectors = { "24%" }, decls = { { "opacity", ".4" } } },
      { selectors = { "38%" }, decls = { { "opacity", ".85" } } },
      { selectors = { "52%" }, decls = { { "opacity", ".46" } } },
      { selectors = { "66%" }, decls = { { "opacity", ".78" } } },
      { selectors = { "80%" }, decls = { { "opacity", ".5" } } },
      { selectors = { "100%" }, decls = { { "opacity", ".34" } } },
    },
  },
  {
    name = "auroraDrift",
    frames = {
      { selectors = { "0%", "100%" }, decls = {
        { "transform", "translateY(0) rotate(0deg) scale(1)" },
      } },
      { selectors = { "50%" }, decls = {
        { "transform", "translateY(-6%) rotate(9deg) scale(1.09)" },
      } },
    },
  },
  {
    name = "auroraHue",
    frames = {
      { selectors = { "from" }, decls = {
        { "filter", "blur(7px) hue-rotate(-22deg)" },
      } },
      { selectors = { "to" }, decls = {
        { "filter", "blur(10px) hue-rotate(46deg)" },
      } },
    },
  },
  {
    name = "heroKenburns",
    frames = {
      { selectors = { "0%" }, decls = {
        { "transform", "scale(1.06) translate(0, 0)" },
      } },
      { selectors = { "50%" }, decls = {
        { "transform", "scale(1.14) translate(-2.5%, -2%)" },
      } },
      { selectors = { "100%" }, decls = {
        { "transform", "scale(1.06) translate(0, 0)" },
      } },
    },
  },
  {
    name = "cloudDrift1",
    frames = {
      { selectors = { "0%", "100%" }, decls = {
        { "transform", "translate(0, 0)" },
      } },
      { selectors = { "50%" }, decls = {
        { "transform", "translate(10%, -6%)" },
      } },
    },
  },
  {
    name = "cloudDrift2",
    frames = {
      { selectors = { "0%", "100%" }, decls = {
        { "transform", "translate(0, 0)" },
      } },
      { selectors = { "50%" }, decls = {
        { "transform", "translate(-9%, 5%)" },
      } },
    },
  },
  {
    name = "cloudDrift3",
    frames = {
      { selectors = { "0%", "100%" }, decls = {
        { "transform", "translate(0, 0)" },
      } },
      { selectors = { "50%" }, decls = {
        { "transform", "translate(6%, 8%)" },
      } },
    },
  },
  {
    name = "auroraSpin",
    frames = {
      { selectors = { "from" }, decls = {
        { "transform", "rotate(0deg)" },
      } },
      { selectors = { "to" }, decls = {
        { "transform", "rotate(360deg)" },
      } },
    },
  },
  {
    name = "cloudOrbit",
    frames = {
      { selectors = { "from" }, decls = {
        { "transform", "rotate(0deg)" },
      } },
      { selectors = { "to" }, decls = {
        { "transform", "rotate(360deg)" },
      } },
    },
  },
}

-- ===== ::selection-Regel =====
local selection_rule = {
  selectors = { "::selection" },
  decls = {
    { "background", "var(--accent-tint)" },
    { "color", "var(--ink)" },
  },
}

-- ===== Serialisierung =====
local function serialize_root(sections)
  local lines = { ":root {" }
  for _, sec in ipairs(sections) do
    lines[#lines + 1] = "  /* " .. sec.comment .. " */"
    for _, tok in ipairs(sec.tokens) do
      lines[#lines + 1] = "  " .. tok[1] .. ": " .. tok[2] .. ";"
    end
  end
  lines[#lines + 1] = "}"
  return table.concat(lines, "\n")
end

local function serialize_rule(rule)
  local lines = { table.concat(rule.selectors, ",\n") .. " {" }
  for _, d in ipairs(rule.decls) do
    lines[#lines + 1] = "  " .. d[1] .. ": " .. d[2] .. ";"
  end
  lines[#lines + 1] = "}"
  return table.concat(lines, "\n")
end

local function serialize_keyframes(kf)
  local lines = { "@keyframes " .. kf.name .. " {" }
  for _, fr in ipairs(kf.frames) do
    lines[#lines + 1] = "  " .. table.concat(fr.selectors, ",\n  ") .. " {"
    for _, d in ipairs(fr.decls) do
      lines[#lines + 1] = "    " .. d[1] .. ": " .. d[2] .. ";"
    end
    lines[#lines + 1] = "  }"
  end
  lines[#lines + 1] = "}"
  return table.concat(lines, "\n")
end

-- ===== Zusammenbau =====
local blocks = {}
blocks[#blocks + 1] = table.concat(header_lines, "\n")
blocks[#blocks + 1] = serialize_root(root_sections)
for _, r in ipairs(rules) do
  blocks[#blocks + 1] = serialize_rule(r)
end
for _, k in ipairs(keyframes) do
  blocks[#blocks + 1] = serialize_keyframes(k)
end
blocks[#blocks + 1] = serialize_rule(selection_rule)

local content = table.concat(blocks, "\n\n") .. "\n"

local out_path = arg[1] or "OnboardingandProjects_canvablock.css"
write_file(out_path, content)
