#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "1fd17c6f368df2210f096f44a6318b2c8f662a8fe278a4b0393618837290163d", "source_sha256": "4112b3dbe78c8a495b73f6feaebe05ada553911d2e25f6bd1e2e4d704a6ac1b6", "target_language": "perl5"}
# generate-elevenlabs.mjs — portiert nach perl5
# Quelle: javascript, Onboarding@main:scripts/generate-elevenlabs.mjs
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use HTTP::Tiny;
use JSON::PP;
use File::Path qw(make_path);
use FindBin;
use Cwd qw(abs_path);

my $key = $ENV{ELEVENLABS_API_KEY};
my $voiceId = $ENV{ELEVENLABS_VOICE_ID} || "JBFqnCBsd6RMkjVDRZzb";
die "ELEVENLABS_API_KEY fehlt.\n" unless $key;
my $text = "Neun Projekte. Zwei Plattformen. Ein Ort, an dem Ideen verbunden und weiterentwickelt werden.";

my $json = JSON::PP->new->utf8;
my $body = $json->encode({
    text => $text,
    model_id => "eleven_multilingual_v2",
    voice_settings => {
        stability => 0.58,
        similarity_boost => 0.72,
        style => 0.18,
        use_speaker_boost => JSON::PP::true,
    },
});

my $url = "https://api.elevenlabs.io/v1/text-to-speech/$voiceId?output_format=mp3_44100_128";
my $http = HTTP::Tiny->new();
my $response = $http->post($url, {
    headers => {
        "xi-api-key" => $key,
        "Content-Type" => "application/json",
    },
    content => $body,
});

if (!$response->{success}) {
    die "ElevenLabs fehlgeschlagen: $response->{status}\n";
}

my $base_dir = abs_path($FindBin::Bin);
my $audio_dir = "$base_dir/../public/audio";
make_path($audio_dir);

my $mp3_path = "$base_dir/../public/audio/project-narration.mp3";
open(my $mp3_fh, '>:raw', $mp3_path) or die "Cannot open $mp3_path: $!";
print $mp3_fh $response->{content};
close($mp3_fh) or die "Cannot close $mp3_path: $!";

my $json
