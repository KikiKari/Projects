#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "ce6424975042a3be766643c3c237d0764ab959a964d71ce5c80e8c9a5c1ca230", "source_sha256": "045f73ed5e6b97292b82332c0842337c98f9373aaa6bbe92cbfef081271c1d86", "target_language": "lua"}
-- 1781743218784.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/1781743218784.css
-- Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

local function generate_css()
    local css = {}

    -- Root variables
    table.insert(css, ":root {")
    table.insert(css, "  color-scheme: light;")
    table.insert(css, "  --ink: #1b1c1f;")
    table.insert(css, "  --muted: #6c6e75;")
    table.insert(css, "  --faint: #9a9ca3;")
    table.insert(css, "  --card: #fff;")
    table.insert(css, "  --line: #e9eaee;")
    table.insert(css, "  --accent: #5b5bd6;")
    table.insert(css, "  --accent2: #7c5cff;")
    table.insert(css, "  --ok: #22a06b;")
    table.insert(css, "  --err: #e0533d;")
    table.insert(css, "  --radius: 16px;")
    table.insert(css, "  --shadow: 0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);")
    table.insert(css, "}")
    table.insert(css, "")

    -- Universal selector
    table.insert(css, "* {")
    table.insert(css, "  box-sizing: border-box;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Body styles
    table.insert(css, "body {")
    table.insert(css, "  margin: 0;")
    table.insert(css, "  font-family: -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;")
    table.insert(css, "  color: var(--ink);")
    table.insert(css, "  min-height: 100vh;")
    table.insert(css, "  background: radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);")
    table.insert(css, "  background-attachment: fixed;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Wrap class
    table.insert(css, ".wrap {")
    table.insert(css, "  max-width: 820px;")
    table.insert(css, "  margin: 0 auto;")
    table.insert(css, "  padding: 24px 18px 70px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Brand class
    table.insert(css, ".brand {")
    table.insert(css, "  display: flex;")
    table.insert(css, "  align-items: center;")
    table.insert(css, "  gap: 12px;")
    table.insert(css, "  margin-bottom: 4px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Mark class
    table.insert(css, ".mark {")
    table.insert(css, "  width: 32px;")
    table.insert(css, "  height: 32px;")
    table.insert(css, "  border-radius: 9px;")
    table.insert(css, "  background: linear-gradient(135deg,var(--accent),var(--accent2));")
    table.insert(css, "  box-shadow: 0 4px 12px rgba(91,91,214,.35);")
    table.insert(css, "  position: relative;")
    table.insert(css, "  flex: 0 0 auto;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".mark:after {")
    table.insert(css, "  content: \"\";")
    table.insert(css, "  position: absolute;")
    table.insert(css, "  inset: 8px;")
    table.insert(css, "  border-radius: 4px;")
    table.insert(css, "  border: 2px solid rgba(255,255,255,.92);")
    table.insert(css, "}")
    table.insert(css, "")

    -- Heading styles
    table.insert(css, "h1 {")
    table.insert(css, "  font-size: 21px;")
    table.insert(css, "  margin: 0;")
    table.insert(css, "  font-weight: 700;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".sub {")
    table.insert(css, "  color: var(--muted);")
    table.insert(css, "  font-size: 13px;")
    table.insert(css, "  margin: 2px 0 16px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Card class
    table.insert(css, ".card {")
    table.insert(css, "  background: var(--card);")
    table.insert(css, "  border: 1px solid var(--line);")
    table.insert(css, "  border-radius: var(--radius);")
    table.insert(css, "  box-shadow: var(--shadow);")
    table.insert(css, "  padding: 16px;")
    table.insert(css, "  margin-bottom: 14px;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".card h2 {")
    table.insert(css, "  font-size: 14px;")
    table.insert(css, "  margin: 0 0 10px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Label styles
    table.insert(css, "label.lab {")
    table.insert(css, "  display: block;")
    table.insert(css, "  font-size: 12px;")
    table.insert(css, "  font-weight: 600;")
    table.insert(css, "  color: var(--muted);")
    table.insert(css, "  margin: 8px 0 3px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Input and textarea styles
    table.insert(css, "input, textarea {")
    table.insert(css, "  width: 100%;")
    table.insert(css, "  font-size: 13px;")
    table.insert(css, "  padding: 8px 10px;")
    table.insert(css, "  border: 1px solid var(--line);")
    table.insert(css, "  border-radius: 9px;")
    table.insert(css, "  font-family: ui-monospace,Menlo,Consolas,monospace;")
    table.insert(css, "  background: #fff;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, "textarea {")
    table.insert(css, "  min-height: 90px;")
    table.insert(css, "  white-space: pre;")
    table.insert(css, "  overflow: auto;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Row class
    table.insert(css, ".row {")
    table.insert(css, "  display: flex;")
    table.insert(css, "  gap: 8px;")
    table.insert(css, "  flex-wrap: wrap;")
    table.insert(css, "  align-items: center;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Button styles
    table.insert(css, ".btn {")
    table.insert(css, "  font-size: 13px;")
    table.insert(css, "  font-weight: 600;")
    table.insert(css, "  padding: 8px 14px;")
    table.insert(css, "  border: 1px solid var(--line);")
    table.insert(css, "  border-radius: 10px;")
    table.insert(css, "  background: #fff;")
    table.insert(css, "  cursor: pointer;")
    table.insert(css, "  box-shadow: var(--shadow);")
    table.insert(css, "  transition: transform .1s;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".btn:hover {")
    table.insert(css, "  transform: translateY(-1px);")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".btn.primary {")
    table.insert(css, "  background: linear-gradient(135deg,var(--accent),var(--accent2));")
    table.insert(css, "  color: #fff;")
    table.insert(css, "  border-color: transparent;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".btn.sm {")
    table.insert(css, "  padding: 5px 9px;")
    table.insert(css, "  font-size: 12px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Message styles
    table.insert(css, ".msg {")
    table.insert(css, "  font-size: 12px;")
    table.insert(css, "  margin-left: 6px;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".msg.ok {")
    table.insert(css, "  color: var(--ok);")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".msg.err {")
    table.insert(css, "  color: var(--err);")
    table.insert(css, "}")
    table.insert(css, "")

    -- Provisioning styles
    table.insert(css, ".prov {")
    table.insert(css, "  border: 1px solid var(--line);")
    table.insert(css, "  border-radius: 12px;")
    table.insert(css, "  padding: 10px 12px;")
    table.insert(css, "  margin-bottom: 10px;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".prov h3 {")
    table.insert(css, "  margin: 0 0 6px;")
    table.insert(css, "  font-size: 13.5px;")
    table.insert(css, "  display: flex;")
    table.insert(css, "  align-items: center;")
    table.insert(css, "  gap: 8px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Key-value styles
    table.insert(css, ".kv {")
    table.insert(css, "  display: grid;")
    table.insert(css, "  grid-template-columns: 180px 1fr auto;")
    table.insert(css, "  gap: 6px;")
    table.insert(css, "  margin: 4px 0;")
    table.insert(css, "  align-items: center;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".kv input {")
    table.insert(css, "  font-size: 12px;")
    table.insert(css, "  padding: 5px 7px;")
    table.insert(css, "}")
    table.insert(css, "")

    table.insert(css, ".kv .k {")
    table.insert(css, "  color: var(--muted);")
    table.insert(css, "  font-weight: 600;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Muted class
    table.insert(css, ".muted {")
    table.insert(css, "  color: var(--faint);")
    table.insert(css, "  font-size: 13px;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Hide class
    table.insert(css, ".hide {")
    table.insert(css, "  display: none;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Footer styles
    table.insert(css, ".foot {")
    table.insert(css, "  color: var(--faint);")
    table.insert(css, "  font-size: 11.5px;")
    table.insert(css, "  text-align: center;")
    table.insert(css, "  margin-top: 18px;")
    table.insert(css, "  line-height: 1.5;")
    table.insert(css, "}")
    table.insert(css, "")

    -- Link styles
    table.insert(css, "a {")
    table.insert(css, "  color: var(--accent);")
    table.insert(css, "}")
    table.insert(css, "")

    return table.concat(css, "\n")
end

local function write_css_to_file(filename)
    local css_content = generate_css()
    local file = io.open(filename, "w")
    if file then
        file:write(css_content)
        file:close()
        return true
    else
        return false
    end
end

-- Main execution
if #arg ~= 1 then
    print("Usage: " .. arg[0] .. " <output-file>")
    os.exit(1)
end

local output_file = arg[1]
if write_css_to_file(output_file) then
    print("CSS file generated successfully: " .. output_file)
else
    print("Error: Could not write to file " .. output_file)
    os.exit(1)
end
