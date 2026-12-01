#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "1b4b67050288e70c80eadcca85e2eca3464b690f43683041091ea7e37c26dcfd", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "lua"}
-- test_native_peak_limiter.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local ffi = require("ffi")
local subprocess = require("subprocess") -- hypothetical library for process management
local content_core = require("../browser-extension/content-core.lua") -- assuming converted to Lua

-- Simulate Node.js process.argv
local executable = arg[1]
if not executable then
    error("Pass compiled mobile/shared/native/limiter_trace.c executable")
end

-- Helper function to create Float32Array-like tables
local function make_float32_array(length, fill_func)
    local arr = {}
    for i = 1, length do
        arr[i] = fill_func(i - 1) -- Lua is 1-indexed, JS is 0-indexed
    end
    return arr
end

-- Helper function to write float as little-endian bytes into buffer
local function write_float_le(buffer, offset, value)
    local bytes = string.pack("<f", value)
    for i = 1, #bytes do
        buffer[offset + i] = string.byte(bytes, i)
    end
end

-- Helper function to read float from little-endian bytes
local function read_float_le(buffer, offset)
    local bytes = {}
    for i = 1, 4 do
        bytes[i] = string.char(buffer[offset + i])
    end
    return string.unpack("<f", table.concat(bytes))
end

-- Helper function to check if a number is finite
local function is_finite(n)
    return n ~= nil and n ~= math.huge and n ~= -math.huge and n == n
end

local cases = 0
for _, rate in ipairs({44100, 48000, 96000}) do
    for _, channels in ipairs({1, 2, 6}) do
        for _, enabled_strength in ipairs({{false, 100}, {true, 25}, {true, 75}, {true, 100}}) do
            local enabled = enabled_strength[1]
            local strength = enabled_strength[2]
            local frames = math.floor(rate * 0.25)

            -- Create input data
            local input = {}
            for c = 1, channels do
                input[c] = make_float32_array(frames, function(i)
                    if i == 5 or i == 129 then
                        return (c - 1) % 2 == 1 and -0.95 or 0.95
                    elseif i == 300 then
                        return 0 / 0 -- NaN
                    elseif i == 301 then
                        return math.huge -- Infinity
                    else
                        local freq = (i < 2000) and 8000 or 220
                        local amp = (i < 2000) and 0.9 or 0.01
                        return (c) / channels * math.sin(i * 2 * math.pi * freq / rate) * amp
                    end
                end)
            end

            local kernel = content_core.createPeakLimiter(rate)
            local count = frames + kernel.delaySamples

            -- Create wire buffer
            local wire = {}
            for i = 0, count * channels * 4 - 1 do
                wire[i + 1] = 0 -- Initialize with zeros
            end

            -- Fill wire buffer
            for i = 0, count - 1 do
                for c = 0, channels - 1 do
                    local val = input[c + 1][i + 1] or 0
                    write_float_le(wire, (i * channels + c) * 4 + 1, val)
                end
            end

            -- Convert wire to binary string for subprocess input
            local wire_str = ""
            for i = 1, #wire do
                wire_str = wire_str .. string.char(wire[i])
            end

            -- Run subprocess
            local args = {tostring(rate), tostring(channels), tostring(enabled and 1 or 0), tostring(strength)}
            local proc = subprocess.popen({
                command = executable,
                args = args,
                input = wire_str,
                stdout = true,
                stderr = true
            })

            local result = proc:wait()
            local stdout_data = proc.stdout:read("*a")
            local stderr_data = proc.stderr:read("*a")

            -- Assertions
            if result.returncode ~= 0 then
                error("Process failed with code " .. tostring(result.returncode) .. ": " .. (stderr_data or ""))
            end

            if #stdout_data ~= #wire then
                error("Output length mismatch")
            end

            -- Convert stdout_data back to byte array for reading
            local stdout_bytes = {}
            for i = 1, #stdout_data do
                stdout_bytes[i] = string.byte(stdout_data:sub(i, i))
            end

            local maxError = 0
            for start = 0, count - 1, 127 do
                local size = math.min(127, count - start)
                local block = {}
                local output = {}

                for c = 1, channels do
                    block[c] = make_float32_array(size, function(i)
                        local idx = start + i + 1
                        return input[c][idx] or 0
                    end)
                    output[c] = {} -- Initialize output channel
                    for i = 1, size do
                        output[c][i] = 0
                    end
                end

                kernel.process(block, output, enabled, strength)

                for i = 0, size - 1 do
                    for c = 0, channels - 1 do
                        local actual = read_float_le(stdout_bytes, ((start + i) * channels + c) * 4 + 1)
                        if not is_finite(actual) then
                            error("Non-finite value encountered")
                        end
                        local diff = math.abs(actual - output[c + 1][i + 1])
                        if diff > maxError then
                            maxError = diff
                        end
                    end
                end
            end

            if maxError > 1e-7 then
                error(tostring(rate) .. "/" .. tostring(channels) .. "/" .. tostring(enabled) .. "/" .. tostring(strength) .. ": " .. tostring(maxError))
            end

            cases = cases + 1
        end
    end
end

print(tostring(cases) .. " native/JavaScript PCM equivalence cases passed (error <= 1e-7).")
