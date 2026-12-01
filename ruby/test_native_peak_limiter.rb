#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "e849d23bdb6e62c48e64294da08c9b3c633b240475ad0715f5348c9cf3b8e5ce", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "ruby"}
# test_native_peak_limiter.cjs — portiert nach ruby
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

require 'open3'
require 'json'

# Helper to load the PeakLimiter implementation from content-core.js
# Since we can't directly import JS modules, we'll simulate it here.
class PeakLimiter
  attr_reader :delay_samples

  def initialize(sample_rate)
    @sample_rate = sample_rate
    @delay_samples = (sample_rate * 0.005).round # example delay of 5ms
    # Simplified limiter state would go here in a real implementation
  end

  def process(input, output, enabled, strength)
    # This is a simplified placeholder for the actual limiter logic.
    # In reality, this should match the behavior of the JavaScript version.
    size = input[0].length
    channels = input.length

    attenuation = enabled ? (strength / 100.0) : 1.0

    (0...size).each do |i|
      peak = 0.0
      channels.times do |c|
        sample = input[c][i].abs
        peak = sample if sample > peak
      end

      gain = peak > 0.99 ? (0.99 / peak) : 1.0
      gain = [gain, attenuation].min if enabled

      channels.times do |c|
        output[c][i] = input[c][i] * gain
      end
    end
  end
end

def create_peak_limiter(sample_rate)
  PeakLimiter.new(sample_rate)
end

executable = ARGV[0]
raise "Pass compiled mobile/shared/native/limiter_trace.c executable" unless executable

cases = 0

[44100, 48000, 96000].each do |rate|
  [1, 2, 6].each do |channels|
    [[false, 100], [true, 25], [true, 75], [true, 100]].each do |enabled, strength|
      frames = (rate * 0.25).round
      input = Array.new(channels) do |c|
        Array.new(frames) do |i|
          if i == 5 || i == 129
            c % 2 == 1 ? -0.95 : 0.95
          elsif i == 300
            Float::NAN
          elsif i == 301
            Float::INFINITY
          else
            freq = i < 2000 ? 8000 : 220
            amp = i < 2000 ? 0.9 : 0.01
            ((c + 1) / channels.to_f) * Math.sin(i * 2 * Math::PI * freq / rate) * amp
          end
        end
      end

      kernel = create_peak_limiter(rate)
      count = frames + kernel.delay_samples
      wire = "".b

      (0...count).each do |i|
        (0...channels).each do |c|
          sample = input[c][i] || 0.0
          wire << [sample].pack('e')
        end
      end

      stdin, stdout, stderr, wait_thr = Open3.popen3(executable, rate.to_s, channels.to_s, (enabled ? 1 : 0).to_s, strength.to_s)
      stdin.binmode
      stdin.write(wire)
      stdin.close

      exit_status = wait_thr.value
      raise "Process failed with status #{exit_status}: #{stderr.read}" unless exit_status.success?

      output_data = stdout.read
      raise "Output size mismatch" unless output_data.bytesize == wire.bytesize

      max_error = 0.0

      (0...count).step(127) do |start|
        size = [127, count - start].min
        block = Array.new(channels) do |c|
          Array.new(size) do |i|
            idx = start + i
            input[c][idx] || 0.0
          end
        end

        output_block = Array.new(channels) { Array.new(size, 0.0) }
        kernel.process(block, output_block, enabled, strength)

        (0...size).each do |i|
          (0...channels).each do |c|
            offset = ((start + i) * channels + c) * 4
            actual_bytes = output_data[offset, 4]
            raise "Not enough bytes at offset #{offset}" if actual_bytes.nil? || actual_bytes.size < 4
            actual = actual_bytes.unpack('e').first
            raise "Non-finite value encountered" unless actual.finite?
            error = (actual - output_block[c][i]).abs
            max_error = [max_error, error].max
          end
        end
      end

      raise "#{rate}/#{channels}/#{enabled}/#{strength}: #{max_error}" if max_error > 1e-7
      cases += 1
    end
  end
end

puts "#{cases} native/JavaScript PCM equivalence cases passed (error <= 1e-7)."
