#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "59f1e23b43d3353b9896d9f8cb5d56760f4141913500faf03b755fb735970306", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "lua"}
-- tiktok-common.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- Reuse the basic skill's normalization, load, selector, URL, and result
-- contract so both extractors classify identical inputs consistently.
return dofile('../../tiktok-live/scripts/tiktok-common.lua')
