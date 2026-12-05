// abstraction-provenance: {"artifact_sha256": "dd84e7451ab2b42322cfb68e1f803c467e0f2a66bb296befc59971fbc2614222", "source_sha256": "41257c048c520d4f1354e47ac55ad23010252de86752baf1ad7c5162c89f0e52", "target_language": "java"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164_dce21e.cpp — portiert nach java
// Quelle: cpp, Projects@abstractions:cpp/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164_dce21e.cpp
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

// abstraction-provenance: {"artifact_sha256": "9ee973ada4f7c7c0135aa02adc5b2408d43456c0bcce3949133813875b732b69", "source_sha256": "dce21ef194debd59f0cba9856b4418ce5dd43c99b0a5bde2384fa24d9801d7be", "target_language": "cpp"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.c — portiert nach cpp
// Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164.c
// Erzeugt: 2026-12-04 durch ABSTRACTIONS_MANAGER.py

// abstraction-provenance: {"artifact_sha256": "10bc7e5cc60117a661f86aea49620c145a0e31d31aea662f9902d4adaaee8940", "source_sha256": "6291642fa3035b3d74b397123e7fc690f15704c934b6e8dc5b0fb718db7ed22a", "target_language": "c"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf.sh — portiert nach C++
// Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf.sh
// Erzeugt: 2026-11-29 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.file.*;

public final class SecretVaultPublic {

    public static final String HTML_CONTENT =
        "<!DOCTYPE html>\n" +
        "<script type=\"application/json\" id=\"cowork-artifact-meta\">\n" +
        "{\n" +
        "  \"name\": \"Secret Vault Public\",\n" +
        "  \"schemaVersion\": 1,\n" +
        "  \"description\": \"Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.\",\n" +
        "  \"mcpTools\": [],\n" +
        "  \"mcpServerNames\": []\n" +
        "}\n" +
        "</script>\n" +
        "<html lang=\"de\">\n" +
        "<head>\n" +
        "<meta charset=\"utf-8\">\n" +
        "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n" +
        "<title>Secret-Vault Public</title>\n" +
        "<style>\n" +
        ":root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}\n" +
        "*{box-sizing:border-box;}\n" +
        "body{margin:0;font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}\n" +
        ".wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}\n" +
        ".brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}\n" +
        ".mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}\n" +
        ".mark:after{content:\"\";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}\n" +
        "h1{font-size:21px;margin:0 0 0;font-weight:700;}\n" +
        ".sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}\n" +
        ".card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}\n" +
        ".card h2{font-size:14px;margin:0 0 10px;}\n" +
        "label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}\n" +
        "input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}\n" +
        "textarea{min-height:90px;white-space:pre;overflow:auto;}\n" +
        ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}\n" +
        ".btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}\n" +
        ".btn:hover{transform:translateY(-1px);}\n" +
        ".btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}\n" +
        ".btn.sm{padding:5px 9px;font-size:12px;}\n" +
        ".msg{font-size:12px;margin-left:6px;}\n" +
        ".msg.ok{color:var(--ok);} .msg.err{color:var(--err);}\n" +
        ".prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}\n" +
        ".prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}\n" +
        ".kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}\n" +
        ".kv input{font-size:12px;padding:5px 7px;}\n" +
        ".kv .k{color:var(--muted);font-weight:600;}\n" +
        ".muted{color:var(--faint);font-size:13px;}\n" +
        ".hide{display:none;}\n" +
        ".foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}\n" +
        "a{color:var(--accent);}\n" +
        "</style>\n" +
        "</head>\n" +
        "<body>\n" +
        "<div class=\"wrap\">\n" +
        "  <div class=\"brand\"><div class=\"mark\"></div><h1 id=\"title\">Secret-Vault Public</h1></div>\n" +
        "  <div class=\"sub\" id=\"sub\">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>\n" +
        "\n" +
        "  <div class=\"card\">\n" +
        "    <h2 id=\"h-open\">Öffnen oder neu</h2>\n" +
        "    <label class=\"lab\" id=\"l-pass\">Passphrase</label>\n" +
        "    <input id=\"pass\" type=\"password\" placeholder=\"Passphrase…\">\n" +
        "    <label class=\"lab\" id=\"l-file\">Vault laden (Datei oder Base64 einfügen)</label>\n" +
        "    <input id=\"file\" type=\"file\" accept=\".svpb,.txt,.vault,.b64\">\n" +
        "    <textarea id=\"blob\" placeholder=\"…oder Base64 hier einfügen\"></textarea>\n" +
        "    <div class=\"row\" style=\"margin-top:10px\">\n" +
        "      <button class=\"btn primary\" id=\"openBtn\">Öffnen / Entschlüsseln</button>\n" +
        "      <button class=\"btn\" id=\"newBtn\">Neuer leerer Vault</button>\n" +
        "      <span class=\"msg\" id=\"openMsg\"></span>\n" +
        "    </div>\n" +
        "  </div>\n" +
        "\n" +
        "  <div class=\"card hide\" id=\"editor\">\n" +
        "    <h2 id=\"h-edit\">Inhalt</h2>\n" +
        "    <div id=\"provs\"></div>\n" +
        "    <div class=\"row\" style=\"margin-top:8px\">\n" +
        "      <input id=\"newProv\" placeholder=\"Neuer Anbieter (Name)\" style=\"max-width:280px\">\n" +
        "      <button class=\"btn sm\" id=\"addProvBtn\">+ Anbieter</button>\n" +
        "    </div>\n" +
        "  </div>\n" +
        "\n" +
        "  <div class=\"card hide\" id=\"out\">\n" +
        "    <h2 id=\"h-save\">Speichern / Export</h2>\n" +
        "    <div";
}
