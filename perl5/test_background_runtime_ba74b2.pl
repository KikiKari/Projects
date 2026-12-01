#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "becfadb24e9e0e165e100eacf1913e1a07b5e1c2862e1b5e3c4e84845d63c030", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "perl5"}
# test_background_runtime.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_background_runtime.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_background_runtime.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Test2::V0;
use File::Spec;
use File::Basename;
use lib File::Spec->catdir(dirname(__FILE__), '..', 'browser-extension');

# Execute the real service worker with an in-memory Chrome API. Fixtures contain
# synthetic data only; no browser profile, credentials or live traffic is read.
my $extension = File::Spec->rel2abs(File::Spec->catdir(dirname(__FILE__), '..', 'browser-extension'));
require File::Spec->catfile($extension, 'content-core.js');
require File::Spec->catfile($extension, 'export-privacy.js');

subtest '0PE-170: startup retry backs off, caps at three attempts and ignores stale documents' => sub {
  my $state = core::newEmbedSession("test", "creator", 1000);
  my $observe = sub {
    my ($now, $status, $documentId, $documentStartedAtMs) = @_;
    $documentId //= "a";
    $documentStartedAtMs //= 1000;
    my $result = core::advanceEmbedSession($state, { status => $status, documentId => $documentId, documentStartedAtMs => $documentStartedAtMs }, $now);
    $state = $result->{session};
    return $result->{action};
  };
  is(&$observe(2000, "server-error"), "none");
  is($state->{nextAttemptAtMs}, 4000);
  is(&$observe(3999, "server-error"), "none");
  is(&$observe(4000, "server-error"), "reload");
  is($state->{attempt}, 2);
  is(&$observe(5000, "playing"), "none");
  is($state->{phase}, "loading", "old document cannot complete a newer attempt");
  &$observe(6000, "unavailable", "b", 4500);
  is($state->{nextAttemptAtMs}, 10000);
  is(&$observe(10000, "unavailable", "b", 4500), "reload");
  &$observe(11000, "server-error", "c", 10500);
  is($state->{phase}, "failed");
  is($state->{attempt}, 3);
  is(&$observe(100000, "server-error", "c", 10500), "none");
};

subtest '0PE-170: playback before retry cancels it, while login/ended/gesture never reload' => sub {
  my $observation = sub {
    my $status = shift;
    return { status => $status, documentId => "a", documentStartedAtMs => 1000 };
  };
  my $initial = core::newEmbedSession("test", "creator", 1000);
  my $waiting = core::advanceEmbedSession($initial, &$observation("server-error"), 2000)->{session};
  my $recovered = core::advanceEmbedSession($waiting, &$observation("playing"), 3000);
  is($recovered->{session}->{phase}, "playing");
  is($recovered->{session}->{nextAttemptAtMs}, undef);
  for my $status ("login-required", "ended", "awaiting-gesture") {
    my $result = core::advanceEmbedSession($waiting, &$observation($status), 6000);
    is($result->{action}, "none");
    is($result->{session}->{nextAttemptAtMs}, undef);
  }
  is(core::advanceEmbedSession({ %$initial, phase => "cancelled" }, &$observation("server-error"), 100000)->{action}, "none");
  is(core::classifyEmbedObservation({ text => "Server error" }), "server-error");
  is(core::classifyEmbedObservation({ text => "LIVE is unavailable" }), "unavailable");
  is(core::classifyEmbedObservation({ text => "Melde dich an für das vollständige Erlebnis" }), "login-required");
  is(core::classifyEmbedObservation({ playing => 1, readyState => 4 }), "playing");
  is(core::classifyEmbedObservation({ paused => 1, readyState => 4 }), "awaiting-gesture");
};

done_testing();
