#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "91bb71ff3c19c450ca7189119b5090a23d4b943df2388b439c70af0c25985fe9", "source_sha256": "401c6d0ca316891e8b37b73cf1957051780b0a3c8566489cc06a2ce23b0fb237", "target_language": "ruby"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.sh — portiert nach ruby
# Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68.sh
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if ARGV.length != 1
  warn "Aufruf: #{$PROGRAM_NAME} <Ausgabedatei>"
  exit 1
end

output_path = ARGV[0]

html = <<~'HTML'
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
  .kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center}
  .kv input{font-size:12px;padding:5px 7px}
  .kv .k{color:var(--muted);font-weight:600}
  .muted{color:var(--faint);font-size:13px}
  .hide{display:none}
  .foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5}
  a{color:var(--accent)}
  @media(max-width:560px){.kv{grid-template-columns:1fr}.kv .k{margin-top:3px}}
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
    const translations = {
      title: {de:"Secret-Vault Public",en:"Secret-Vault Public"},
      sub: {de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
      hOpen: {de:"Öffnen oder neu",en:"Open or new"},
      pass: {de:"Passphrase",en:"Passphrase"},
      file: {de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},
      blob: {de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},
      open: {de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},
      neu: {de:"Neuer leerer Vault",en:"New empty vault"},
      hEdit: {de:"Inhalt",en:"Content"},
      newProv: {de:"Neuer Anbieter (Name)",en:"New provider (name)"},
      addProv: {de:"+ Anbieter",en:"+ Provider"},
      hSave: {de:"Speichern / Export",en:"Save / Export"},
      enc: {de:"Verschlüsseln",en:"Encrypt"},
      dl: {de:"Als .svpb herunterladen",en:"Download as .svpb"},
      exp: {de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
      result: {de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
      foot: {de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
      needPass: {de:"Passphrase eingeben.",en:"Enter a passphrase."},
      noInput: {de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
      bad: {de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
      opened: {de:"Geöffnet.",en:"Opened."},
      created: {de:"Neuer Vault angelegt.",en:"New vault created."},
      encrypted: {de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
      needOpen: {de:"Erst öffnen/anlegen.",en:"Open/create first."},
      field: {de:"Feld",en:"field"},
      value: {de:"Wert",en:"value"},
      addField: {de:"+ Feld",en:"+ field"},
      del: {de:"✕",en:"✕"},
      newField: {de:"neues Feld",en:"new field"},
      newValue: {de:"Wert",en:"value"}
    };
    const tr = key => translations[key][language];
    const byId = id => document.getElementById(id);

    byId("title").textContent = tr("title");
    byId("sub").textContent = tr("sub");
    document.title = tr("title");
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

    let vault = null;
    let encryptedResult = "";

    const encoder = new TextEncoder();
    const decoder = new TextDecoder();

    function bytesToBase64(bytes) {
      let binary = "";
      for (let i = 0; i < bytes.length; i += 0x8000) {
        binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
      }
      return btoa(binary);
    }

    function base64ToBytes(value) {
      const binary = atob(value.trim());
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
        ["encrypt", "decrypt"]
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
        format: "svpb",
        version: 1,
        kdf: "PBKDF2",
        iterations: 210000,
        hash: "SHA-256",
        cipher: "AES-256-GCM",
        salt: bytesToBase64(salt),
        iv: bytesToBase64(iv),
        ciphertext: bytesToBase64(new Uint8Array(ciphertext))
      };
      return bytesToBase64(encoder.encode(JSON.stringify(container)));
    }

    function parseContainer(input) {
      const trimmed = input.trim();
      if (!trimmed) throw new Error("empty");
      if (trimmed.startsWith("{")) return JSON.parse(trimmed);
      const decoded = decoder.decode(base64ToBytes(trimmed));
      return JSON.parse(decoded);
    }

    async function decryptObject(input, passphrase) {
      const container = parseContainer(input);
      if (!container || container.format !== "svpb" || container.version !== 1 ||
          container.kdf !== "PBKDF2" || container.cipher !== "AES-256-GCM") {
        throw new Error("invalid container");
      }
      const iterations = Number(container.iterations);
      if (!Number.isInteger(iterations) || iterations < 1 || iterations > 2000000) {
        throw new Error("invalid iterations");
      }

      const salt = base64ToBytes(container.salt);
      const iv = base64ToBytes(container.iv);
      const ciphertext = base64ToBytes(container.ciphertext);
      if (salt.length !== 16 || iv.length !== 12 || ciphertext.length < 16) {
        throw new Error("invalid data");
      }

      const material = await crypto.subtle.importKey(
        "raw",
        encoder.encode(passphrase),
        "PBKDF2",
        false,
        ["deriveKey"]
      );
      const key = await crypto.subtle.deriveKey(
        {name:"PBKDF2", salt, iterations, hash:container.hash || "SHA-256"},
        material,
        {name:"AES-GCM", length:256},
        false,
        ["decrypt"]
      );
      const plaintext = await crypto.subtle.decrypt({name:"AES-GCM", iv}, key, ciphertext);
      return JSON.parse(decoder.decode(plaintext));
    }

    function showMessage(element, text, isError = false) {
      element.textContent = text;
      element.className = isError ? "msg err" : "msg ok";
    }

    function validVault(value) {
      return value && typeof value === "object" &&
        value.providers && typeof value.providers === "object" &&
        !Array.isArray(value.providers);
    }

    function renderVault() {
      const host = byId("provs");
      host.replaceChildren();

      for (const [providerName, fields] of Object.entries(vault.providers)) {
        const section = document.createElement("section");
        section.className = "prov";

        const heading = document.createElement("h3");
        const name = document.createElement("span");
        name.textContent = providerName;
        heading.appendChild(name);

        const removeProvider = document.createElement("button");
        removeProvider.type = "button";
        removeProvider.className = "btn sm";
        removeProvider.textContent = tr("del");
        removeProvider.setAttribute("aria-label", providerName);
        removeProvider.addEventListener("click", () => {
          delete vault.providers[providerName];
          renderVault();
        });
        heading.appendChild(removeProvider);
        section.appendChild(heading);

        for (const [fieldName, fieldValue] of Object.entries(fields)) {
          const row = document.createElement("div");
          row.className = "kv";

          const keyInput = document.createElement("input");
          keyInput.className = "k";
          keyInput.value = fieldName;
          keyInput.setAttribute("aria-label", tr("field"));
          keyInput.addEventListener("change", () => {
            const newName = keyInput.value.trim();
            if (!newName || newName === fieldName) {
              keyInput.value = fieldName;
              return;
            }
            fields[newName] = fields[fieldName];
            delete fields[fieldName];
            renderVault();
          });

          const valueInput = document.createElement("input");
          valueInput.value = String(fieldValue ?? "");
          valueInput.setAttribute("aria-label", tr("value"));
          valueInput.addEventListener("input", () => {
            fields[fieldName] = valueInput.value;
          });

          const removeField = document.createElement("button");
          removeField.type = "button";
          removeField.className = "btn sm";
          removeField.textContent = tr("del");
          removeField.setAttribute("aria-label", tr("del"));
          removeField.addEventListener("click", () => {
            delete fields[fieldName];
            renderVault();
          });

          row.append(keyInput, valueInput, removeField);
          section.appendChild(row);
        }

        const addFieldRow = document.createElement("div");
        addFieldRow.className = "row";
        const newFieldName = document.createElement("input");
        newFieldName.placeholder = tr("newField");
        newFieldName.style.maxWidth = "180px";
        const newFieldValue = document.createElement("input");
        newFieldValue.placeholder = tr("newValue");
        newFieldValue.style.maxWidth = "240px";
        const addFieldButton = document.createElement("button");
        addFieldButton.type = "button";
        addFieldButton.className = "btn sm";
        addFieldButton.textContent = tr("addField");
        addFieldButton.addEventListener("click", () => {
          const fieldName = newFieldName.value.trim();
          if (!fieldName) {
            newFieldName.focus();
            return;
          }
          fields[fieldName] = newFieldValue.value;
          renderVault();
        });
        addFieldRow.append(newFieldName, newFieldValue, addFieldButton);
        section.appendChild(addFieldRow);
        host.appendChild(section);
      }
    }

    function activateVault(value) {
      vault = value;
      byId("editor").classList.remove("hide");
      byId("out").classList.remove("hide");
      byId("result").value = "";
      encryptedResult = "";
      renderVault();
    }

    byId("file").addEventListener("change", async event => {
      const file = event.target.files && event.target.files[0];
      if (!file) return;
      byId("blob").value = await file.text();
    });

    byId("openBtn").addEventListener("click", async () => {
      const passphrase = byId("pass").value;
      if (!passphrase) {
        showMessage(byId("openMsg"), tr("needPass"), true);
        return;
      }

      const input = byId("blob").value;
      if (!input.trim()) {
        showMessage(byId("openMsg"), tr("noInput"), true);
        return;
      }

      try {
        const opened = await decryptObject(input, passphrase);
        if (!validVault(opened)) throw new Error("invalid vault");
        activateVault(opened);
        showMessage(byId("openMsg"), tr("opened"));
      } catch (_) {
        showMessage(byId("openMsg"), tr("bad"), true);
      }
    });

    byId("newBtn").addEventListener("click", () => {
      activateVault({meta:{}, providers:{}});
      showMessage(byId("openMsg"), tr("created"));
    });

    function addProvider() {
      if (!vault) {
        showMessage(byId("saveMsg"), tr("needOpen"), true);
        return;
      }
      const input = byId("newProv");
      const name = input.value.trim();
      if (!name) {
        input.focus();
        return;
      }
      if (!Object.prototype.hasOwnProperty.call(vault.providers, name)) {
        vault.providers[name] = {};
      }
      input.value = "";
      renderVault();
    }

    byId("addProvBtn").addEventListener("click", addProvider);
    byId("newProv").addEventListener("keydown", event => {
      if (event.key === "Enter") addProvider();
    });

    byId("encBtn").addEventListener("click", async () => {
      if (!vault) {
        showMessage(byId("saveMsg"), tr("needOpen"), true);
        return;
      }
      const passphrase = byId("pass").value;
      if (!passphrase) {
        showMessage(byId("saveMsg"), tr("needPass"), true);
        return;
      }
      try {
        encryptedResult = await encryptObject(vault, passphrase);
        byId("result").value = encryptedResult;
        showMessage(byId("saveMsg"), tr("encrypted"));
      } catch (_) {
        showMessage(byId("saveMsg"), tr("bad"), true);
      }
    });

    byId("dlBtn").addEventListener("click", async () => {
      if (!vault) {
        showMessage(byId("saveMsg"), tr("needOpen"), true);
        return;
      }
      if (!encryptedResult) {
        const passphrase = byId("pass").value;
        if (!passphrase) {
          showMessage(byId("saveMsg"), tr("needPass"), true);
          return;
        }
        try {
          encryptedResult = await encryptObject(vault, passphrase);
          byId("result").value = encryptedResult;
        } catch (_) {
          showMessage(byId("saveMsg"), tr("bad"), true);
          return;
        }
      }
      const blob = new Blob([encryptedResult], {type:"application/octet-stream"});
      const url = URL.createObjectURL(blob);
      const link = document.createElement("a");
      link.href = url;
      link.download = "vault.svpb";
      document.body.appendChild(link);
      link.click();
      link.remove();
      URL.revokeObjectURL(url);
      showMessage(byId("saveMsg"), tr("encrypted"));
    });

    byId("expBtn").addEventListener("click", () => {
      if (!vault) {
        showMessage(byId("saveMsg"), tr("needOpen"), true);
        return;
      }
      byId("result").value = JSON.stringify(vault, null, 2);
      encryptedResult = "";
      showMessage(byId("saveMsg"), tr("encrypted"));
    });
  })();
  </script>
  </body>
  </html>
HTML

File.write(output_path, html)
