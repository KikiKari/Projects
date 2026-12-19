<?php
// abstraction-provenance: {"artifact_sha256": "dcb996562f51cc19c299b41f1a0a89e9462df493b56cee536462d431c6f161dc", "source_sha256": "3ab2bd948a34d1c5498ef8ae811054ea99ec36d6fedb19125e2d8c02b29d9e1d", "target_language": "php"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.tcl — portiert nach php
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.tcl
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py
// abstraction-provenance: {"artifact_sha256": "6cb07707ecbb5ee42e7b7b36eaa7e2111a49773a1a622d90f08cb8c73c20e435", "source_sha256": "dea72591cf00197f6909044b996e373f7d35b510ac1c44edf22285ba967c1b4c", "target_language": "tcl"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js — portiert nach tcl
// Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

// Prüfe Aufrufparameter
if ($argc !== 1) {
    fwrite(STDERR, "Aufruf: " . $argv[0] . " <Ausgabedatei>\n");
    exit(1);
}

$outputPath = $argv[1];

// HTML-Inhalt
$htmlContent = <<<HTML
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <title>Secret-Vault Public</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <style>
        body { font-family: sans-serif; padding: 20px; max-width: 800px; margin: auto; }
        h1, h2 { color: #333; }
        label { display: block; margin-top: 10px; font-weight: bold; }
        input[type="password"], textarea, input[type="file"] { width: 100%; padding: 8px; margin-top: 5px; box-sizing: border-box; }
        button { margin-top: 15px; padding: 10px 20px; cursor: pointer; }
        .hidden { display: none; }
        .field-row { display: flex; gap: 10px; margin-top: 10px; }
        .field-row input { flex: 1; }
        .del-btn { background: #f44336; color: white; border: none; padding: 5px 10px; cursor: pointer; }
        #result { white-space: pre-wrap; word-break: break-all; background: #f5f5f5; padding: 10px; min-height: 100px; }
    </style>
</head>
<body>
    <h1 data-lang="title">Secret-Vault Public</h1>
    <p data-lang="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</p>

    <div id="openSection">
        <h2 data-lang="hOpen">Öffnen oder neu</h2>
        <label data-lang="pass">Passphrase</label>
        <input type="password" id="passphrase" />

        <label data-lang="file">Vault laden (Datei oder Base64 einfügen)</label>
        <input type="file" id="fileInput" />
        <textarea id="base64Input" placeholder="…oder Base64 hier einfügen"></textarea>

        <button id="openBtn" data-lang="open">Öffnen / Entschlüsseln</button>
        <button id="newBtn" data-lang="neu">Neuer leerer Vault</button>
    </div>

    <div id="editSection" class="hidden">
        <h2 data-lang="hEdit">Inhalt</h2>
        <div id="providers"></div>
        <button id="addProviderBtn" data-lang="addProv">+ Anbieter</button>
    </div>

    <div id="saveSection" class="hidden">
        <h2 data-lang="hSave">Speichern / Export</h2>
        <button id="encryptBtn" data-lang="enc">Verschlüsseln</button>
        <button id="downloadBtn" data-lang="dl">Als .svpb herunterladen</button>
        <button id="exportBtn" data-lang="exp">Klartext-JSON exportieren</button>
    </div>

    <div id="resultSection" class="hidden">
        <h2 data-lang="result">Ergebnis (zum Kopieren/Speichern)</h2>
        <textarea id="result" readonly></textarea>
    </div>

    <p data-lang="foot">Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.</p>

    <script>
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
        field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},
        addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},
        newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}
    };

    // Sprache ermitteln
    function getLang() {
        const lang = navigator.language || navigator.userLanguage;
        return lang.startsWith('de') ? 'de' : 'en';
    }

    // UI-Texte setzen
    function setLang(lang) {
        document.querySelectorAll('[data-lang]').forEach(el => {
            const key = el.getAttribute('data-lang');
            if (T[key] && T[key][lang]) {
                el.textContent = T[key][lang];
            }
        });
    }

    setLang(getLang());

    // Globale Variablen
    let vault = null;
    let currentPassphrase = '';
    let currentBase64 = '';

    // DOM-Elemente
    const fileInput = document.getElementById('fileInput');
    const base64Input = document.getElementById('base64Input');
    const passphraseInput = document.getElementById('passphrase');
    const openBtn = document.getElementById('openBtn');
    const newBtn = document.getElementById('newBtn');
    const openSection = document.getElementById('openSection');
    const editSection = document.getElementById('editSection');
    const saveSection = document.getElementById('saveSection');
    const resultSection = document.getElementById('resultSection');
    const providersDiv = document.getElementById('providers');
    const addProviderBtn = document.getElementById('addProviderBtn');
    const encryptBtn = document.getElementById('encryptBtn');
    const downloadBtn = document.getElementById('downloadBtn');
    const exportBtn = document.getElementById('exportBtn');
    const resultArea = document.getElementById('result');

    // Hilfsfunktionen
    async function sha256(message) {
        const msgBuffer = new TextEncoder().encode(message);
        const hashBuffer = await crypto.subtle.digest('SHA-256', msgBuffer);
        return new Uint8Array(hashBuffer);
    }

    async function pbkdf2(password, salt, iterations = 100000) {
        const enc = new TextEncoder();
        const keyMaterial = await crypto.subtle.importKey('raw', enc.encode(password), { name: 'PBKDF2' }, false, ['deriveKey']);
        return await crypto.subtle.deriveKey({
            name: 'PBKDF2',
            salt: salt,
            iterations: iterations,
            hash: 'SHA-256'
        }, keyMaterial, { name: 'AES-GCM', length: 256 }, true, ['encrypt', 'decrypt']);
    }

    async function encryptData(data, passphrase) {
        const salt = crypto.getRandomValues(new Uint8Array(16));
        const iv = crypto.getRandomValues(new Uint8Array(12));
        const key = await pbkdf2(passphrase, salt);
        const enc = new TextEncoder();
        const encryptedContent = await crypto.subtle.encrypt({ name: 'AES-GCM', iv: iv }, key, enc.encode(JSON.stringify(data)));
        return {
            salt: Array.from(salt),
            iv: Array.from(iv),
            ciphertext: Array.from(new Uint8Array(encryptedContent))
        };
    }

    async function decryptData(encrypted, passphrase) {
        const salt = new Uint8Array(encrypted.salt);
        const iv = new Uint8Array(encrypted.iv);
        const ciphertext = new Uint8Array(encrypted.ciphertext);
        const key = await pbkdf2(passphrase, salt);
        try {
            const decryptedContent = await crypto.subtle.decrypt({ name: 'AES-GCM', iv: iv }, key, ciphertext);
            const dec = new TextDecoder();
            return JSON.parse(dec.decode(decryptedContent));
        } catch (e) {
            return null;
        }
    }

    // Vault laden
    async function loadVault() {
        const passphrase = passphraseInput.value.trim();
        if (!passphrase) {
            alert(T.needPass[getLang()]);
            return;
        }

        let base64Data = base64Input.value.trim();
        if (!base64Data && fileInput.files.length === 0) {
            alert(T.noInput[getLang()]);
            return;
        }

        if (fileInput.files.length > 0) {
            const file = fileInput.files[0];
            const reader = new FileReader();
            base64Data = await new Promise((resolve) => {
                reader.onload = () => resolve(reader.result.split(',')[1]);
                reader.readAsDataURL(file);
            });
        }

        try {
            const encrypted = JSON.parse(atob(base64Data));
            const decrypted = await decryptData(encrypted, passphrase);
            if (!decrypted) {
                alert(T.bad[getLang()]);
                return;
            }
            vault = decrypted;
            currentPassphrase = passphrase;
            currentBase64 = base64Data;
            openSection.classList.add('hidden');
            editSection.classList.remove('hidden');
            saveSection.classList.remove('hidden');
            resultSection.classList.add('hidden');
            alert(T.opened[getLang()]);
            renderProviders();
        } catch (e) {
            alert(T.bad[getLang()]);
        }
    }

    // Neuer Vault
    function createNewVault() {
        const passphrase = passphraseInput.value.trim();
        if (!passphrase) {
            alert(T.needPass[getLang()]);
            return;
        }

        vault = {
            version: 1,
            providers: []
        };
        currentPassphrase = passphrase;
        currentBase64 = '';
        openSection.classList.add('hidden');
        editSection.classList.remove('hidden');
        saveSection.classList.remove('hidden');
        resultSection.classList.add('hidden');
        alert(T.created[getLang()]);
        renderProviders();
    }

    // Anbieter rendern
    function renderProviders() {
        providersDiv.innerHTML = '';
        if (!vault || !vault.providers) return;

        vault.providers.forEach((provider, index) => {
            const div = document.createElement('div');
            div.className = 'field-row';
            div.innerHTML = `
                <input type="text" placeholder="${T.newProv[getLang()]}" value="${escapeHtml(provider.name || '')}" data-index="${index}" data-field="name" />
                <div class="fields-container"></div>
                <button class="del-btn" data-index="${index}">${T.del[getLang()]}</button>
            `;
            providersDiv.appendChild(div);

            const fieldsContainer = div.querySelector('.fields-container');
            if (provider.fields) {
                provider.fields.forEach((field, fieldIndex) => {
                    const fieldDiv = document.createElement('div');
                    fieldDiv.className = 'field-row';
                    fieldDiv.innerHTML = `
                        <input type="text" placeholder="${T.newField[getLang()]}" value="${escapeHtml(field.field || '')}" data-index="${index}" data-field-index="${fieldIndex}" data-field="field" />
                        <input type="text" placeholder="${T.newValue[getLang()]}" value="${escapeHtml(field.value || '')}" data-index="${index}" data-field-index="${fieldIndex}" data-field="value" />
                        <button class="del-btn" data-index="${index}" data-field-index="${fieldIndex}">${T.del[getLang()]}</button>
                    `;
                    fieldsContainer.appendChild(fieldDiv);
                });
            }

            const addFieldBtn = document.createElement('button');
            addFieldBtn.textContent = T.addField[getLang()];
            addFieldBtn.style.marginLeft = '10px';
            addFieldBtn.onclick = () => addField(index);
            div.appendChild(addFieldBtn);
        });

        // Event-Listener für Anbieter-Änderungen
        providersDiv.querySelectorAll('input').forEach(input => {
            input.addEventListener('input', handleProviderInput);
        });

        providersDiv.querySelectorAll('.del-btn').forEach(btn => {
            btn.addEventListener('click', handleDelete);
        });
    }

    function escapeHtml(text) {
        if (!text) return '';
        return text
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;")
            .replace(/'/g, "&#039;");
    }

    function handleProviderInput(e) {
        const target = e.target;
        const index = parseInt(target.dataset.index);
        const field = target.dataset.field;

        if (target.dataset.fieldIndex !== undefined) {
            const fieldIndex = parseInt(target.dataset.fieldIndex);
            if (field === 'field') {
                vault.providers[index].fields[fieldIndex].field = target.value;
            } else if (field === 'value') {
                vault.providers[index].fields[fieldIndex].value = target.value;
            }
        } else {
            if (field === 'name') {
                vault.providers[index].name = target.value;
            }
        }
    }

    function handleDelete(e) {
        const target = e.target;
        const index = parseInt(target.dataset.index);

        if (target.dataset.fieldIndex !== undefined) {
            const fieldIndex = parseInt(target.dataset.fieldIndex);
            vault.providers[index].fields.splice(fieldIndex, 1);
        } else {
            vault.providers.splice(index, 1);
        }
        renderProviders();
    }

    function addField(providerIndex) {
        if (!vault.providers[providerIndex].fields) {
            vault.providers[providerIndex].fields = [];
        }
        vault.providers[providerIndex].fields.push({ field: '', value: '' });
        renderProviders();
    }

    // Verschlüsseln
    async function encryptVault() {
        if (!vault) {
            alert(T.needOpen[getLang()]);
            return;
        }

        const encrypted = await encryptData(vault, currentPassphrase);
        const output = {
            salt: encrypted.salt,
            iv: encrypted.iv,
            ciphertext: encrypted.ciphertext
        };
        currentBase64 = btoa(JSON.stringify(output));
        resultArea.value = currentBase64;
        resultSection.classList.remove('hidden');
        alert(T.encrypted[getLang()]);
    }

    // Herunterladen
    function downloadVault() {
        if (!currentBase64) {
            alert(T.needOpen[getLang()]);
            return;
        }

        const blob = new Blob([currentBase64], { type: 'text/plain' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = 'vault.svpb';
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
    }

    // Export als JSON
    function exportVault() {
        if (!vault) {
            alert(T.needOpen[getLang()]);
            return;
        }

        resultArea.value = JSON.stringify(vault, null, 2);
        resultSection.classList.remove('hidden');
    }

    // Event-Listener
    openBtn.addEventListener('click', loadVault);
    newBtn.addEventListener('click', createNewVault);
    addProviderBtn.addEventListener('click', () => {
        if (!vault) {
            alert(T.needOpen[getLang()]);
            return;
        }
        vault.providers.push({ name: '', fields: [] });
        renderProviders();
    });
    encryptBtn.addEventListener('click', encryptVault);
    downloadBtn.addEventListener('click', downloadVault);
    exportBtn.addEventListener('click', exportVault);
    </script>
</body>
</html>
HTML;

// Versuche, die HTML-Datei zu schreiben
try {
    $result = file_put_contents($outputPath, $htmlContent);
    if ($result === false) {
        throw new Exception("Konnte Datei nicht schreiben.");
    }
} catch (Exception $e) {
    fwrite(STDERR, "Fehler: " . $e->getMessage() . "\n");
    exit(1);
}
