#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "91d4a119950f77a6a5437b5887ed13af08757f31981611ad9a8cbf4a92789681", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "ruby"}
# tree_indexer.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
# auch in: OpenClaw@gateway2:scripts/tree_indexer.py
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# Tree Indexer - Scannt Verzeichnisbäume und speichert in tree.db

require 'sqlite3'
require 'open3'
require 'timeout'
require 'pathname'
require 'csv'

WORKSPACE = Pathname
