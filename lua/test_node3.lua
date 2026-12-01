#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "06047fb077790e02dac820d09b27cad7aa3683e40868232b7be9a39ee2324310", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "lua"}
-- test_node3.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
-- auch in: OpenClaw@gateway2:scripts/test_node3.sh
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

-- Test Node 3 Connection
os.execute("export OPENCLAW_ALLOW_INSECURE_PRIVATE_WS=1")

print("Starting node connection test...")

-- Execute the command with timeout
local command = "timeout 15 /usr/local/bin/openclaw node run --host 152.53.145.65 --port 18789"
local handle = io.popen(command .. " 2>&1")
local result = handle:read("*a")
handle:close()

print(result)

-- Since we can't directly get the exit code from popen in Lua,
-- we'll execute the command again to get the exit status
local success, exit_code, signal = os.execute(command)
print("Exit code: " .. (exit_code or 0))
