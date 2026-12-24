#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "fa68eff0a97e7f058a4297823091769a82b353da9cc2d289d5601504bef0dca3", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "lua"}
-- test_native_peak_limiter.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function command_succeeded(a, b, c)
  if type(a) == "number" then
    return a == 0
  end
  return a == true and (c == 0 or c == nil)
end

local executable = arg[1]
assert(executable and executable ~= "", "Pass compiled mobile/shared/native/limiter_trace.c executable")

local script_dir = arg[0]:match("^(.*[/\\])") or "./"
local module_path = script_dir .. "../browser-extension/content-core.js"

local helper_path = os.tmpname() .. ".js"
local input_path = os.tmpname()
local expected_path = os.tmpname()
local actual_path = os.tmpname()
local stderr_path = os.tmpname()

local helper = [[
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const { createPeakLimiter } = require(path.resolve(process.argv[2]));
const rate = Number(process.argv[3]);
const channels = Number(process.argv[4]);
const enabled = Boolean(Number(process.argv[5]));
const strength = Number(process.argv[6]);
const inputPath = process.argv[7];
const outputPath = process.argv[8];

const frames = Math.round(rate * 0.25);
const input = Array.from({ length: channels }, (_, c) =>
  Float32Array.from({ length: frames }, (_, i) => {
    if (i === 5 || i === 129) return c % 2 ? -0.95 : 0.95;
    if (i === 300) return NaN;
    if (i === 301) return Infinity;
    return (c + 1) / channels *
      Math.sin(i * 2 * Math.PI * (i < 2000 ? 8000 : 220) / rate) *
      (i < 2000 ? 0.9 : 0.01);
  })
);

const kernel = createPeakLimiter(rate);
const count = frames + kernel.delaySamples;
const wire = Buffer.alloc(count * channels * 4);
for (let i = 0; i < count; i++) {
  for (let c = 0; c < channels; c++) {
    wire.writeFloatLE(input[c][i] ?? 0, (i * channels + c) * 4);
  }
}
fs.writeFileSync(inputPath, wire);

const rendered = Buffer.alloc(wire.length);
for (let start = 0; start < count; start += 127) {
  const size = Math.min(127, count - start);
  const block = input.map(channel =>
    Float32Array.from({ length: size }, (_, i) => channel[start + i] ?? 0)
  );
  const output = input.map(() => new Float32Array(size));
  kernel.process(block, output, enabled, strength);
  for (let i = 0; i < size; i++) {
    for (let c = 0; c < channels; c++) {
      rendered.writeFloatLE(output[c][i], ((start + i) * channels + c) * 4);
    }
  }
}
fs.writeFileSync(outputPath, rendered);
]]

local helper_file = assert(io.open(helper_path, "wb"))
assert(helper_file:write(helper))
assert(helper_file:close())

local cases = 0
for _, rate in ipairs({ 44100, 48000, 96000 }) do
  for _, channels in ipairs({ 1, 2, 6 }) do
    local configurations = {
      { false, 100 },
      { true, 25 },
      { true, 75 },
      { true, 100 },
    }

    for _, configuration in ipairs(configurations) do
      local enabled = configuration[1]
      local strength = configuration[2]
      local command = table.concat({
        "node",
        shell_quote(helper_path),
        shell_quote(module_path),
        shell_quote(rate),
        shell_quote(channels),
        shell_quote(enabled and 1 or 0),
        shell_quote(strength),
        shell_quote(input_path),
        shell_quote(expected_path),
      }, " ")

      local ok, why, code = os.execute(command)
      assert(command_succeeded(ok, why, code), "Failed to generate JavaScript reference output")

      command = table.concat({
        shell_quote(executable),
        shell_quote(rate),
        shell_quote(channels),
        shell_quote(enabled and 1 or 0),
        shell_quote(strength),
        "<",
        shell_quote(input_path),
        ">",
        shell_quote(actual_path),
        "2>",
        shell_quote(stderr_path),
      }, " ")

      ok, why, code = os.execute(command)
      local stderr_file = assert(io.open(stderr_path, "rb"))
      local stderr = stderr_file:read("*a")
      stderr_file:close()

      assert(command_succeeded(ok, why, code), stderr)

      local expected_file = assert(io.open(expected_path, "rb"))
      local expected = expected_file:read("*a")
      expected_file:close()

      local actual_file = assert(io.open(actual_path, "rb"))
      local actual = actual_file:read("*a")
      actual_file:close()

      assert(#actual == #expected, "Native output length does not match expected output length")

      local max_error = 0
      for offset = 1, #expected, 4 do
        local actual_value = string.unpack("<f", actual, offset)
        local expected_value = string.unpack("<f", expected, offset)
        assert(actual_value == actual_value and actual_value ~= math.huge and actual_value ~= -math.huge,
          "Native output contains a non-finite value")
        local error_value = math.abs(actual_value - expected_value)
        if error_value > max_error then
          max_error = error_value
        end
      end

      assert(max_error <= 1e-7,
        string.format("%d/%d/%s/%d: %g", rate, channels, tostring(enabled), strength, max_error))
      cases = cases + 1
    end
  end
end

os.remove(helper_path)
os.remove(input_path)
os.remove(expected_path)
os.remove(actual_path)
os.remove(stderr_path)

print(string.format("%d native/JavaScript PCM equivalence cases passed (error <= 1e-7).", cases))
