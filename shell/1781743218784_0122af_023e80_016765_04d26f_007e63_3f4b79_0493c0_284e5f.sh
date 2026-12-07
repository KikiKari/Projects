#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "37aa037aace764186cb4bc412c57046672166b9ca6cc6acc4bdc8d83566a8c1f", "source_sha256": "284e5f2f38202ef94d3084af492fb72ccc5e6df44d927a7a9180dd4e9130781e", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl — portiert nach shell
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_0493c0.tcl
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# abstraction-provenance: {"artifact_sha256": "96d8849e4acbfacccf9cff8f00c52b13d8a3d7db60b9a58c9f9b7541dd3c6f4f", "source_sha256": "0493c0ae09e691fa05a0319314a729d31785bc32545318ec12fe5395884b65eb", "target_language": "bash"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp — portiert nach bash
# Quelle: cpp, Projects@abstractions:cpp/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

readonly VAULT_FORMAT="SVPB1"
readonly TMPDIR_VAULT="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_VAULT"' EXIT

declare -A VAULT_PROVIDERS=()
declare -A VAULT_META=()
declare -g VAULT_LOADED=0

# esc — HTML-Sonderzeichen maskieren (aequivalent zu esc() im Original)
esc() {
  local s="${1:-}"
  s="${s//&/&amp;}"
  s="${s//</&lt;}"
  s="${s//>/&gt;}"
  s="${s//\"/&quot;}"
  printf '%s' "$s"
}

# tr — Uebersetzungen (minimaler Ersatz fuer tr() im Original)
tr_() {
  case "$1" in
    del)       echo "Löschen" ;;
    newField)  echo "Neues Feld" ;;
    newValue)  echo "Neuer Wert" ;;
    addField)  echo "Feld hinzufügen" ;;
    needPass)  echo "Passwort erforderlich" ;;
    noInput)   echo "Keine Eingabedaten" ;;
    opened)    echo "Vault geöffnet" ;;
    bad)       echo "Entschlüsselung fehlgeschlagen" ;;
    created)   echo "Vault erstellt" ;;
    needOpen)  echo "Zuerst Vault öffnen oder erstellen" ;;
    encrypted) echo "Verschlüsselt" ;;
    *)         echo "$1" ;;
  esac
}

# decryptB64 — Base64-Daten mit Passwort entschluesseln (AES-256-CBC via openssl)
decryptB64() {
  local input="$1" password="$2"
  printf '%s' "$input" | base64 -d 2>/dev/null | openssl enc -aes-256-cbc -d -pbkdf2 -pass pass:"$password" 2>/dev/null
}

# encryptObj — Daten mit Passwort verschluesseln und Base64-kodieren
encryptObj() {
  local password="$1"
  openssl enc -aes-256-cbc -pbkdf2 -pass pass:"$password" 2>/dev/null | base64
}

# serializeVault — Vault-Datenstruktur in transportables Format bringen
serializeVault() {
  printf 'META\n'
  local key
  for key in "${!VAULT_META[@]}"; do
    printf 'M\t%s\t%s\n' "$(esc "$key")" "$(esc "${VAULT_META[$key]}")"
  done
  printf 'PROVIDERS\n'
  local provider field
  for provider in "${!VAULT_PROVIDERS[@]}"; do
    printf 'P\t%s\n' "$(esc "$provider")"
    local -a fields=()
    IFS=$'\v' read -r -a fields <<< "${VAULT_PROVIDERS[$provider]}"
    local i
    for ((i=0; i<${#fields[@]}; i+=2)); do
      printf 'F\t%s\t%s\n' "$(esc "${fields[$i]}")" "$(esc "${fields[$((i+1))]}")"
    done
  done
  printf 'END\n'
}

# deserializeVault — Vault aus serialisiertem Format einlesen
deserializeVault() {
  local content="$1"
  local section="" provider=""
  VAULT_PROVIDERS=()
  VAULT_META=()
  local line key value
  while IFS= read -r line; do
    case "$line" in
      META)      section="meta" ;;
      PROVIDERS) section="providers" ;;
      END)       section="" ;;
      M*)        IFS=$'\t' read -r _ key value <<< "$line"
                 VAULT_META["$(printf '%b' "${key//&amp;/\\&}")"]="$(printf '%b' "${value//&amp;/\\&}")" ;;
      P*)        IFS=$'\t' read -r _ provider <<< "$line"
                 VAULT_PROVIDERS["$(printf '%b' "${provider//&amp;/\\&}")"]="" ;;
      F*)        IFS=$'\t' read -r _ key value <<< "$line"
                 local decoded_key decoded_val
                 decoded_key=$(printf '%b' "${key//&amp;/\\&}")
                 decoded_val=$(printf '%b' "${value//&amp;/\\&}")
                 VAULT_PROVIDERS["$provider"]+="${decoded_key}"$'\v'"${decoded_val}"$'\v' ;;
    esac
  done <<< "$content"
}

# renderEditor — Vault-Inhalt anzeigen (aequivalent zu renderEditor() im Original)
renderEditor() {
  echo "════════════════════════════════════════════════════"
  echo "  VAULT EDITOR ($(esc "${VAULT_META[format]:-unknown}"))"
  echo "══════════════════════════════════════════════════"
  if [[ ${#VAULT_META[@]} -gt 0 ]]; then
    echo "  [META]"
    local key
    for key in "${!VAULT_META[@]}"; do
      printf '    %s: %s\n' "$(esc "$key")" "$(esc "${VAULT_META[$key]}")"
    done
  fi
  echo "  ────────────────────────────────────────────────────"
  local provider
  for provider in "${!VAULT_PROVIDERS[@]}"; do
    printf '  [PROVIDER] %s\n' "$(esc "$provider")"
    local -a fields=()
    IFS=$'\v' read -r -a fields <<< "${VAULT_PROVIDERS[$provider]}"
    local i
    for ((i=0; i<${#fields[@]}; i+=2)); do
      printf '    %s = %s\n' "$(esc "${fields[$i]}")" "$(esc "${fields[$((i+1))]}")"
    done
    echo "  ────────────────────────────────────────────────────"
  done
  if [[ ${#VAULT_PROVIDERS[@]} -eq 0 ]]; then
    echo "  (keine Provider vorhanden)"
  fi
  echo "════════════════════════════════════════════════════"
}

# msg — Ausgabehilfe fuer Statusmeldungen
msg() {
  local level="$1" text="$2"
  printf '[%s] %s\n' "$level" "$text"
}

# msgErr — Fehlermeldung
msgErr() { msg "FEHLER" "$1"; }
# msgOk — Erfolgsmeldung
msgOk() { msg "OK" "$1"; }

# vaultOpen — Vault aus Datei/Blob oeffnen
vaultOpen() {
  local blob="$1" password="$2"
  local m=""
  if [[ -z "$password" ]]; then m="$(tr_ needPass)"; msgErr "$m"; return 1; fi
  if [[ -z "${blob// /}" ]]; then m="$(tr_ noInput)"; msgErr "$m"; return 1; fi
  local decrypted
  if ! decrypted=$(decryptB64 "$blob" "$password"); then
    m="$(tr_ bad)"; msgErr "$m"; return 1
  fi
  deserializeVault "$decrypted"
  VAULT_LOADED=1
  renderEditor
  m="$(tr_ opened)"; msgOk "$m"
}

# vaultNew — Neues Vault erstellen
vaultNew() {
  local password="$1"
  local m=""
  if [[ -z "$password" ]]; then m="$(tr_ needPass)"; msgErr "$m"; return 1; fi
  VAULT_META=([created]="$(date +%Y-%m-%d)" [format]="$VAULT_FORMAT")
  VAULT_PROVIDERS=()
  VAULT_LOADED=1
  renderEditor
  m="$(tr_ created)"; msgOk "$m"
}

# vaultAddProvider — Provider hinzufuegen
vaultAddProvider() {
  local name="$1"
  if [[ $VAULT_LOADED -eq 0 ]]; then return 1; fi
  local trimmed="${name// /}"
  if [[ -n "$trimmed" ]]; then
    if [[ ! -v "VAULT_PROVIDERS[$trimmed]" ]]; then
      VAULT_PROVIDERS["$trimmed"]=""
    fi
    renderEditor
  fi
}

# vaultEncrypt — Vault verschluesseln und Base64 ausgeben
vaultEncrypt() {
  local password="$1"
  local m=""
  if [[ $VAULT_LOADED -eq 0 ]]; then m="$(tr_ needOpen)"; msgErr "$m"; return 1; fi
  if [[ -z "$password" ]]; then m="$(tr_ needPass)"; msgErr "$m"; return 1; fi
  local serialized encrypted
  serialized=$(serializeVault)
  printf '%s' "$serialized" | encryptObj "$password"
  echo ""
  m="$(tr_ encrypted)"; msgOk "$m"
}

# Hauptprogramm — CLI-Schnittstelle
main() {
  local cmd="${1:-}"
  shift || true
  case "$cmd" in
    open)
      local blob_file="${1:?Datei mit Base64-Daten angeben}" ; shift
      local password="${1:?Passwort angeben}" ; shift
      local blob
      blob=$(cat "$blob_file" | tr -d '[:space:]')
      vaultOpen "$blob" "$password"
      ;;
    new)
      local password="${1:?Passwort angeben}" ; shift
      vaultNew "$password"
      ;;
    add-provider)
      local name="${1:?Provider-Name angeben}" ; shift
      vaultAddProvider "$name"
      ;;
    encrypt)
      local password="${1:?Passwort angeben}" ; shift
      vaultEncrypt "$password"
      ;;
    render)
      if [[ $VAULT_LOADED -eq 0 ]]; then
        msgErr "$(tr_ needOpen)"
        exit 1
      fi
      renderEditor
      ;;
    *)
      echo "Verwendung: $0 {open <datei> <passwort> | new <passwort> | add-provider <name> | encrypt <passwort> | render}"
      echo ""
      echo "  open <datei> <passwort>    Vault aus Base64-Datei entschlüsseln"
      echo "  new <passwort>             Neues Vault erstellen"
      echo "  add-provider <name>        Provider hinzufügen"
      echo "  encrypt <passwort>         Vault verschlüsseln und Base64 ausgeben"
      echo "  render                     Vault-Inhalt anzeigen"
      exit 1
      ;;
  esac
}

main "$@"
