#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "9f59c1278179d254c22cdd497fff77973fab6fdf19ab1a7e08ce44982396471a", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "tcl"}
# tiktok-common.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Reuse the basic skill's normalization, load, selector, URL, and result
# contract so both extractors classify identical inputs consistently.

set _tiktok_common_dir [file dirname [file normalize [info script]]]
source [file join $_tiktok_common_dir .. .. tiktok-live scripts tiktok-common.tcl]
