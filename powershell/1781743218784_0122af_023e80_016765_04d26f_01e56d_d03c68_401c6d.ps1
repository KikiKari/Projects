#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "1abfbc71da83dccc99b5378da3e4656d924fe624f56ef7d7d75d74d2af0bfb19", "source_sha256": "401c6d0ca316891e8b37b73cf1957051780b0a3c8566489cc06a2ce23b0fb237", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.sh — portiert nach powershell
# Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.sh
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "8e60ad4bdff76b763f04ccd7140a24d558649bc14923d000d815202117da9de8", "source_sha256": "fd7cb32d18e2a47bf2182b2e5f4df61f338d9f2c268d3dcef4393cb1fff1e163", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.ps1 — portiert nach PowerShell 7
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.ps1
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

if ($args.Count -ne 1) {
    [Console]::Error.WriteLine("Aufruf: $($MyInvocation.MyCommand.Name) <Ausgabedatei>")
    exit 1
}

$outputPath = $args[0]

$html = @'
<!DOCTYPE html>
<script type="application/json" id="cowork-artifact-meta">
{
  "name": "Secret Vault Public",
  "schemaVersion": 1,
  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",
  "mcpTools": [],
  "mcpServerNames": []
}
</script>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Secret-Vault Public</title>
<style>
:root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}
*{box-sizing:border-box;}
body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}
.wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}
.brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}
.mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}
.mark:after{content:"";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}
h1{font-size:21px;margin:0 0 0;font-weight:700;}
.sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}
.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}
.card h2{font-size:14px;margin:0 0 10px;}
label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}
input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}
textarea{min-height:90px;white-space:pre;overflow:auto;}
.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}
.btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}
.btn:hover{transform:translateY(-1px);}
.btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}
.btn.sm{padding:5px 9px;font-size:12px;}
.msg{font-size:12px;margin-left:6px;}
.msg.ok{color:var(--ok);} .msg.err{color:var(--err);}
.prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}
.prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}
.kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}
.kv input{font-size:12px;padding:5px 7px;}
.kv .k{color:var(--muted);font-weight:600;}
.muted{color:var(--faint);font-size:13px;}
.hide{display:none;}
.foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}
a{color:var(--accent);}
</style>
</head>
<body>
<div class="wrap">
  <div class="brand"><div class="mark"></div><h1 id="title">Secret-Vault Public</h1></div>
  <div class="sub" id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>

  <div class="card">
    <h2 id="h-open">Öffnen oder neu</h2>
    <label class="lab" id="l-pass">Passphrase</label>
    <input id="pass" type="password" placeholder="Passphrase…">
    <label class="lab" id="l-file">Vault laden (Datei oder Base64 einfügen)</label>
    <input id="file" type="file" accept=".svpb,.txt,.vault,.b64">
    <textarea id="blob" placeholder="…oder Base64 hier einfügen"></textarea>
    <div class="row" style="margin-top:10px">
      <button class="btn primary" id="openBtn">Öffnen / Entschlüsseln</button>
      <button class="btn" id="newBtn">Neuer leerer Vault</button>
      <span class="msg" id="openMsg"></span>
    </div>
  </div>

  <div class="card hide" id="editor">
    <h2 id="h-edit">Inhalt</h2>
    <div id="provs"></div>
    <div class="row" style="margin-top:8px">
      <input id="newProv" placeholder="Neuer Anbieter (Name)" style="max-width:280px">
      <button class="btn sm" id="addProvBtn">+ Anbieter</button>
    </div>
  </div>

  <div class="card hide" id="out">
    <h2 id="h-save">Speichern / Export</h2>
    <div class="row">
      <button class="btn primary" id="encBtn">Verschlüsseln</button>
      <button class="btn" id="dlBtn">Als .svbp herunterladen</button>
      <button class="btn" id="expBtn">Klartext-JSON exportieren</button>
      <span class="msg" id="saveMsg"></span>
    </div>
    <label class="lab" id="l-result">Ergebnis (zum Kopieren/Speichern)</label>
    <textarea id="result" readonly></textarea>
  </div>

  <div class="foot" id="foot"></div>
</div>

<script>
"use strict";

const L = ((navigator.language || "en").toLowerCase().startsWith("de")) ? "de" : "en";
const T = {
  title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},
  sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
  hOpen:{de:"Öffnen oder neu",en:"Open or new"},
  pass:{de:"Passphrase",en:"Passphrase"},
  file:{de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},
  blob:{de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},
  open:{de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},
  neu:{de:"Neuer leerer Vault",en:"New empty vault"},
  hEdit:{de:"Inhalt",en:"Content"},
  newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},
  addProv:{de:"+ Anbieter",en:"+ Provider"},
  hSave:{de:"Speichern / Export",en:"Save / Export"},
  enc:{de:"Verschlüsseln",en:"Encrypt"},
  dl:{de:"Als .svpb herunterladen",en:"Download as .svpb"},
  exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
  result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
  foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
  needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},
  noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
  bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
  opened:{de:"Geöffnet.",en:"Opened."},
  created:{de:"Neuer Vault angelegt.",en:"New vault created."},
  encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
  needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},
  field:{de:"Feld",en:"field"},
  value:{de:"Wert",en:"value"},
  addField:{de:"+ Feld",en:"+ field"},
  del:{de:"✕",en:"✕"},
  newField:{de:"neues Feld",en:"new field"},
  newValue:{de:"Wert",en:"value"}
};

const tr = key => T[key][L];
const byId = id => document.getElementById(id);

document.title = tr("title");
byId("title").textContent = tr("title");
byId("sub").textContent = tr("sub");
byId("h-open").textContent = tr("hOpen");
byId("l-pass").textContent = tr("pass");
byId("l-file").textContent = tr("file");
byId("blob").placeholder = tr("blob");
byId("openBtn").textContent = tr("open");
byId("newBtn").textContent = tr("neu");
byId("h-edit").textContent = tr("hEdit");
byId("newProv").placeholder = tr("newProv");
byId("addProvBtn").textContent = tr("addProv");
byId("h-save").textContent = tr("hSave");
byId("encBtn").textContent = tr("enc");
byId("dlBtn").textContent = tr("dl");
byId("expBtn").textContent = tr("exp");
byId("l-result").textContent = tr("result");
byId("foot").textContent = tr("foot");

let VAULT = null;
const enc = new TextEncoder();
const dec = new TextDecoder();

function u8b64(u8) {
  let s = "";
  for (let i = 0; i < u8.length; i += 0x8000) {
    s += String.fromCharCode.apply(null, u8.subarray(i, i + 0x8000));
  }
  return btoa(s);
}

function b64u8(b64) {
  const s = atob(b64.trim());
  const u = new Uint8Array(s.length);
  for (let i = 0; i < s.length; i++) u[i] = s.charCodeAt(i);
  return u;
}

async function deriveKey(pw, salt) {
  const km = await crypto.subtle.importKey("raw", enc.encode(pw), "PBKDF2", false, ["deriveKey"]);
  return crypto.subtle.deriveKey(
    {name:"PBKDF2", salt:new Uint8Array(salt), iterations:210000, hash:"SHA-256"},
    km,
    {name:"AES-GCM", length:256},
    false,
    ["encrypt", "decrypt"]
  );
}

async function encryptObj(obj, pw) {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const key = await deriveKey(pw, salt);
  const plaintext = enc.encode(JSON.stringify(obj));
  const ciphertext = await crypto.subtle.encrypt({name:"AES-GCM", iv}, key, plaintext);
  const container = {
    version: 1,
    kdf: "PBKDF2-SHA-256",
    iterations: 210000,
    cipher: "AES-256-GCM",
    salt: u8b64(salt),
    iv: u8b64(iv),
    data: u8b64(new Uint8Array(ciphertext))
  };
  return btoa(unescape(encodeURIComponent(JSON.stringify(container))));
}

async function decryptObj(encoded, pw) {
  let raw = encoded.trim();
  let container;
  try {
    container = JSON.parse(decodeURIComponent(escape(dec.decode(b64u8(raw)))));
  } catch (_) {
    container = JSON.parse(dec.decode(b64u8(raw)));
  }
  if (!container || container.version !== 1 || container.kdf !== "PBKDF2-SHA-256" ||
      container.cipher !== "AES-256-GCM" || typeof container.salt !== "string" ||
      typeof container.iv !== "string" || typeof container.data !== "string") {
    throw new Error("invalid");
  }
  const key = await deriveKey(pw, b64u8(container.salt));
  const plaintext = await crypto.subtle.decrypt(
    {name:"AES-GCM", iv:b64u8(container.iv)},
    key,
    b64u8(container.data)
  );
  return JSON.parse(dec.decode(plaintext));
}

function setMessage(id, text, ok) {
  const el = byId(id);
  el.textContent = text || "";
  el.className = "msg" + (text ? (ok ? " ok" : " err") : "");
}

function showVault() {
  byId("editor").classList.remove("hide");
  byId("out").classList.remove("hide");
  renderProviders();
}

function renderProviders() {
  const root = byId("provs");
  root.replaceChildren();

  const providers = VAULT && VAULT.providers && typeof VAULT.providers === "object"
    ? VAULT.providers
    : {};

  for (const name of Object.keys(providers)) {
    if (!providers[name] || typeof providers[name] !== "object" || Array.isArray(providers[name])) {
      providers[name] = {};
    }

    const box = document.createElement("section");
    box.className = "prov";

    const heading = document.createElement("h3");
    const title = document.createElement("span");
    title.textContent = name;
    heading.appendChild(title);

    const removeProvider = document.createElement("button");
    removeProvider.className = "btn sm";
    removeProvider.type = "button";
    removeProvider.textContent = tr("del");
    removeProvider.title = L === "de" ? "Anbieter entfernen" : "Remove provider";
    removeProvider.addEventListener("click", () => {
      delete VAULT.providers[name];
      renderProviders();
    });
    heading.appendChild(removeProvider);
    box.appendChild(heading);

    const fields = providers[name];
    for (const fieldName of Object.keys(fields)) {
      const row = document.createElement("div");
      row.className = "kv";

      const keyInput = document.createElement("input");
      keyInput.className = "k";
      keyInput.value = fieldName;
      keyInput.setAttribute("aria-label", tr("field"));
      keyInput.addEventListener("change", () => {
        const newName = keyInput.value.trim();
        if (newName && newName !== fieldName) {
          const oldValue = fields[fieldName];
          delete fields[fieldName];
          fields[newName] = oldValue;
          renderProviders();
        } else if (!newName) {
          keyInput.value = fieldName;
        }
      });

      const valueInput = document.createElement("input");
      valueInput.value = fields[fieldName] == null ? "" : String(fields[fieldName]);
      valueInput.setAttribute("aria-label", tr("value"));
      valueInput.addEventListener("input", () => {
        fields[fieldName] = valueInput.value;
      });

      const removeField = document.createElement("button");
      removeField.className = "btn sm";
      removeField.type = "button";
      removeField.textContent = tr("del");
      removeField.title = L === "de" ? "Feld entfernen" : "Remove field";
      removeField.addEventListener("click", () => {
        delete fields[fieldName];
        renderProviders();
      });

      row.append(keyInput, valueInput, removeField);
      box.appendChild(row);
    }

    const addFieldRow = document.createElement("div");
    addFieldRow.className = "row";
    addFieldRow.style.marginTop = "6px";

    const addFieldButton = document.createElement("button");
    addFieldButton.className = "btn sm";
    addFieldButton.type = "button";
    addFieldButton.textContent = tr("addField");
    addFieldButton.addEventListener("click", () => {
      let candidate = tr("newField");
      let suffix = 2;
      while (Object.prototype.hasOwnProperty.call(fields, candidate)) {
        candidate = tr("newField") + " " + suffix++;
      }
      fields[candidate] = "";
      renderProviders();
    });
    addFieldRow.appendChild(addFieldButton);
    box.appendChild(addFieldRow);
    root.appendChild(box);
  }

  if (Object.keys(providers).length === 0) {
    const empty = document.createElement("div");
    empty.className = "muted";
    empty.textContent = L === "de" ? "Noch keine Anbieter." : "No providers yet.";
    root.appendChild(empty);
  }
}

byId("file").addEventListener("change", async event => {
  const file = event.target.files && event.target.files[0];
  if (!file) return;
  try {
    byId("blob").value = await file.text();
    setMessage("openMsg", "", true);
  } catch (_) {
    setMessage("openMsg", tr("noInput"), false);
  }
});

byId("openBtn").addEventListener("click", async () => {
  const pw = byId("pass").value;
  if (!pw) {
    setMessage("openMsg", tr("needPass"), false);
    return;
  }
  const input = byId("blob").value.trim();
  if (!input) {
    setMessage("openMsg", tr("noInput"), false);
    return;
  }
  try {
    const opened = await decryptObj(input, pw);
    if (!opened || typeof opened !== "object" || !opened.providers ||
        typeof opened.providers !== "object" || Array.isArray(opened.providers)) {
      throw new Error("invalid");
    }
    VAULT = opened;
    showVault();
    setMessage("openMsg", tr("opened"), true);
  } catch (_) {
    setMessage("openMsg", tr("bad"), false);
  }
});

byId("newBtn").addEventListener("click", () => {
  VAULT = {
    meta: {created: new Date().toISOString()},
    providers: {}
  };
  byId("result").value = "";
  setMessage("saveMsg", "", true);
  showVault();
  setMessage("openMsg", tr("created"), true);
});

function addProvider() {
  if (!VAULT) {
    setMessage("openMsg", tr("needOpen"), false);
    return;
  }
  const input = byId("newProv");
  const name = input.value.trim();
  if (!name) return;
  if (!Object.prototype.hasOwnProperty.call(VAULT.providers, name)) {
    VAULT.providers[name] = {};
  }
  input.value = "";
  renderProviders();
}

byId("addProvBtn").addEventListener("click", addProvider);
byId("newProv").addEventListener("keydown", event => {
  if (event.key === "Enter") {
    event.preventDefault();
    addProvider();
  }
});

byId("encBtn").addEventListener("click", async () => {
  if (!VAULT) {
    setMessage("saveMsg", tr("needOpen"), false);
    return;
  }
  const pw = byId("pass").value;
  if (!pw) {
    setMessage("saveMsg", tr("needPass"), false);
    return;
  }
  try {
    byId("result").value = await encryptObj(VAULT, pw);
    setMessage("saveMsg", tr("encrypted"), true);
  } catch (_) {
    setMessage("saveMsg", tr("bad"), false);
  }
});

byId("dlBtn").addEventListener("click", () => {
  const value = byId("result").value.trim();
  if (!value) {
    setMessage("saveMsg", tr("needOpen"), false);
    return;
  }
  const blob = new Blob([value + "\n"], {type:"application/octet-stream"});
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = "vault.svpb";
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
  setMessage("saveMsg", tr("encrypted"), true);
});

byId("expBtn").addEventListener("click", () => {
  if (!VAULT) {
    setMessage("saveMsg", tr("needOpen"), false);
    return;
  }
  byId("result").value = JSON.stringify(VAULT, null, 2);
  setMessage("saveMsg", "", true);
});
</script>
</body>
</html>
'@

try {
    [System.IO.File]::WriteAllText(
        $outputPath,
        $html,
        [System.Text.UTF8Encoding]::new($false)
    )
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
