<?php
// abstraction-provenance: {"artifact_sha256": "4ca2cb87ce7399193d17ab2aa3def5f1fa12a2dbb24f7aeff77d3adadca1ee07", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "php"}
// tiktok-common.js — portiert nach php
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py
declare(strict_types=1);

// Die grundlegende Normalisierung, das Laden, die Selektor-, URL- und
// Ergebnis-Konventionen des Basis-Skills wiederverwenden, damit beide
// Extraktoren identische Eingaben konsistent klassifizieren.
require_once __DIR__ . '/../../tiktok-live/scripts/tiktok-common.php';
