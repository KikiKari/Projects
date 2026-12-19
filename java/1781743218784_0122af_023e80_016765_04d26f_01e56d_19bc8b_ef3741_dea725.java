// abstraction-provenance: {"artifact_sha256": "07fa2a37fd5db7b71fe9dabb99711c75bf8a4146ffed952257e08812db86cafd", "source_sha256": "3ab2bd948a34d1c5498ef8ae811054ea99ec36d6fedb19125e2d8c02b29d9e1d", "target_language": "java"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.tcl — portiert nach java
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741_dea725.tcl
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.Arrays;
import java.util.List;

public class Main {
    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Aufruf: Main <Ausgabedatei>");
            System.exit(1);
        }

        String outputPath = args[0];

        String htmlContent = """
                <!DOCTYPE html>
                <html lang="de">
                <head>
                    <meta charset="UTF-8">
                    <title>Secret-Vault Public</title>
                    <meta name="viewport" content="width=device-width, initial-scale=1.0">
                    <style>
                        body { font-family: sans-serif; padding: 20px; max-width: 900px; margin: auto; }
                        h1, h2 { color: #333; }
                        label { display: block; margin-top: 10px; font-weight: bold; }
                        input[type="password"], textarea, input[type="file"] { width: 100%; padding: 8px; margin-top: 5px; box-sizing: border-box; }
                        button { margin-top: 15px; padding: 10px 20px; cursor: pointer; }
                        .hidden { display: none; }
                        .field-row { display: flex; gap: 10px; margin-top: 10px; }
                        .field-row input { flex: 1; }
                        .del-btn { background: #ff4444; color: white; border: none; padding: 5px 10px; cursor: pointer; }
                        #result { white-space: pre-wrap; word-break: break-all; background: #f5f5f5; padding: 10px; min-height: 100px; }
                    </style>
                </head>
                <body>
                    <h1 id="title">Secret-Vault Public</h1>
                    <p id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</p>

                    <h2 id="hOpen">Öffnen oder neu</h2>
                    <label for="passphrase">Passphrase</label>
                    <input type="password" id="passphrase" placeholder="Passphrase">
                    <label for="vaultFile">Vault laden (Datei oder Base64 einfügen)</label>
                    <input type="file" id="vaultFile">
                    <textarea id="base64Input" placeholder="…oder Base64 hier einfügen" rows="5"></textarea>
                    <button id="btnOpen">Öffnen / Entschlüsseln</button>
                    <button id="btnNew">Neuer leerer Vault</button>

                    <div id="editSection" class="hidden">
                        <h2 id="hEdit">Inhalt</h2>
                        <div id="providers"></div>
                        <button id="btnAddProvider">+ Anbieter</button>
                    </div>

                    <div id="saveSection" class="hidden">
                        <h2 id="hSave">Speichern / Export</h2>
                        <button id="btnEncrypt">Verschlüsseln</button>
                        <button id="btnDownload">Als .svpb herunterladen</button>
                        <button id="btnExport">Klartext-JSON exportieren</button>
                        <label>Ergebnis (zum Kopieren/Speichern)</label>
                        <textarea id="result" readonly></textarea>
                    </div>

                    <p id="foot">Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.</p>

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

                        let vault = null;
                        let currentLang = 'de';

                        function updateTexts() {
                            document.getElementById('title').textContent = T.title[currentLang];
                            document.getElementById('sub').textContent = T.sub[currentLang];
                            document.getElementById('hOpen').textContent = T.hOpen[currentLang];
                            document.querySelector('label[for="passphrase"]').textContent = T.pass[currentLang];
                            document.querySelector('label[for="vaultFile"]').textContent = T.file[currentLang];
                            document.getElementById('base64Input').placeholder = T.blob[currentLang];
                            document.getElementById('btnOpen').textContent = T.open[currentLang];
                            document.getElementById('btnNew').textContent = T.neu[currentLang];
                            document.getElementById('hEdit').textContent = T.hEdit[currentLang];
                            document.getElementById('btnAddProvider').textContent = T.addProv[currentLang];
                            document.getElementById('hSave').textContent = T.hSave[currentLang];
                            document.getElementById('btnEncrypt').textContent = T.enc[currentLang];
                            document.getElementById('btnDownload').textContent = T.dl[currentLang];
                            document.getElementById('btnExport').textContent = T.exp[currentLang];
                            document.querySelector('label[for="result"]').textContent = T.result[currentLang];
                            document.getElementById('foot').textContent = T.foot[currentLang];
                        }

                        function setLang(lang) {
                            currentLang = lang;
                            updateTexts();
                        }

                        function showError(msg) {
                            alert(T[msg][currentLang]);
                        }

                        function createProviderDiv(name) {
                            const div = document.createElement('div');
                            div.className = 'field-row';
                            div.innerHTML = '<input type="text" placeholder="' + T.newProv[currentLang] + '" value="' + (name || '') + '" class="prov-name">' +
                                            '<button class="del-btn">' + T.del[currentLang] + '</button>';
                            div.querySelector('.del-btn').addEventListener('click', () => div.remove());
                            return div;
                        }

                        function createFieldDiv(name, value) {
                            const div = document.createElement('div');
                            div.className = 'field-row';
                            div.innerHTML = '<input type="text" placeholder="' + T.newField[currentLang] + '" value="' + (name || '') + '" class="field-name">' +
                                            '<input type="text" placeholder="' + T.newValue[currentLang] + '" value="' + (value || '') + '" class="field-value">' +
                                            '<button class="del-btn">' + T.del[currentLang] + '</button>';
                            div.querySelector('.del-btn').addEventListener('click', () => div.remove());
                            return div;
                        }

                        document.getElementById('btnNew').addEventListener('click', () => {
                            const pass = document.getElementById('passphrase').value;
                            if (!pass) {
                                showError('needPass');
                                return;
                            }
                            vault = {
                                version: 1,
                                salt: Array.from(crypto.getRandomValues(new Uint8Array(16))).map(b => b.toString(16).padStart(2, '0')).join(''),
                                iterations: 100000,
                                cipher: 'aes-256-gcm',
                                nonce: Array.from(crypto.getRandomValues(new Uint8Array(12))).map(b => b.toString(16).padStart(2, '0')).join(''),
                                data: ''
                            };
                            document.getElementById('editSection').classList.remove('hidden');
                            document.getElementById('saveSection').classList.remove('hidden');
                            document.getElementById('providers').innerHTML = '';
                            document.getElementById('providers').appendChild(createProviderDiv(''));
                            document.getElementById('providers').appendChild(createProviderDiv(''));
                            document.getElementById('result').value = '';
                            showError('created');
                        });

                        document.getElementById('btnOpen').addEventListener('click', async () => {
                            const pass = document.getElementById('passphrase').value;
                            if (!pass) {
                                showError('needPass');
                                return;
                            }

                            let input = document.getElementById('base64Input').value.trim();
                            if (!input) {
                                const fileInput = document.getElementById('vaultFile').files[0];
                                if (!fileInput) {
                                    showError('noInput');
                                    return;
                                }
                                const reader = new FileReader();
                                input = await new Promise(resolve => {
                                    reader.onload = e => resolve(e.target.result);
                                    reader.readAsText(fileInput);
                                });
                            }

                            try {
                                const data = JSON.parse(atob(input));
                                if (data.version !== 1) throw new Error('Unsupported version');
                                const keyMaterial = await window.crypto.subtle.importKey(
                                    'raw',
                                    new TextEncoder().encode(pass),
                                    { name: 'PBKDF2' },
                                    false,
                                    ['deriveKey']
                                );
                                const key = await window.crypto.subtle.deriveKey(
                                    {
                                        name: 'PBKDF2',
                                        salt: Uint8Array.from(data.salt.match(/.{1,2}/g).map(x => parseInt(x, 16))),
                                        iterations: data.iterations,
                                        hash: 'SHA-256'
                                    },
                                    keyMaterial,
                                    { name: 'AES-GCM', length: 256 },
                                    false,
                                    ['decrypt']
                                );
                                const decrypted = await window.crypto.subtle.decrypt(
                                    { name: 'AES-GCM', iv: Uint8Array.from(data.nonce.match(/.{1,2}/g).map(x => parseInt(x, 16))) },
                                    key,
                                    Uint8Array.from(atob(data.data), c => c.charCodeAt(0))
                                );
                                const json = JSON.parse(new TextDecoder().decode(decrypted));
                                vault = data;
                                vault.decrypted = json;
                                document.getElementById('editSection').classList.remove('hidden');
                                document.getElementById('saveSection').classList.remove('hidden');
                                const provContainer = document.getElementById('providers');
                                provContainer.innerHTML = '';
                                (json.providers || []).forEach(p => {
                                    const div = createProviderDiv(p.name);
                                    provContainer.appendChild(div);
                                    (p.fields || []).forEach(f => {
                                        const fieldDiv = createFieldDiv(f.name, f.value);
                                        div.appendChild(fieldDiv);
                                    });
                                    const addFieldBtn = document.createElement('button');
                                    addFieldBtn.textContent = T.addField[currentLang];
                                    addFieldBtn.style.marginLeft = '10px';
                                    addFieldBtn.onclick = () => {
                                        const newField = createFieldDiv('', '');
                                        div.insertBefore(newField, addFieldBtn);
                                    };
                                    div.appendChild(addFieldBtn);
                                });
                                const addProvBtn = document.createElement('button');
                                addProvBtn.textContent = T.addProv[currentLang];
                                addProvBtn.style.marginTop = '10px';
                                addProvBtn.onclick = () => {
                                    const newProv = createProviderDiv('');
                                    provContainer.appendChild(newProv);
                                    newProv.appendChild(createFieldDiv('', ''));
                                    const addFieldBtn = document.createElement('button');
                                    addFieldBtn.textContent = T.addField[currentLang];
                                    addFieldBtn.style.marginLeft = '10px';
                                    addFieldBtn.onclick = () => {
                                        const newField = createFieldDiv('', '');
                                        newProv.insertBefore(newField, addFieldBtn);
                                    };
                                    newProv.appendChild(addFieldBtn);
                                };
                                provContainer.appendChild(addProvBtn);
                                showError('opened');
                            } catch (e) {
                                showError('bad');
                            }
                        });

                        document.getElementById('btnAddProvider').addEventListener('click', () => {
                            const prov = createProviderDiv('');
                            document.getElementById('providers').appendChild(prov);
                            prov.appendChild(createFieldDiv('', ''));
                            const addFieldBtn = document.createElement('button');
                            addFieldBtn.textContent = T.addField[currentLang];
                            addFieldBtn.style.marginLeft = '10px';
                            addFieldBtn.onclick = () => {
                                const newField = createFieldDiv('', '');
                                prov.insertBefore(newField, addFieldBtn);
                            };
                            prov.appendChild(addFieldBtn);
                        });

                        document.getElementById('btnEncrypt').addEventListener('click', async () => {
                            const pass = document.getElementById('passphrase').value;
                            if (!pass) {
                                showError('needPass');
                                return;
                            }
                            if (!vault) {
                                showError('needOpen');
                                return;
                            }

                            const providers = [];
                            document.querySelectorAll('#providers > div.field-row').forEach(provDiv => {
                                const name = provDiv.querySelector('.prov-name').value;
                                const fields = [];
                                provDiv.querySelectorAll('.field-row > .field-name').forEach(input => {
                                    if (input.value) {
                                        fields.push({
                                            name: input.value,
                                            value: input.nextElementSibling.value
                                        });
                                    }
                                });
                                providers.push({ name, fields });
                            });

                            const dataToEncrypt = JSON.stringify({ providers });
                            const encoder = new TextEncoder();
                            const encrypted = await window.crypto.subtle.encrypt(
                                { name: 'AES-GCM', iv: Uint8Array.from(vault.nonce.match(/.{1,2}/g).map(x => parseInt(x, 16))) },
                                await window.crypto.subtle.importKey(
                                    'raw',
                                    encoder.encode(pass),
                                    { name: 'PBKDF2' },
                                    false,
                                    ['deriveKey']
                                ),
                                encoder.encode(dataToEncrypt)
                            );
                            const encryptedBytes = new Uint8Array(encrypted);
                            vault.data = btoa(String.fromCharCode(...Array.from(encryptedBytes)));

                            document.getElementById('result').value = btoa(JSON.stringify(vault));
                            showError('encrypted');
                        });

                        document.getElementById('btnDownload').addEventListener('click', () => {
                            const blob = new Blob([document.getElementById('result').value], { type: 'text/plain' });
                            const a = document.createElement('a');
                            a.href = URL.createObjectURL(blob);
                            a.download = 'vault.svpb';
                            a.click();
                        });

                        document.getElementById('btnExport').addEventListener('click', () => {
                            const providers = [];
                            document.querySelectorAll('#providers > div.field-row').forEach(provDiv => {
                                const name = provDiv.querySelector('.prov-name').value;
                                const fields = [];
                                provDiv.querySelectorAll('.field-row > .field-name').forEach(input => {
                                    if (input.value) {
                                        fields.push({
                                            name: input.value,
                                            value: input.nextElementSibling.value
                                        });
                                    }
                                });
                                providers.push({ name, fields });
                            });
                            document.getElementById('result').value = JSON.stringify({ providers }, null, 2);
                        });

                        // Initialize language
                        setLang('de');
                    </script>
                </body>
                </html>
                """;

        try {
            Files.writeString(Paths.get(outputPath), htmlContent);
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der Datei: " + e.getMessage());
            System.exit(1);
        }
    }
}
