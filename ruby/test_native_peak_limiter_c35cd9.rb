#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "bbc47e9de86cf1575ad85ca005e015942ce21d8295561b9c04047f1d56674a97", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "ruby"}
# test_native_peak_limiter.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require "open3"
require_relative "../browser-extension/content-core"

# Kleiner Ersatz fuer node:assert/strict, damit das Skript ohne Testframework laeuft.
class AssertionFailed < StandardError; end

def assert(condition, message = nil)
  raise AssertionFailed, message || "assertion failed" unless condition
end

def assert_equal(expected, actual, message = nil)
  return if expected == actual

  raise AssertionFailed, message || "expected #{expected.inspect}, got #{actual.inspect}"
end

# Rundet auf float32-Genauigkeit (entspricht dem Speichern in ein Float32Array).
def f32(value)
  [value].pack("e").unpack1("e")
end

executable = ARGV[0]
assert(executable && !executable.empty?,
       "Pass compiled mobile/shared/native/limiter_trace.c executable")

cases = 0
[44100, 48000, 96000].each do |rate|
  [1, 2, 6].each do |channels|
    [[false, 100], [true, 25], [true, 75], [true, 100]].each do |(enabled, strength)|
      frames = (rate * 0.25).round
      input = Array.new(channels) do |c|
        Array.new(frames) do |i|
          if i == 5 || i == 129
            f32(c.odd? ? -0.95 : 0.95)
          elsif i == 300
            f32(Float::NAN)
          elsif i == 301
            f32(Float::INFINITY)
          else
            f32((c + 1) / channels * Math.sin(i * 2 * Math::PI * (i < 2000 ? 8000 : 220) / rate) *
                (i < 2000 ? 0.9 : 0.01))
          end
        end
      end

      kernel = create_peak_limiter(rate)
      count = frames + kernel.delay_samples

      wire_values = Array.new(count * channels) do |idx|
        i, c = idx.divmod(channels)
        input[c][i] || 0.0
      end
      wire = wire_values.pack("e*")

      args = [rate, channels, enabled ? 1 : 0, strength].map(&:to_s)
      stdout, stderr, status = Open3.capture3(executable, *args, stdin_data: wire, binmode: true)
      # spawnSync-Kill bei ueberschrittenem maxBuffer nachbilden.
      max_buffer = wire.bytesize + 1024
      assert(stdout.bytesize <= max_buffer && stderr.bytesize <= max_buffer,
             "output exceeded maxBuffer #{max_buffer}")
      assert_equal(0, status.exitstatus, stderr)
      assert_equal(wire.bytesize, stdout.bytesize)

      max_error = 0.0
      start = 0
      while start < count
        size = [127, count - start].min
        block = input.map do |channel|
          Array.new(size) { |i| channel[start + i] || 0.0 }
        end
        output = Array.new(input.length) { Array.new(size, 0.0) }
        kernel.process(block, output, enabled, strength)
        size.times do |i|
          channels.times do |c|
            actual = stdout.byteslice((start + i) * channels + c, 4).unpack1("e")
            assert(actual.finite?)
            expected = f32(output[c][i])
            max_error = [max_error, (actual - expected).abs].max
          end
        end
        start += 127
      end
      assert(max_error <= 1e-7, "#{rate}/#{channels}/#{enabled}/#{strength}: #{max_error}")
      cases += 1
    end
  end
end

puts "#{cases} native/Ruby PCM equivalence cases passed (error <= 1e-7)."
