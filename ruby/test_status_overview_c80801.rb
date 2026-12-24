#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "64c214bc8e02ab9eeeb872e8cad59cbf714b729054459f413e8044349f7ebc60", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "ruby"}
# test_status_overview.cjs — portiert nach ruby
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

require "open3"
require "minitest/autorun"

class StatusOverviewNodeTests < Minitest::Test
  def test_status_overview
    test_file = File.join(__dir__, "test_status_overview.cjs")
    node = ENV.fetch("NODE", "node")

    stdout, stderr, status = Open3.capture3(node, "--test", test_file)

    assert status.success?, <<~MESSAGE
      Node.js-Tests für test_status_overview.cjs sind fehlgeschlagen.
      stdout:
      #{stdout}
      stderr:
      #{stderr}
    MESSAGE
  end
end
