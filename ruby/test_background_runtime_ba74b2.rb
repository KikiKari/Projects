#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "3cb6046afee30ebd0029279c0990d62057705b10c2219d01f6690a103ed7bcb6", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "ruby"}
# test_background_runtime.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require "pathname"

test_file = Pathname(__dir__).join("test_background_runtime.cjs")
abort "Missing JavaScript test suite: #{test_file}" unless test_file.file?

exec("node", "--test", test_file.to_s, *ARGV) || abort("Could not start Node.js")
