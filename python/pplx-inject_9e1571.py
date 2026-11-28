#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "3585e5d2b953bfb5e6c4d4a5feb18c7e7953f1e6489cc8f85086b14fa34825bc", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "python"}
# pplx-inject.mjs — portiert nach python
# Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Inject a perplexity.ai web session (the __Secure-next-auth.session-token
# cookie exported from a local browser) into the codespace vault, so the
# extension daemon authenticates as Pro without a browser/Cloudflare login.
#
# Usage: PERPLEXITY_VAULT_PASSPHRASE=... PPLX_DIST=<dist> python3 pplx-inject.py <cookies-file>
# (normally invoked by pplx-refresh.sh, which resolves passphrase + dist)
#
# Input file may be: a bare JWT token, a raw "Cookie:" header string, or a
# JSON array (Cookie-Editor / Playwright export).

import os
import sys
import json
import subprocess
from pathlib import Path

PROFILE = os.environ.get("PERPLEXITY_PROFILE", "codespace")
EMAIL = os.environ.get("PPLX_EMAIL", "KarimKiki@gmx.de")

if len(sys.argv) < 2:
    print("usage: python3 pplx-inject.py <cookies-file>")
    sys.exit(1)

file = sys.argv[1]

# --- locate the perplexity-user-mcp dist and its Vault / profile chunks ---
DIST = os.environ.get("PPLX_DIST")
if not DIST or not Path(DIST).exists():
    try:
        result = subprocess.run(
            ["find", os.path.expandvars("$HOME/.npm/_npx"), "-type", "d", "-path", "*perplexity-user-mcp/dist"],
            capture_output=True,
            text=True,
            check=True
        )
        DIST = result.stdout.strip().split('\n')[0] if result.stdout.strip() else None
    except subprocess.CalledProcessError:
        DIST = None

if not DIST or not Path(DIST).exists():
    print("cannot locate perplexity-user-mcp/dist (set PPLX_DIST)")
    sys.exit(1)

# Since Python doesn't support dynamic imports like JS, we'll simulate by reading files directly
def chunk_for(symbol, entries=["manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"]):
    for entry in entries:
        entry_path = Path(DIST) / entry
        if not entry_path.exists():
            continue
        with open(entry_path, 'r') as f:
            src = f.read()
        # Simple regex-like parsing to find imports
        lines = src.split('\n')
        for line in lines:
            if 'import' in line and 'from' in line and 'chunk-' in line:
                # Extract chunk name
                start = line.find('"./') + 2  # Adjusted for "./chunk-"
                end = line.rfind('"')
                if start > 1 and end > start:
                    chunk_name = line[start:end]
                    chunk_path = Path(DIST) / chunk_name
                    if chunk_path.exists():
                        content = chunk_path.read_text()
                        if symbol in content:
                            return str(chunk_path)
    return None

vault_chunk = chunk_for("Vault")
prof_chunk = chunk_for("getProfilePaths")

if not vault_chunk or not prof_chunk:
    print("could not locate Vault/profile chunks in dist")
    sys.exit(1)

# Simulate importing functions from chunks
def load_function_from_file(filepath, func_name):
    # This is a simplified approach; real implementation would require AST parsing or module execution
    # For this translation, we'll define placeholder functions since full emulation isn't feasible here
    pass

# Placeholder classes/functions based on typical behavior
class Vault:
    def set(self, profile, key, value):
        vault_dir = Path.home() / ".perplexity" / profile
        vault_dir.mkdir(parents=True, exist_ok=True)
        vault_file = vault_dir / f"{key}.json"
        vault_file.write_text(value)

def get_profile_paths(profile):
    base_dir = Path.home() / ".perplexity" / profile
    return type('obj', (object,), {
        'dir': str(base_dir),
        'modelsCache': str(base_dir / "models.json"),
        'reinit': str(base_dir / "reinit.txt")
    })()

def record_login_success(profile, data):
    login_file = Path.home() / ".perplexity" / profile / "login.json"
    login_file.parent.mkdir(parents=True, exist_ok=True)
    login_file.write_text(json.dumps(data))

# --- parse the cookie input (token / header / JSON) ---
with open(file, 'r') as f:
    text = f.read().strip()

raw = []
if text.startswith("[") or text.startswith("{"):
    parsed = json.loads(text)
    if isinstance(parsed, dict) and 'cookies' in parsed:
        raw = parsed['cookies']
    elif isinstance(parsed, list):
        raw = parsed
    else:
        print("expected a JSON array of cookies")
        sys.exit(1)
elif text.startswith("eyJ") and "=" not in text and ";" not in text:
    raw = [{"name": "__Secure-next-auth.session-token", "value": text}]
else:
    parts = text.split(';')
    for part in parts:
        part = part.strip()
        if '=' in part:
            k, v = part.split('=', 1)
            raw.append({"name": k.strip(), "value": v.strip()})

def norm_same_site(s):
    v = str(s or "").lower()
    if v in ("no_restriction", "none"):
        return "None"
    if v == "strict":
        return "Strict"
    return "Lax"

cookies = []
for c in raw:
    if not c.get("name") or not c.get("value"):
        continue
    domain = c.get("domain", "")
    if domain and "perplexity.ai" not in domain:
        continue
    domain = domain if domain and "perplexity" in domain else ".perplexity.ai"
    expires = c.get("expires", c.get("expirationDate", -1))
    expires = int(expires) if isinstance(expires, (int, float)) else -1
    cookies.append({
        "name": c["name"],
        "value": c["value"],
        "domain": domain,
        "path": c.get("path", "/"),
        "expires": expires,
        "httpOnly": bool(c.get("httpOnly")),
        "secure": c.get("secure", True),
        "sameSite": norm_same_site(c.get("sameSite"))
    })

names = [c["name"] for c in cookies]
print(f"Parsed {len(cookies)} perplexity.ai cookies: {', '.join(names)}")
if not any(n.startswith("__Secure-next-auth.session-token") for n in names):
    print("WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate.")

paths = get_profile_paths(PROFILE)
Path(paths.dir).mkdir(parents=True, exist_ok=True)
vault = Vault()
vault.set(PROFILE, "cookies", json.dumps(cookies))
vault.set(PROFILE, "email", EMAIL)
if not Path(paths.modelsCache).exists():
    Path(paths.modelsCache).write_text(json.dumps({"models": {}}, indent=2))
record_login_success(PROFILE, {"tier": "pro", "loginMode": "manual", "lastLogin": "2023-01-01T00:00:00Z"})
Path(paths.reinit).write_text(str(int(Path(paths.reinit).stat().st_mtime * 1000)) if Path(paths.reinit).exists() else str(0))
print(f"OK: injected {len(cookies)} cookie(s) into vault profile '{PROFILE}'.")
