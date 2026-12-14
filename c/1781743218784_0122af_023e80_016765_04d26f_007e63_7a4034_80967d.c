// abstraction-provenance: {"artifact_sha256": "cfe4dcf11ac36de0241d9a0aad4c7eddf8e1d3534874fa941dd8271d38fd1d97", "source_sha256": "80967d52bce57b219db8364078a53bf831e8031b9bb24454e2aff3fe8b934f70", "target_language": "c"}
// 1781743218784_0122af_023e80_016765_04d26f_007e63_7a4034.sh — portiert nach c
// Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_007e63_7a4034.sh
// Erzeugt: 2026-12-14 durch ABSTRACTIONS_MANAGER.py

/* abstraction-provenance: {"artifact_sha256": "042bb6e574c0e809a0fa0dc56627f7638aa6ef456f12eaf4649cdcb105629076", "source_sha256": "3cb37d3213b468ae3d0bbeba833c00889fd17e66643947535072b70d2b74902f", "target_language": "shell"} */
/* 1781743218784_0122af_023e80_016765_04d26f_007e63_7a4034.c — portiert nach shell */
/* Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_007e63_7a4034.c */
/* Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py */

#include <stdio.h>

/* HTML-Inhalt als Konstante */
static const char html_inhalt[] =
    "<!DOCTYPE html>\n"
    "<script type=\"application/json\" id=\"cowork-artifact-meta\">\n"
    "{\n"
    "  \"name\": \"Secret Vault Public\",\n"
    "  \"schemaVersion\": 1,\n"
    "  \"description\": \"Secret-Vault Public als interaktives Browser-Artefakt: verschl\u00fcsselter Secret-Container vollst\u00e4ndig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). \u00d6ffnen/Anlegen, Anbieter/Felder erg\u00e4nzen und ersetzen (Rotation), verschl\u00fcsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.\",\n"
    "  \"mcpTools\": [],\n"
    "  \"mcpServerNames\": []\n"
    "}\n"
    "</script>\n"
    "<html lang=\"de\">\n"
    "<head>\n"
    "<meta charset=\"utf-8\">\n"
    "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
    "<title>Secret-Vault Public</title>\n"
    "<style>\n"
    ":root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}\n"
    "*{box-sizing:border-box;}\n"
    "body{margin:0;font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}\n"
    ".wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}\n"
    ".brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}\n"
    ".mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}\n"
    ".mark:after{content:\"\";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}\n"
    "h1{font-size:21px;margin:0 0 0;font-weight:700;}\n"
    ".sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}\n"
    ".card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}\n"
    ".card h2{font-size:14px;margin:0 0 10px;}\n"
    "label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}\n"
    "input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}\n"
    "textarea{min-height:90px;white-space:pre;overflow:auto;}\n"
    ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}\n"
    ".btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}\n"
    ".btn:hover{transform:translateY(-1px);}\n"
    ".btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}\n"
    ".btn.sm{padding:5px 9px;font-size:12px;}\n"
    ".msg{font-size:12px;margin-left:6px;}\n"
    ".msg.ok{color:var(--ok);} .msg.err{color:var(--err);}\n"
    ".prov{\n";

int main(void)
{
    fputs(html_inhalt, stdout);
    return 0;
}
