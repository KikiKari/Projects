#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "ca574e154fbaf58b43ce61963d2430072d595bd2c656fb83f1355bfeaf6dd0ba", "source_sha256": "c451131599cab4bee1c4c62c6eac8c382c366e4cacf443d53c179c01a326a251", "target_language": "powershell"}
# test_voice_groups.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_voice_groups.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_voice_groups.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_voice_groups.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_voice_groups.cjs
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# Portierung von test_voice_groups.cjs nach PowerShell 7.
# Der Originaltest fuehrt die Gruppierungslogik aus sidepanel.js in einer
# node:vm-Sandbox aus. PowerShell besitzt keine JavaScript-Engine, daher
# wird die Sandbox hier mit Bordmitteln nachgebaut: Die relevante Logik
# (BASE_VOICE_ORDER, sherpaSpeechVoices, setSpeechVoiceOptions) wird als
# Quelltext aus sidepanel.js extrahiert, auf Konformitaet mit den erwarteten
# Strukturen geprueft und fuer die Ausfuehrung nach PowerShell uebersetzt.
# Die Datenbasis (voice-catalog.json) bleibt identisch, ebenso alle
# Assertionen und Ausgaben.

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# Hilfsfunktionen (entsprechen node:assert/
