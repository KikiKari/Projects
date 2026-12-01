#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "50b61bee231249d9c7efc440922b7910edfcdaed11c054d7e817997bda981379", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "lua"}
-- test_peak_limiter.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local test = require("test")
local content_core = require("../browser-extension/content-core.lua")

local function render(signal, strength, rate, enabled)
    rate = rate or 48000
    enabled = enabled ~= false
    local kernel = content_core.createPeakLimiter(rate)
    local output = {}
    for i, channel in ipairs(signal) do
        output[i] = {}
        for j = 1, #channel + kernel.delaySamples do
            output[i][j] = 0
        end
    end
    
    local start = 1
    while start <= #output[1] do
        local length = math.min(128, #output[1] - start + 1)
        local input = {}
        for i, channel in ipairs(signal) do
            input[i] = {}
            for j = 1, length do
                local idx = start + j - 1
                input[i][j] = (idx <= #channel) and channel[idx] or 0
            end
        end
        
        local output_slice = {}
        for i, channel in ipairs(output) do
            output_slice[i] = {}
            for j = 1, length do
                output_slice[i][j] = channel[start + j - 1]
            end
        end
        
        kernel.process(input, output_slice, enabled, strength)
        
        for i, channel in ipairs(output_slice) do
            for j = 1, #channel do
                output[i][start + j - 1] = channel[j]
            end
        end
        
        start = start + length
    end
    
    return {output = output, delay = kernel.delaySamples}
end

local function peak(channel)
    local result = 0
    for _, value in ipairs(channel) do
        result = math.max(result, math.abs(value))
    end
    return result
end

for _, rate in ipairs({44100, 48000, 96000}) do
    test(string.format("isolated and high-frequency peaks are bounded at %d Hz", rate), function()
        local signal = {}
        for i = 1, rate do
            signal[i] = 0
        end
        signal[2] = 1
        signal[128] = -1
        for i = 1001, 1100 do
            signal[i] = math.sin(2 * math.pi * 8000 * i / rate)
        end
        
        local previous = 1
        for _, strength in ipairs({25, 75, 100}) do
            local result = render({signal}, strength, rate)
            local output = result.output
            local delay = result.delay
            
            local measured = peak(output[1])
            local ceiling = 10 ^ (content_core.limiterStrengthToDbfs(strength) / 20)
            
            assert(measured <= ceiling + 1e-7, string.format("%f exceeds %f", measured, ceiling))
            assert(measured < previous, "higher strength must attenuate more")
            assert(delay / rate <= 0.01)
            previous = measured
        end
    end)
end

test("bypass preserves every sample with the documented delay", function()
    local signal = {}
    for i = 1, 10000 do
        signal[i] = math.sin(i * 0.7) * 0.8
    end
    
    local result = render({signal}, 100, 48000, false)
    local output = result.output
    local delay = result.delay
    
    local sliced = {}
    for i = delay + 1, #output[1] do
        table.insert(sliced, output[1][i])
    end
    
    assert(#sliced == #signal)
    for i = 1, #sliced do
        assert(math.abs(sliced[i] - signal[i]) < 1e-10)
    end
end)

test("quiet speech-band signal is not permanently attenuated", function()
    local signal = {}
    for i = 1, 48000 do
        signal[i] = 0.01 * math.sin(i * 2 * math.pi * 200 / 48000)
    end
    
    local result = render({signal}, 100)
    local output = result.output
    local delay = result.delay
    
    local sliced = {}
    for i = delay + 1, #output[1] do
        table.insert(sliced, output[1][i])
    end
    
    assert(#sliced == #signal)
    for i = 1, #sliced do
        assert(math.abs(sliced[i] - signal[i]) < 1e-10)
    end
end)

test("linked stereo gain preserves balance and limits either channel", function()
    local left = {}
    for i = 1, 1000 do
        left[i] = 0
    end
    left[128] = 0.5
    
    local right = {}
    for i = 1, 1000 do
        right[i] = 0
    end
    right[128] = 1
    
    local result = render({left, right}, 100)
    local output = result.output
    local delay = result.delay
    
    assert(math.abs(output[1][128 + delay] * 2 - output[2][128 + delay]) < 1e-10)
    assert(peak(output[2]) <= 10 ^ (-30 / 20) + 1e-7)
end)

test("gain recovers after a transient and invalid samples cannot poison the graph", function()
    local signal = {}
    for i = 1, 48000 do
        signal[i] = 0
    end
    signal[11] = 1
    signal[101] = 0/0  -- NaN
    signal[201] = 1/0  -- Infinity
    for i = 24001, 48000 do
        signal[i] = 0.01
    end
    
    local result = render({signal}, 100)
    local output = result.output
    
    for _, value in ipairs(output[1]) do
        assert(value ~= value or value ~= 1/0)  -- Check for finite values
    end
    
    local sum = 0
    for i = 40001, 48000 do
        sum = sum + output[1][i]
    end
    local avg = sum / 8000
    assert(avg > 0.00999)
end)

test("empty input drains delayed audio and then returns to silence", function()
    local kernel = content_core.createPeakLimiter(48000)
    local block = {}
    for i = 1, 128 do
        block[i] = 0.01
    end
    local out = {}
    for i = 1, 128 do
        out[i] = 0
    end
    
    kernel.process({block}, {out}, true, 100)
    
    for n = 1, 4 do
        kernel.process({}, {out}, true, 100)
    end
    
    assert(peak(out) == 0)
end)
