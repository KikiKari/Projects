#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "e4ff741e51581ac2995df8c2163bcf5f7de8999a49800368bf71c9d7dfdf1092", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "perl5"}
# run_sync_agent.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# Sandbox-Wrapper für sync_agent.py: mappt hartcodierte Host-Pfade auf /workspace.

use lib '/workspace/scripts';
use lib '/workspace/skills/clawhub-git-sync-agent/scripts';

require sync_agent;

my $WS = '/workspace';
$sync_agent::CLAWHUB_DIR = "$WS/skills";
$sync_agent::GIT_DIR = "$WS/git/skills";
$sync_agent::STATE_FILE = "$WS/db/sync_state.json";

sync_agent::main() if __FILE__ eq $0;
