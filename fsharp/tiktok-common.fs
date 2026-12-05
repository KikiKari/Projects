// abstraction-provenance: {"artifact_sha256": "33449c8fd6a6cfdd7b2cdc1d566594c7ad87f3709e0a5d2479751a0e8ad77d1f", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "fsharp"}
// tiktok-common.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

// Reuse the basic skill's normalization, load, selector, URL, and result
// contract so both extractors classify identical inputs consistently.
module TiktokCommon

module Common = TiktokLive.Scripts.TiktokCommon
