#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "596824a21800f8940e32fd6f45b07b86cf49cb677447f9a304c1d23bf83731b1", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "powershell"}
# tiktok-check-profile.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

<#
Enhanced TikTok LIVE status checker.

Verwendet exakte Account-Selektoren und die direkte /@username/live-Seite,
um live, restricted, offline, dependency_missing, technical_error oder
overloaded zurueckzugeben. Ein zugaenglicher LIVE-Stream erfordert eine
erfolgreiche, erlaubte TikTok-CDN-FLV-Antwort; irrelevante LIVE-Labels
in der Seitenleiste zaehlen niemals.

Browser-Ressourcen werden auf jedem Beendigungspfad geschlossen.
#>

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
// Hilfsfunk
