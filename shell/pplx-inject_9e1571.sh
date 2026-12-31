#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "f94558350778d112cbf45ec045c0522fcebf7fad325088f5efae23107effccf8", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "shell"}
# pplx-inject.mjs — portiert nach shell
# Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
# Erzeugt: 2026-12-31 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Inject a perplexity.ai web session (the __Secure-next-auth.session-token
# cookie exported from a local browser) into the codespace vault, so the
# extension daemon authenticates as Pro without a browser/Cloudflare login.
#
# Usage: PERPLEXITY_VAULT_PASSPHRASE=... PPLX_DIST=<dist> pplx-inject.sh <cookies-file>
# (normally invoked by pplx-refresh.sh, which resolves passphrase + dist)
#
# Input file may be: a bare JWT token, a raw "Cookie:" header string, or a
# JSON array (Cookie-Editor / Playwright export).

PROFILE="${PERPLEXITY_PROFILE:-codespace}"
EMAIL="${PPLX_EMAIL:-KarimKiki@gmx.de}"
COOKIE_FILE="${1:-}"

if [[ -z "$COOKIE_FILE" ]]; then
  echo "usage: $0 <cookies-file>" >&2
  exit 1
fi

# --- locate the perplexity-user-mcp dist and its Vault / profile chunks ---
DIST="${PPLX_DIST:-}"
if [[ -z "$DIST" || ! -d "$DIST" ]]; then
  DIST=$(find "$HOME/.npm/_npx" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1 || true)
fi
if [[ -z "$DIST" || ! -d "$DIST" ]]; then
  echo "cannot locate perplexity-user-mcp/dist (set PPLX_DIST)" >&2
  exit 1
fi

# Resolve chunks by following the package's own imports in a stable entry file.
# esbuild minifies class/function names, so we trust the runner's import map.
chunk_for() {
  local symbol="$1"
  local entries=("manual-login-runner.mjs" "login-runner.mjs" "cli.mjs")
  local entry src re names chunk_path
  for entry in "${entries[@]}"; do
    src="${DIST}/${entry}"
    [[ -f "$src" ]] || continue
    # Extract import statements: import { ... } from "./chunk-XXX.mjs"
    while IFS= read -r line; do
      if [[ "$line" =~ import[[:space:]]*\{([^}]*)\}[[:space:]]*from[[:space:]]*\"(\./chunk-[^\"]+\.mjs)\" ]]; then
        names="${BASH_REMATCH[1]}"
        chunk_path="${BASH_REMATCH[2]}"
        # Split names by comma, handle 'as' aliases
        IFS=',' read -ra name_arr <<< "$names"
        for n in "${name_arr[@]}"; do
          n=$(echo "$n" | sed -E 's/^\s+|\s+$//g' | sed -E 's/\s+as\s+.*//')
          if [[ "$n" == "$symbol" ]]; then
            echo "${DIST}/${chunk_path#./}"
            return 0
          fi
        done
      fi
    done < "$src"
  done
  return 1
}

VAULT_CHUNK=$(chunk_for "Vault") || true
PROF_CHUNK=$(chunk_for "getProfilePaths") || true

if [[ -z "$VAULT_CHUNK" || -z "$PROF_CHUNK" || ! -f "$VAULT_CHUNK" || ! -f "$PROF_CHUNK" ]]; then
  echo "could not locate Vault/profile chunks in dist" >&2
  exit 1
fi

# --- parse the cookie input (token / header / JSON) ---
text=$(cat "$COOKIE_FILE")
text=$(echo "$text" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')

# We'll use jq to parse and normalize cookies, then pass to Node for vault ops.
# Build a JSON array of normalized cookies.
cookies_json=$(node -e '
const fs = require("fs");
const text = fs.readFileSync(0, "utf8").trim();
let raw;
if (text.startsWith("[") || text.startsWith("{")) {
  raw = JSON.parse(text);
  if (!Array.isArray(raw) && Array.isArray(raw.cookies)) raw = raw.cookies;
  if (!Array.isArray(raw)) { console.error("expected a JSON array of cookies"); process.exit(1); }
} else if (text.startsWith("eyJ") && !text.includes("=") && !text.includes(";")) {
  raw = [{ name: "__Secure-next-auth.session-token", value: text }];
} else {
  raw = text.split(/;\s*/).map(kv => {
    const i = kv.indexOf("=");
    return i < 0 ? null : { name: kv.slice(0, i).trim(), value: kv.slice(i + 1).trim() };
  }).filter(Boolean);
}
function normSameSite(s) {
  const v = String(s ?? "").toLowerCase();
  if (v === "no_restriction" || v === "none") return "None";
  if (v === "strict") return "Strict";
  return "Lax";
}
const cookies = raw
  .filter(c => c && c.name && c.value)
  .filter(c => String(c.domain ?? "").includes("perplexity.ai") || !c.domain)
  .map(c => {
    const domain = c.domain && String(c.domain).includes("perplexity") ? c.domain : ".perplexity.ai";
    let expires = c.expires ?? c.expirationDate ?? -1;
    expires = typeof expires === "number" ? Math.floor(expires) : -1;
    return { name: c.name, value: c.value, domain, path: c.path || "/", expires,
      httpOnly: !!c.httpOnly, secure: c.secure !== false, sameSite: normSameSite(c.sameSite) };
  });
console.log(JSON.stringify(cookies));
' <<< "$text")

# Check if node succeeded
if [[ $? -ne 0 ]]; then
  exit 1
fi

# Log parsed cookies
names=$(echo "$cookies_json" | jq -r '.[].name' | paste -sd, -)
count=$(echo "$cookies_json" | jq 'length')
echo "Parsed $count perplexity.ai cookies: $names"

# Warn if session token missing
if ! echo "$cookies_json" | jq -e 'any(.name | startswith("__Secure-next-auth.session-token"))' >/dev/null; then
  echo "WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate." >&2
fi

# --- Use Node to perform vault operations (imports ES modules) ---
node -e '
const fs = require("fs");
const path = require("path");

// Load the chunks dynamically
const vaultChunk = process.argv[1];
const profChunk = process.argv[2];
const profile = process.argv[3];
const email = process.argv[4];
const cookies = JSON.parse(process.argv[5]);

async function main() {
  const { Vault } = await import(vaultChunk);
  const { getProfilePaths, recordLoginSuccess } = await import(profChunk);

  const paths = getProfilePaths(profile);
  if (!fs.existsSync(paths.dir)) fs.mkdirSync(paths.dir, { recursive: true });

  const vault = new Vault();
  await vault.set(profile, "cookies", JSON.stringify(cookies));
  await vault.set(profile, "email", email);

  if (!fs.existsSync(paths.modelsCache)) {
    fs.writeFileSync(paths.modelsCache, JSON.stringify({ models: {} }, null, 2));
  }
  recordLoginSuccess(profile, { tier: "pro", loginMode: "manual", lastLogin: new Date().toISOString() });
  fs.writeFileSync(paths.reinit, String(Date.now()));
  console.log(`OK: injected ${cookies.length} cookie(s) into vault profile '${profile}'.`);
}

main().catch(err => { console.error(err); process.exit(1); });
' "$VAULT_CHUNK" "$PROF_CHUNK" "$PROFILE" "$EMAIL" "$cookies_json"
