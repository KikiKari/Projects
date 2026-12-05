// abstraction-provenance: {"artifact_sha256": "92b440ac6c4444dd7d640c0e840625ae43346b6114699bf8f72b9d698f8e9035", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "go"}
// tiktok-common.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

package tiktokcommon

import (
	common "tiktok-live/scripts/tiktokcommon"
)

// Reuse the basic skill's normalization, load, selector, URL, and result
// contract so both extractors classify identical inputs consistently.

var (
	Normalize = common.Normalize
	Load      = common.Load
	Select    = common.Select
	BuildURL  = common.BuildURL
)

type (
	Selector = common.Selector
	Result   = common.Result
)
