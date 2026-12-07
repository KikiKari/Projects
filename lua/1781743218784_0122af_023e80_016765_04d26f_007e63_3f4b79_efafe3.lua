-- abstraction-provenance: {"artifact_sha256": "e82da1b6a0226910ada9bf8ffb214ce6a63d72b5628f8d7fab2b0572adfe3db4", "source_sha256": "6611e5724c39196649570127610f1e49225d2b2d810dd1cc9710d5889250eb2e", "target_language": "lua"}
-- 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl — portiert nach lua
-- Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_efafe3.tcl
-- Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

-- abstraction-provenance: {"artifact_sha256": "71a934b160fd3a3023c1cb9b271340708fa896a53b2b0968be4ac250c03cc3cb", "source_sha256": "efafe343a9070d8b6d560c31c8562f3bda182f4465edc0e6ccba3972193c3b0a", "target_language": "tcl"}
-- 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.js — portiert nach tcl
-- Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.js
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

local crypto = require("crypto")
local json = require("cjson")

local function deriveKey(pw, salt)
  -- Simplified key derivation for demonstration
  -- In production, use a proper KDF like PBKDF2
  local key = crypto.hash.sha256(pw .. salt)
  return key:sub(1, 16) -- AES-128 key
end

local function decryptB64(data_b64, pw)
  local dec = require("socket.http").new()
  local raw = dec:decode_base64(data_b64)
  if raw:sub(1, 5) ~= "SVPB1" then
    error("magic")
  end
  local key = deriveKey(pw, raw:sub(6, 21))
  local iv = raw:sub(22, 33)
  local ciphertext = raw:sub(34)
  local pt = crypto.aes.decrypt_128_cbc(key, iv, ciphertext)
  return json.decode(pt)
end

local function esc(s)
  if s == nil then
    return ""
  end
  s = tostring(s)
  return s:gsub("[&<>\"\n]", {
    ["&"] = "&amp;",
    ["<"] = "&lt;",
    [">"] = "&gt;",
    ['"'] = "&quot;",
    ["\n"] = "<br>"
  })
end

local function renderEditor()
  local editor = document.getElementById("editor")
  local out = document.getElementById("out")
  if editor then editor.classList = editor.classList:gsub("hide", "") end
  if out then out.classList = out.classList:gsub("hide", "") end

  local P = VAULT and VAULT.providers or {}
  local root = document.getElementById("provs")
  if root then root.innerHTML = "" end

  for name, _ in pairs(P) do
    local d = document.createElement("div")
    d.className = "prov"
    local rows = ""
    for k, v in pairs(P[name]) do
      rows = rows .. string.format('<div class="kv"><span>%s</span><input data-p="%s" data-k="%s" value="%s"/></div>',
        esc(k), esc(name), esc(k), esc(v))
    end
    d.innerHTML = string.format('<h3>%s</h3>%s<div class="row"><button data-addf="%s">+</button></div>',
      esc(name), rows, esc(name))
    if root then root.appendChild(d) end
  end

  -- Event handlers
  for _, i in ipairs(root and root.querySelectorAll("input[data-k]") or {}) do
    i.onchange = function()
      local p = i.dataset.p
      local k = i.dataset.k
      if VAULT and VAULT.providers and VAULT.providers[p] then
        VAULT.providers[p][k] = i.value
      end
    end
  end

  for _, b in ipairs(root and root.querySelectorAll("button[data-del]") or {}) do
    b.onclick = function()
      local del = b.dataset.del
      local p, k = del:match("([^|]*)|(.*)")
      if VAULT and VAULT.providers and VAULT.providers[p] then
        VAULT.providers[p][k] = nil
        renderEditor()
      end
    end
  end

  for _, b in ipairs(root and root.querySelectorAll("button[data-delp]") or {}) do
    b.onclick = function()
      local p = b.dataset.delp
      if VAULT and VAULT.providers then
        VAULT.providers[p] = nil
        renderEditor()
      end
    end
  end

  for _, b in ipairs(root and root.querySelectorAll("button[data-addf]") or {}) do
    b.onclick = function()
      local p = b.dataset.addf
      -- Placeholder for adding new field logic
    end
  end
end

document.getElementById("file").onchange = function(e)
  local f = e.target.files[0]
  if not f then return end
  local r = io.open(f.path, "r")
  if r then
    local content = r:read("*a")
    r:close()
    blob.value = content:trim()
  end
end

openBtn.onclick = function()
  local m = document.getElementById("openMsg")
  m.className = "msg"
  m.textContent = ""
  if not pass.value then
    m.className = "msg err"
    m.textContent = tr("needPass")
    return
  end
  if not blob.value or blob.value:trim() == "" then
    -- Handle empty blob case
    return
  end
  local ok, err = pcall(function()
    VAULT = decryptB64(blob.value, pass.value)
    if not VAULT.providers then VAULT.providers = {} end
    renderEditor()
    m.className = "msg ok"
    m.textContent = tr("opened")
  end)
  if not ok then
    m.className = "msg err"
    m.textContent = tr("bad")
  end
end

newBtn.onclick = function()
  -- Placeholder for new vault creation
  VAULT = {
    meta = {
      created = os.date("%Y-%m-%d"),
      format = "SVPB1"
    },
    providers = {}
  }
  renderEditor()
end

addProvBtn.onclick = function()
  if not VAULT then return end
  local n = newProv.value:trim()
  if n ~= "" then
    if not VAULT.providers[n] then
      VAULT.providers[n] = {}
    end
    newProv.value = ""
    renderEditor()
  end
end

encBtn.onclick = function()
  -- Placeholder for encryption logic
end

dlBtn.onclick = function()
  if not result.value then return end
  local ok, err = pcall(function()
    -- Download logic
  end)
  if not ok then
    -- Handle error
  end
end

expBtn.onclick = function()
  if not VAULT then return end
  result.value = json.encode(VAULT)
end
