#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "5adab5387d8f46eb016c3284832e59d3b8b562e42565de84744160e0718d715e", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "ruby"}
# tiktok-common.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Reuse the basic skill's normalization, load, selector, URL, and result
# contract so both extractors classify identical inputs consistently.
require_relative '../../tiktok-live/scripts/tiktok-common'
