#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "3b13751c210c9bad8164a1aa730268d8812625d68d5268e18b009c9206684837", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "lua"}
-- server-maintenance.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
-- auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Server Maintenance Script
-- RAM: 8GB, Uhr: Europe/Berlin

local LOG_FILE = "/var/log/server-maintenance.log"
local DATE = os.date('%Y-%m-%d %H:%M:%S')
local HOST = io.popen('hostname'):read('*l')

-- ANSI Farben für Terminal
local RED = '\27[0;31m'
local GREEN = '\27[0;32m'
local YELLOW = '\27[1;33m'
local NC = '\27[0m'

-- Funktion zum Schreiben in Log und Ausgabe
local function log_write(message)
    local file = io.open(LOG_FILE, "a")
    if file then
        file:write(message .. "\n")
        file:close()
    end
    print(message)
end

log_write("[" .. DATE .. "] === Server Maintenance Check ===")

-- 1. APT Update Check
log_write("[" .. DATE .. "] Checking for updates...")
local apt_update = io.popen('apt update -qq 2>&1')
local update_lines = {}
for line in apt_update:lines() do
    table.insert(update_lines, line)
end
apt_update:close()

-- Zeige die letzten 5 Zeilen der Ausgabe
local start_line = math.max(1, #update_lines - 4)
for i = start_line, #update_lines do
    log_write(update_lines[i])
end

local apt_list = io.popen('apt list --upgradable 2>/dev/null')
local updates_count = 0
for _ in apt_list:lines() do
    updates_count = updates_count + 1
end
apt_list:close()

if updates_count > 1 then
    log_write("[" .. DATE .. "] ⚠️ " .. updates_count .. " packages can be upgraded")
end

-- 2. RAM Check (8GB total)
log_write("[" .. DATE .. "] Checking RAM usage...")
local RAM_TOTAL = 8192  -- 8GB in MB
local free_cmd = io.popen('free -m')
local ram_info = {}
for line in free_cmd:lines() do
    if line:match("^Mem:") then
        local _, _, used = line:match("^Mem:%s+%d+%s+(%d+)")
        ram_info.used = tonumber(used)
        break
    end
end
free_cmd:close()

local RAM_USED = ram_info.used or 0
local RAM_PERCENT = math.floor((RAM_USED * 100) / RAM_TOTAL)
log_write("[" .. DATE .. "] RAM: " .. RAM_USED .. "MB / " .. RAM_TOTAL .. "MB (" .. RAM_PERCENT .. "%)")

if RAM_PERCENT > 90 then
    log_write("[" .. DATE .. "] 🔴 WARNING: RAM usage > 90%!")
elseif RAM_PERCENT > 80 then
    log_write("[" .. DATE .. "] 🟡 WARNING: RAM usage > 80%")
end

-- 3. Disk Space Check
log_write("[" .. DATE .. "] Checking disk space...")
local df_cmd = io.popen('df -h /')
local df_output = df_cmd:read('*l')  -- Überspringe Header
df_output = df_cmd:read('*l')       -- Lese die erste Datenzeile
df_cmd:close()

if df_output then
    local _, _, size, used, avail, percent, mount = df_output:match("(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%d+)%%%s+(.+)")
    if size and used and percent then
        log_write("Disk: " .. used .. " / " .. size .. " (" .. percent .. "% used)")
        
        local DISK_PERCENT = tonumber(percent)
        if DISK_PERCENT > 90 then
            log_write("[" .. DATE .. "] 🔴 WARNING: Disk > 90%!")
        elseif DISK_PERCENT > 80 then
            log_write("[" .. DATE .. "] 🟡 WARNING: Disk > 80%")
        end
    end
end

-- 4. NTP Check
log_write("[" .. DATE .. "] Checking NTP sync...")
local ntp_status = io.popen('timedatectl status')
local ntp_synced = false
for line in ntp_status:lines() do
    if line:find("NTP synchronized: yes") then
        ntp_synced = true
        break
    end
end
ntp_status:close()

if ntp_synced then
    log_write("[" .. DATE .. "] ✅ NTP synchronized")
else
    log_write("[" .. DATE .. "] ⚠️ NTP not synchronized")
end

-- 5. OpenClaw Gateway Status
log_write("[" .. DATE .. "] Checking OpenClaw Gateway...")
local gateway_status = io.popen('systemctl is-active openclaw-gateway 2>/dev/null')
local status = gateway_status:read('*l')
gateway_status:close()

if status == "active" then
    log_write("[" .. DATE .. "] ✅ OpenClaw Gateway running")
else
    log_write("[" .. DATE .. "] 🔴 OpenClaw Gateway NOT running!")
    os.execute('systemctl restart openclaw-gateway')
end

-- 6. Load Average
local uptime_cmd = io.popen('uptime')
local uptime_output = uptime_cmd:read('*l')
uptime_cmd:close()

local load_avg = ""
if uptime_output then
    local _, _, avg_part = uptime_output:find("load average:%s*(.*)")
    if avg_part then
        load_avg = avg_part:match("([^,]+)")  -- Extrahiere den ersten Wert
        load_avg = load_avg:gsub(",", "")     -- Entferne Komma falls vorhanden
    end
end

log_write("[" .. DATE .. "] Load Average: " .. (load_avg or "unknown"))

log_write("[" .. DATE .. "] === Maintenance Complete ===")
log_write("")
