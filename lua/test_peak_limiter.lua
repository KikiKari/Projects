#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "541fb6e4a420134d920446db17df2297ed1b165f9d36a2134fd5e6b60e2a1374", "source_sha256": "8e7a477eeeb754ba1e86a22a033ce29eb66d4c0500493fe596a60daf5ac9d10c", "target_language": "lua"}
-- test_peak_limiter.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_peak_limiter.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_peak_limiter.cjs
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_peak_limiter.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_peak_limiter.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local function assert_equal(a, b, msg)
    if a ~= b then
        error(msg or ("Assertion failed: " .. tostring(a) .. " ~= " .. tostring(b)))
    end
end

local function assert_ok(condition, msg)
    if not condition then
        error(msg or "Assertion failed")
    end
end

local function deep_equal(t1, t2)
    if t1 == t2 then return true end
    if type(t1) ~= "table" or type(t2) ~= "table" then return false end
    for k, v in pairs(t1) do
        if not deep_equal(v, t2[k]) then return false end
    end
    for k, v in pairs(t2) do
        if t1[k] == nil then return false end
    end
    return true
end

-- Mocking node:test behavior
local test_results = {}
local function test(name, fn)
    local status, err = pcall(fn)
    table.insert(test_results, {
        name = name,
        passed = status,
        error = err
    })
    if not status then
        print("Test '" .. name .. "' failed: " .. tostring(err))
    end
end

-- Load the content-core module (assuming it's available as a Lua module)
local content_core = require("../browser-extension/content-core.lua")
local createPeakLimiter = content_core.createPeakLimiter
local limiterStrengthToDbfs = content_core.limiterStrengthToDbfs

local function Float32Array(size_or_table)
    local arr
    if type(size_or_table) == "number" then
        arr = {}
        for i = 1, size_or_table do
            arr[i] = 0.0
        end
    else
        arr = {}
        for i = 1, #size_or_table do
            arr[i] = size_or_table[i] or 0.0
        end
    end
    return arr
end

local function map(array, func)
    local result = {}
    for i = 1, #array do
        result[i] = func(array[i], i)
    end
    return result
end

local function slice(array, start, stop)
    local result = {}
    local len = #array
    start = start or 1
    stop = stop or len
    if start < 0 then start = len + start + 1 end
    if stop < 0 then stop = len + stop + 1 end
    if stop > len then stop = len end
    for i = start, stop do
        table.insert(result, array[i])
    end
    return result
end

local function subarray(array, start, length)
    local result = {}
    for i = start, start + length - 1 do
        table.insert(result, array[i])
    end
    return result
end

local function fill(array, value)
    for i = 1, #array do
        array[i] = value
    end
    return array
end

local function every(array, func)
    for i = 1, #array do
        if not func(array[i]) then
            return false
        end
    end
    return true
end

local function reduce(array, func, initial)
    local accumulator = initial
    for i = 1, #array do
        if accumulator == nil then
            accumulator = array[i]
        else
            accumulator = func(accumulator, array[i])
        end
    end
    return accumulator
end

local function max(a, b)
    return a > b and a or b
end

local function abs(x)
    return x < 0 and -x or x
end

local function peak(channel)
    return reduce(channel, function(result, value)
        return max(result, abs(value))
    end, 0)
end

local function render(signal, strength, rate, enabled)
    rate = rate or 48000
    enabled = enabled ~= nil and enabled or true
    
    local kernel = createPeakLimiter(rate)
    local output = map(signal, function(channel)
        local new_channel = {}
        for i = 1, #channel + kernel.delaySamples do
            new_channel[i] = 0.0
        end
        return new_channel
    end)
    
    for start = 1, #output[1], 128 do
        local length = math.min(128, #output[1] - start + 1)
        local input = map(signal, function(channel)
            local temp = {}
            for i = 1, length do
                temp[i] = channel[start + i - 1] or 0
            end
            return temp
        end)
        
        local output_subarrays = map(output, function(channel)
            return subarray(channel, start, length)
        end)
        
        kernel.process(input, output_subarrays, enabled, strength)
        
        -- Update the original output arrays with processed values
        for ch_idx = 1, #output do
            for i = 1, length do
                output[ch_idx][start + i - 1] = output_subarrays[ch_idx][i]
            end
        end
    end
    
    return { output = output, delay = kernel.delaySamples }
end

-- Test cases
for _, rate in ipairs({44100, 48000, 96000}) do
    test("isolated and high-frequency peaks are bounded at " .. rate .. " Hz", function()
        local signal = Float32Array(rate)
        signal[2] = 1  -- Adjusted for 1-based indexing
        signal[128] = -1
        
        for i = 1001, 1100 do
            signal[i] = math.sin(2 * math.pi * 8000 * (i-1) / rate)
        end
        
        local previous = 1
        for _, strength in ipairs({25, 75, 100}) do
            local result = render({signal}, strength, rate)
            local output = result.output
            local delay = result.delay
            
            local measured = peak(output[1])
            local ceiling = 10 ^ (limiterStrengthToDbfs(strength) / 20)
            
            assert_ok(measured <= ceiling + 1e-7, measured .. " exceeds " .. ceiling)
            assert_ok(measured < previous, "higher strength must attenuate more")
            assert_ok(delay / rate <= 0.01)
            previous = measured
        end
    end)
end

test("bypass preserves every sample with the documented delay", function()
    local signal = {}
    for i = 1, 10000 do
        signal[i] = math.sin((i-1) * 0.7) * 0.8
    end
    
    local result = render({signal}, 100, 48000, false)
    local output = result.output
    local delay = result.delay
    
    local sliced_output = slice(output[1], delay + 1)
    assert_ok(deep_equal(sliced_output, signal))
end)

test("quiet speech-band signal is not permanently attenuated", function()
    local signal = {}
    for i = 1, 48000 do
        signal[i] = 0.01 * math.sin((i-1) * 2 * math.pi * 200 / 48000)
    end
    
    local result = render({signal}, 100)
    local output = result.output
    local delay = result.delay
    
    local sliced_output = slice(output[1], delay + 1)
    assert_ok(deep_equal(sliced_output, signal))
end)

test("linked stereo gain preserves balance and limits either channel", function()
    local left = Float32Array(1000)
    left[128] = 0.5  -- Adjusted for 1-based indexing
    
    local right = Float32Array(1000)
    right[128] = 1   -- Adjusted for 1-based indexing
    
    local result = render({left, right}, 100)
    local output = result.output
    local delay = result.delay
    
    assert_equal(output[1][128 + delay] * 2, output[2][128 + delay])
    assert_ok(peak(output[2]) <= 10 ^ (-30 / 20) + 1e-7)
end)

test("gain recovers after a transient and invalid samples cannot poison the graph", function()
    local signal = Float32Array(48000)
    signal[11] = 1  -- Adjusted for 1-based indexing
    
    -- Note: Lua doesn't have NaN or Infinity in the same way as JavaScript
    -- We'll use special values or just large numbers to simulate this
    signal[101] = 0/0  -- This will be NaN in some Lua implementations
    signal[201] = 1/0  -- This represents Infinity
    
    for i = 24001, 48000 do
        signal[i] = 0.01
    end
    
    local result = render({signal}, 100)
    local output = result.output
    
    assert_ok(every(output[1], function(val)
        return val ~= nil and val ~= 0/0 and val ~= 1/0 and val ~= -1/0
    end))
    
    -- Check that recovery happens (approximate check)
    local recovered_value = output[1][40001]  -- Adjusted index
    assert_ok(recovered_value > 0.00999)
end)

test("empty input drains delayed audio and then returns to silence", function()
    local kernel = createPeakLimiter(48000)
    local block = fill(Float32Array(128), 0.01)
    local out = Float32Array(128)
    
    kernel.process({block}, {out}, true, 100)
    
    for n = 1, 4 do
        kernel.process({}, {out}, true, 100)
    end
    
    assert_equal(peak(out), 0)
end)

-- Print test results summary
print("\nTest Results Summary:")
local passed = 0
local total = #test_results

for _, result in ipairs(test_results) do
    if result.passed then
        print("PASS: " .. result.name)
        passed = passed + 1
    else
        print("FAIL: " .. result.name .. " - " .. tostring(result.error))
    end
end

print("\nPassed: " .. passed .. "/" .. total)
