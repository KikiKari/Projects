<?php
// abstraction-provenance: {"artifact_sha256": "0b281585d14e0171b7eacf253bc7c8b19229c6ac86d1344f74cbd6fbdb887fae", "source_sha256": "401c6d0ca316891e8b37b73cf1957051780b0a3c8566489cc06a2ce23b0fb237", "target_language": "php"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.sh — portiert nach php
// Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.sh
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py
if ($argc !== 2) {
    fwrite(STDERR, "Aufruf: " . $argv[0] . " <Ausgabedatei>\n");
    exit(1);
}

$html = <<<'HTML'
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
:root{color-scheme:light;--ink:#1b1c1f;--muted:#6c6e75;--faint:#9a9ca3;--card:#fff;--line:#e9eaee;--accent:#5b5bd6;--accent2:#7c5cff;--ok:#22a06b;--err:#e0533d;--radius:16px;--shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06)}
*{box-sizing:border-box}
body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed}
.wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px}
.brand{display:flex;align-items:center;gap:12px;margin-bottom:4px}
.mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto}
.mark:after{content:"";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92)}
h1{font-size:21px;margin:0;font-weight:700}
.sub{color:var(--muted);font-size:13px;margin:2px 0 16px}
.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px}
.card h2{font-size:14px;margin:0 0 10px}
label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px}
input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff}
textarea{min-height:90px;white-space:pre;overflow:auto}
.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center}
.btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s}
.btn:hover{transform:translateY(-1px)}
.btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent}
.btn.sm{padding:5px 9px;font-size:12px}
.msg{font-size:12px;margin-left:6px}
.msg.ok{color:var(--ok)}
.msg.err{color:var(--err)}
.prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px}
.prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px}
.kv{display:grid;grid-template-columns:minmax(100px,180px) minmax(100px,1fr) auto;gap:6px;margin:4px 0;align-items:center}
.kv input{font-size:12px;padding:5px 7px}
.kv .k{color:var(--muted);font-weight:600}
.muted{color:var(--faint);font-size:13px}
.hide{display:none}
.foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5}
a{color:var(--accent)}
</style>
</head>
<body>
<div class="wrap">
  <div class="brand"><div class="mark"></div><h1 id="title">Secret-Vault Public</h1></div>
  <div class="sub" id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>

  <div class="card">
    <h2 id="h-open">Öffnen oder neu</h2>
    <label class="lab" id="l-pass">Passphrase</label>
    <input id="pass" type="password" placeholder="Passphrase…" autocomplete="current-password">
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
      <button class="btn" id="dlBtn">Als .svpb herunterladen</button>
      <button class="btn" id="expBtn">Klartext-JSON exportieren</button>
      <span class="msg" id="saveMsg"></span>
    </div>
    <label class="lab" id="l-result">Ergebnis (zum Kopieren/Speichern)</label>
    <textarea id="result" readonly></textarea>
  </div>

  <div class="foot" id="foot"></div>
</div>

<script>
(() => {
"use strict";

const language = ((navigator.language || "en").toLowerCase().startsWith("de")) ? "de" : "en";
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
  newValue:{de:"Wert",en:"value"},
  empty:{de:"Noch keine Felder.",en:"No fields yet."}
};
const tr = key => T[key][language];
const $ = id => document.getElementById(id);

document.documentElement.lang = language;
$("title").textContent = tr("title");
$("sub").textContent = tr("sub");
document.title = tr("title");
$("h-open").textContent = tr("hOpen");
$("l-pass").textContent = tr("pass");
$("l-file").textContent = tr("file");
$("blob").placeholder = tr("blob");
$("openBtn").textContent = tr("open");
$("newBtn").textContent = tr("neu");
$("h-edit").textContent = tr("hEdit");
$("newProv").placeholder = tr("newProv");
$("addProvBtn").textContent = tr("addProv");
$("h-save").textContent = tr("hSave");
$("encBtn").textContent = tr("enc");
$("dlBtn").textContent = tr("dl");
$("expBtn").textContent = tr("exp");
$("l-result").textContent = tr("result");
$("foot").textContent = tr("foot");

const encoder = new TextEncoder();
const decoder = new TextDecoder();
let vault = null;

function setMessage(element, text, ok) {
  element.textContent = text;
  element.className = "msg " + (ok ? "ok" : "err");
}

function bytesToBase64(bytes) {
  let binary = "";
  for (let i = 0; i < bytes.length; i += 0x8000) {
    binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  }
  return btoa(binary);
}

function base64ToBytes(base64) {
  const binary = atob(base64.trim().replace(/\s+/g, ""));
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

async function deriveKey(passphrase, salt) {
  const material = await crypto.subtle.importKey(
    "raw",
    encoder.encode(passphrase),
    "PBKDF2",
    false,
    ["deriveKey"]
  );
  return crypto.subtle.deriveKey(
    {name:"PBKDF2", salt:new Uint8Array(salt), iterations:210000, hash:"SHA-256"},
    material,
    {name:"AES-GCM", length:256},
    false,
    ["encrypt","decrypt"]
  );
}

async function encryptObject(object, passphrase) {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const key = await deriveKey(passphrase, salt);
  const ciphertext = await crypto.subtle.encrypt(
    {name:"AES-GCM", iv},
    key,
    encoder.encode(JSON.stringify(object))
  );
  const container = {
    format:"svpb",
    version:1,
    kdf:{name:"PBKDF2", hash:"SHA-256", iterations:210000, salt:bytesToBase64(salt)},
    cipher:{name:"AES-256-GCM", iv:bytesToBase64(iv), ciphertext:bytesToBase64(new Uint8Array(ciphertext))}
  };
  return bytesToBase64(encoder.encode(JSON.stringify(container)));
}

async function decryptObject(encoded, passphrase) {
  const raw = decoder.decode(base64ToBytes(encoded));
  const container = JSON.parse(raw);
  if (!container || container.format !== "svpb" || container.version !== 1 ||
      !container.kdf || !container.cipher ||
      container.kdf.name !== "PBKDF2" || container.cipher.name !== "AES-256-GCM" ||
      container.kdf.iterations !== 210000 || container.kdf.hash !== "SHA-256") {
    throw new Error("Invalid vault format");
  }
  const salt = base64ToBytes(container.kdf.salt);
  const iv = base64ToBytes(container.cipher.iv);
  const ciphertext = base64ToBytes(container.cipher.ciphertext);
  const key = await deriveKey(passphrase, salt);
  const plaintext = await crypto.subtle.decrypt({name:"AES-GCM", iv}, key, ciphertext);
  const object = JSON.parse(decoder.decode(plaintext));
  if (!object || typeof object !== "object" || !object.providers ||
      typeof object.providers !== "object" || Array.isArray(object.providers)) {
    throw new Error("Invalid vault contents");
  }
  return object;
}

function normalizeVault(object) {
  if (!object.meta || typeof object.meta !== "object") object.meta = {};
  if (!object.providers || typeof object.providers !== "object" || Array.isArray(object.providers)) {
    object.providers = {};
  }
  for (const [name, provider] of Object.entries(object.providers)) {
    if (!provider || typeof provider !== "object" || Array.isArray(provider)) {
      object.providers[name] = {fields:{}};
    } else if (!provider.fields || typeof provider.fields !== "object" || Array.isArray(provider.fields)) {
      provider.fields = {};
    }
  }
  return object;
}

function renderVault() {
  const container = $("provs");
  container.replaceChildren();

  for (const [providerName, provider] of Object.entries(vault.providers)) {
    const box = document.createElement("div");
    box.className = "prov";

    const heading = document.createElement("h3");
    const nameInput = document.createElement("input");
    nameInput.value = providerName;
    nameInput.setAttribute("aria-label", tr("newProv"));
    nameInput.addEventListener("change", () => {
      const newName = nameInput.value.trim();
      if (!newName || (newName !== providerName && Object.hasOwn(vault.providers, newName))) {
        nameInput.value = providerName;
        return;
      }
      if (newName !== providerName) {
        const entries = Object.entries(vault.providers);
        const updated = {};
        for (const [name, data] of entries) updated[name === providerName ? newName : name] = data;
        vault.providers = updated;
        renderVault();
      }
    });
    heading.appendChild(nameInput);

    const removeProvider = document.createElement("button");
    removeProvider.type = "button";
    removeProvider.className = "btn sm";
    removeProvider.textContent = tr("del");
    removeProvider.title = tr("del");
    removeProvider.addEventListener("click", () => {
      delete vault.providers[providerName];
      renderVault();
    });
    heading.appendChild(removeProvider);
    box.appendChild(heading);

    const fields = Object.entries(provider.fields);
    if (fields.length === 0) {
      const empty = document.createElement("div");
      empty.className = "muted";
      empty.textContent = tr("empty");
      box.appendChild(empty);
    }

    for (const [fieldName, fieldValue] of fields) {
      const row = document.createElement("div");
      row.className = "kv";

      const keyInput = document.createElement("input");
      keyInput.value = fieldName;
      keyInput.placeholder = tr("newField");
      keyInput.setAttribute("aria-label", tr("field"));
      keyInput.addEventListener("change", () => {
        const newKey = keyInput.value.trim();
        if (!newKey || (newKey !== fieldName && Object.hasOwn(provider.fields, newKey))) {
          keyInput.value = fieldName;
          return;
        }
        if (newKey !== fieldName) {
          const updated = {};
          for (const [key, value] of Object.entries(provider.fields)) {
            updated[key === fieldName ? newKey : key] = value;
          }
          provider.fields = updated;
          renderVault();
        }
      });

      const valueInput = document.createElement("input");
      valueInput.value = typeof fieldValue === "string" ? fieldValue : JSON.stringify(fieldValue);
      valueInput.placeholder = tr("newValue");
      valueInput.setAttribute("aria-label", tr("value"));
      valueInput.addEventListener("input", () => { provider.fields[fieldName] = valueInput.value; });

      const removeField = document.createElement("button");
      removeField.type = "button";
      removeField.className = "btn sm";
      removeField.textContent = tr("del");
      removeField.title = tr("del");
      removeField.addEventListener("click", () => {
        delete provider.fields[fieldName];
        renderVault();
      });

      row.append(keyInput, valueInput, removeField);
      box.appendChild(row);
    }

    const addField = document.createElement("button");
    addField.type = "button";
    addField.className = "btn sm";
    addField.textContent = tr("addField");
    addField.addEventListener("click", () => {
      let name = tr("newField");
      let suffix = 2;
      while (Object.hasOwn(provider.fields, name)) name = tr("newField") + " " + suffix++;
      provider.fields[name] = "";
      renderVault();
    });
    box.appendChild(addField);
    container.appendChild(box);
  }
}

function showEditor() {
  $("editor").classList.remove("hide");
  $("out").classList.remove("hide");
  renderVault();
}

function createDownload(contents, filename, mimeType) {
  const blob = new Blob([contents], {type:mimeType});
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  link.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

$("file").addEventListener("change", async event => {
  const file = event.target.files && event.target.files[0];
  if (!file) return;
  try {
    $("blob").value = await file.text();
    setMessage($("openMsg"), "", true);
  } catch {
    setMessage($("openMsg"), tr("noInput"), false);
  }
});

$("openBtn").addEventListener("click", async () => {
  const passphrase = $("pass").value;
  if (!passphrase) {
    setMessage($("openMsg"), tr("needPass"), false);
    return;
  }
  const input = $("blob").value.trim();
  if (!input) {
    setMessage($("openMsg"), tr("noInput"), false);
    return;
  }
  try {
    vault = normalizeVault(await decryptObject(input, passphrase));
    showEditor();
    setMessage($("openMsg"), tr("opened"), true);
  } catch {
    setMessage($("openMsg"), tr("bad"), false);
  }
});

$("newBtn").addEventListener("click", () => {
  vault = {meta:{createdAt:new Date().toISOString()}, providers:{}};
  $("pass").value = "";
  $("blob").value = "";
  showEditor();
  setMessage($("openMsg"), tr("created"), true);
});

$("addProvBtn").addEventListener("click", () => {
  if (!vault) {
    setMessage($("openMsg"), tr("needOpen"), false);
    return;
  }
  const name = $("newProv").value.trim();
  if (!name) return;
  if (Object.hasOwn(vault.providers, name)) {
    $("newProv").focus();
    return;
  }
  vault.providers[name] = {fields:{}};
  $("newProv").value = "";
  renderVault();
});

$("newProv").addEventListener("keydown", event => {
  if (event.key === "Enter") {
    event.preventDefault();
    $("addProvBtn").click();
  }
});

$("encBtn").addEventListener("click", async () => {
  if (!vault) {
    setMessage($("saveMsg"), tr("needOpen"), false);
    return;
  }
  const passphrase = $("pass").value;
  if (!passphrase) {
    setMessage($("saveMsg"), tr("needPass"), false);
    return;
  }
  try {
    $("result").value = await encryptObject(vault, passphrase);
    setMessage($("saveMsg"), tr("encrypted"), true);
  } catch {
    setMessage($("saveMsg"), tr("bad"), false);
  }
});

$("dlBtn").addEventListener("click", () => {
  const contents = $("result").value.trim();
  if (!contents) {
    setMessage($("saveMsg"), tr("needOpen"), false);
    return;
  }
  createDownload(contents, "secret-vault.svpb", "text/plain;charset=utf-8");
});

$("expBtn").addEventListener("click", () => {
  if (!vault) {
    setMessage($("saveMsg"), tr("needOpen"), false);
    return;
  }
  const contents = JSON.stringify(vault, null, 2);
  $("result").value = contents;
  createDownload(contents, "secret-vault.json", "application/json;charset=utf-8");
  setMessage($("saveMsg"), tr("encrypted"), true);
});
})();
</script>
</body>
</html>
HTML;

if (@file_put_contents($argv[1], $html) === false) {
    fwrite(STDERR, "Fehler: Ausgabedatei konnte nicht geschrieben werden.\n");
    exit(1);
}
?>
