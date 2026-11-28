#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "8a08abd932771537c39e2ac4a8e520f53011d32a6a970baeb98ce80690693807", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "shell"}
# sync-local.ps1 — portiert nach shell
# Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# SYNOPSIS
#   Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.

# DESCRIPTION
#   Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
#   der Diff, was nötig ist:
#     - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
#     - package.json / package-lock.json  -> Frontend-Container neu starten
#                                            (Entrypoint installiert Dependencies nur
#                                            bei geändertem Lockfile-Hash nach)
#     - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
#     - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
#   Es wird nie „blind" der ganze Branch neu gebaut.

# EXAMPLE
#   ./scripts/sync-local.sh                # Dauerbetrieb, 20-s-Intervall
#   ./scripts/sync-local.sh --once        # genau ein Sync-Durchlauf
#   ./scripts/sync-local.sh --branch main # anderen Branch verfolgen

Branch="claude/onboarding-persistent-sandbox-vjfmcx"
IntervalSeconds=20
ComposeFile="docker-compose.dev.yml"
Once=false

# Parameter parsing
while [[ $# -gt 0 ]]; do
  case $1 in
    --branch)
      Branch="$2"
      shift 2
      ;;
    --interval)
      IntervalSeconds="$2"
      shift 2
      ;;
    --compose-file)
      ComposeFile="$2"
      shift 2
      ;;
    --once)
      Once=true
      shift
      ;;
    *)
      echo "Unbekannter Parameter: $1"
      exit 1
      ;;
  esac
done

repo_root=$(dirname "$(dirname "${BASH_SOURCE[0]}")")
cd "$repo_root"

log() {
  echo "[$(date +%H:%M:%S)] $1"
}

invoke_compose() {
  docker compose -f "$ComposeFile" "$@" || log "WARNUNG: docker compose $* fehlgeschlagen (Exit $?)"
}

# Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
current=$(git rev-parse --abbrev-ref HEAD)
if [[ "$current" != "$Branch" ]]; then
  log "Wechsle von '$current' auf '$Branch' …"
  git fetch origin "$Branch"
  git switch "$Branch" 2>/dev/null || git switch -c "$Branch" --track "origin/$Branch"
  if ! git rev-parse --verify "$Branch" >/dev/null 2>&1; then
    echo "Branch '$Branch' konnte nicht ausgecheckt werden."
    exit 1
  fi
fi

log "Sync aktiv: origin/$Branch -> $repo_root (Intervall ${IntervalSeconds}s, Compose: $ComposeFile)"

while true; do
  if ! git fetch origin "$Branch" --quiet; then
    log "Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in ${IntervalSeconds}s"
  else
    local=$(git rev-parse HEAD)
    remote=$(git rev-parse "origin/$Branch")

    if [[ "$local" != "$remote" ]]; then
      if ! git merge-base --is-ancestor "$local" "$remote"; then
        log "ACHTUNG: Lokaler Stand ist von origin/$Branch abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen."
      else
        changed=$(git diff --name-only "$local".."$remote")
        git merge --ff-only "$remote" --quiet
        log "Aktualisiert ${local:0:7} -> ${remote:0:7} ($(echo "$changed" | wc -l | xargs) Datei(en))"

        frontend_deps=""
        backend_image=""
        compose_changed=""

        while IFS= read -r file; do
          if [[ "$file" == "package.json" ]] || [[ "$file" == "package-lock.json" ]]; then
            frontend_deps="true"
          fi
          if [[ "$file" =~ ^backend/(Dockerfile|requirements.*\.txt)$ ]]; then
            backend_image="true"
          fi
          if [[ "$file" == "$ComposeFile" ]]; then
            compose_changed="true"
          fi
        done <<< "$changed"

        if [[ -n "${compose_changed:-}" ]]; then
          log "Compose-Datei geändert — erzeuge Dev-Stack neu …"
          invoke_compose up -d
        fi
        if [[ -n "${backend_image:-}" ]]; then
          log "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …"
          invoke_compose up -d --build backend
        fi
        if [[ -n "${frontend_deps:-}" ]]; then
          log "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …"
          invoke_compose restart frontend
        fi
        if [[ -z "${compose_changed:-}${backend_image:-}${frontend_deps:-}" ]]; then
          log "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig."
        fi
      fi
    fi
  fi

  if [[ "$Once" == true ]]; then
    break
  fi
  sleep "$IntervalSeconds"
done
