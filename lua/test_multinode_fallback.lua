#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "8c98f9beacbe20a40bbc73f7fb3f8ab7097666703fce22e1246854dee746e8cd", "source_sha256": "52b3516148b12072bbff77599a6faac284607fbc005a73f93c2b7f4f349cf6f1", "target_language": "lua"}
-- test_multinode_fallback.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/test_multinode_fallback.py
-- auch in: OpenClaw@gateway2:scripts/test_multinode_fallback.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

--[[
Testet Multi-Node Fallback-Logik des db-maintainer
Simuliert: Worker-Node nicht erreichbar → Fallback auf lokal
--]]

local WORKSPACE = "/home/openclaw/.openclaw/workspace"

local function check_node_reachable(node_id)
    --[[Prüft ob Node erreichbar ist]]
    local success, result, exit_code = pcall(function()
        local handle = io.popen("openclaw nodes status 2>/dev/null")
        if not handle then return false end
        local output = handle:read("*a")
        handle:close()
        return string.find(output, node_id) and string.find(output, "connected")
    end)
    
    if success and result then
        return true
    else
        return false
    end
end

local function spawn_on_node(node_id, task)
    --[[Versucht Task auf Node auszuführen]]
    print("Versuche Task auf Node " .. node_id .. " zu starten...")
    local success, result = pcall(function()
        -- Simuliert: openclaw agent spawn --node {node_id}
        local handle = io.popen("echo 'Spawned on " .. node_id .. ": " .. task .. "' 2>/dev/null")
        if not handle then return false end
        local output = handle:read("*a")
        handle:close()
        return true
    end)
    
    if success and result then
        print("✅ Erfolgreich delegiert an " .. node_id)
        return true
    else
        print("❌ Node " .. node_id .. " nicht erreichbar")
        return false
    end
end

local function execute_locally(task)
    --[[Führt Task lokal aus (Fallback)]]
    print("🔄 Fallback: Führe Task lokal aus...")
    local success, result = pcall(function()
        if task == 'db_maintainer' then
            local cmd = "python3 " .. WORKSPACE .. "/skills/db-maintainer/scripts/db_maintainer.py 2>&1"
            local handle = io.popen(cmd)
            if not handle then return false end
            local output = handle:read("*a")
            local exit_code = handle:close()
            
            if exit_code == true or exit_code == 0 then
                print("✅ Lokale Ausführung erfolgreich")
                return true
            else
                print("❌ Fehler: " .. string.sub(output, 1, 200))
                return false
            end
        end
    end)
    
    if success and result then
        return true
    else
        print("❌ Lokale Ausführung fehlgeschlagen")
        return false
    end
end

local function main()
    print(string.rep("=", 60))
    print("MULTI-NODE FALLBACK TEST")
    print(string.rep("=", 60))
    print()
    
    -- Konfiguration
    local primary_node = 'v2202603104722445775'  -- Node 2
    local task = 'db_maintainer'
    
    print("Primärer Node: " .. primary_node)
    print("Task: " .. task)
    print()
    
    -- 1. Prüfe Node-Erreichbarkeit
    print("--- 1. Prüfe Node-Erreichbarkeit ---")
    if check_node_reachable(primary_node) then
        print("✅ Node " .. primary_node .. " ist erreichbar")
        
        -- 2. Versuche Delegation
        print("\n--- 2. Versuche Delegation ---")
        if spawn_on_node(primary_node, task) then
            print("\n✅ MULTI-NODE: Task erfolgreich delegiert")
            return 0
        else
            print("\n⚠️ Delegation fehlgeschlagen, aktiviere Fallback...")
        end
    else
        print("❌ Node " .. primary_node .. " nicht erreichbar")
        print("🔄 Fallback wird aktiviert...")
    end
    
    -- 3. Lokale Ausführung (Fallback)
    print("\n--- 3. Lokale Ausführung (Fallback) ---")
    if execute_locally(task) then
        print("\n✅ FALLBACK: Task lokal erfolgreich ausgeführt")
        return 0
    else
        print("\n❌ FEHLER: Weder Delegation noch Fallback erfolgreich")
        return 1
    end
end

os.exit(main())
