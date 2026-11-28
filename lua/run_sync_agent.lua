#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "364814fa562ef6accbf71b463488220c11bd731425257fa6f6d0c66143df335b", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "lua"}
-- run_sync_agent.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[Sandbox-Wrapper für sync_agent.py: mappt hartcodierte Host-Pfade auf /workspace.]]

package.path = "/workspace/scripts/?.lua;/workspace/scripts/?/init.lua;" ..
                "/workspace/skills/clawhub-git-sync-agent/scripts/?.lua;" ..
                "/workspace/skills/clawhub-git-sync-agent/scripts/?/init.lua;" ..
                package.path

local sync_agent = require("sync_agent")

local WS = "/workspace"
sync_agent.CLAWHUB_DIR = WS .. "/skills"
sync_agent.GIT_DIR = WS .. "/git/skills"
sync_agent.STATE_FILE = WS .. "/db/sync_state.json"

sync_agent.main()
