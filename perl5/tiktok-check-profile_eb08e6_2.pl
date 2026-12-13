#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "517a4ef8748c39934906e5d7095ae9600bbcffd3ca10a839be7030f81ec208ff", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "perl5"}
# tiktok-check-profile.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use HTTP::Tiny;
use JSON::PP ();
use POSIX    ();
use Time::HiRes qw(gettimeofday sleep);

# Enhanced TikTok LIVE status checker.
#
# Uses exact account selectors and the direct /@username/live page to return
# live, restricted, offline, dependency_missing, technical_error, or
# overloaded. An accessible LIVE requires a successful allowed TikTok-CDN
# FLV response; unrelated sidebar LIVE labels never count.
#
# Browser resources are closed on every completion path.

my $USER_AGENT = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
my $LOAD_LIMIT = 8.0;

my $JSON = JSON::PP->new->utf8(0)->pretty->indent(2);
my $TRUE  = JSON::PP::true;
my $FALSE = JSON::PP::false;

# ---------------------------------------------------------------------------
# Hilfsfunk
