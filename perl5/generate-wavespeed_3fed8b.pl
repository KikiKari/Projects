#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "7f963db103ecde5c674d936c81ca9d2257c018860df85b5ba4373b891bd14347", "source_sha256": "3fed8b6be2b9b8639b55bcaf18c09c0395ac005ab02c27f2dff26ca20b5d5825", "target_language": "perl5"}
# generate-wavespeed.mjs — portiert nach perl5
# Quelle: javascript, Onboarding@main:scripts/generate-wavespeed.mjs
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

use FindBin;
use File::Basename qw(basename);
use File::Path qw(make_path);
use File::Spec;
use HTTP::Tiny;
use JSON::PP qw(decode_json);
use MIME::Base64 qw(encode_base64);

binmode STDOUT, ':encoding(UTF-8)';

my $key = $ENV{WAVESPEED_API_KEY};
die "WAVESPEED_API_KEY fehlt.\n" unless $key;

my $script_dir = $FindBin::Bin;
my $media_dir = File::Spec->catdir($script_dir, '..', 'media-production');
my $public_dir = File::Spec->catdir($script_dir, '..', 'public', 'media');
my $raw_dir = File::Spec->catdir($media_dir, 'raw');
my $jobs_path = File::Spec->catfile($media_dir, 'wavespeed-jobs.json');
my $result_path = File::Spec->catfile($media_dir, 'wavespeed-results.json');

my $jobs = decode_json(read_file($jobs_path));
make_path($raw_dir);
make_path($public_dir);

my $log = [];
if (-e $result_path) {
    $log = decode_json(read_file($result_path));
}

my $json_encoder = JSON::PP->new->utf8->pretty->indent_length(2);
my $http = HTTP::Tiny->new;

for my $job (@$jobs) {
    my $raw_path = File::Spec->catfile($raw_dir, "$job->{id}.png");
    my $target_path = File::Spec->catfile($public_dir, "$job->{output}.png");
    my $output_name = basename($target_path);

    if (-e $raw_path) {
        my $already_logged = 0;
        for my $entry (@$log) {
            if (defined $entry->{id} && defined $job->{id} && $entry->{id} eq $job->{id}) {
                $already_logged = 1;
                last;
            }
        }

        if (!$already_logged) {
            push @$log, {
                id             => $job->{id},
                requestId      => 'completed-before-resume',
                model          => 'google/nano-banana-2/edit',
                resolution     => '4k',
                plannedCostUsd => 0.14,
                output         => $output_name,
            };
            write_file($result_path, $json_encoder->encode($log));
        }

        print "Übersprungen: $job->{id} ist bereits vorhanden.\n";
        next;
    }

    my @images;
    for my $image (@{$job->{images}}) {
        if ($image =~ /^https?:|^data:/) {
            push @images, $image;
        } else {
            my $image_path = File::Spec->catfile($script_dir, '..', $image);
            my $bytes = read_file($image_path);
            push @images, 'data:image/png;base64,' . encode_base64($bytes, '');
        }
    }

    my $request_body = $json_encoder->encode({
        prompt                => $job->{prompt},
        images                => \@images,
        aspect_ratio          => $job->{aspectRatio},
        resolution            => '4k',
        output_format         => 'png',
        enable_web_search     => JSON::PP::false,
        enable_image_search   => JSON::PP::false,
        enable_sync_mode      => JSON::PP::false,
        enable_base64_output  => JSON::PP::false,
    });

    my $response = $http->request(
        'POST',
        'https://api.wavespeed.ai/api/v3/google/nano-banana-2/edit',
        {
            headers => {
                Authorization  => "Bearer $key",
                'Content-Type' => 'application/json',
            },
            content => $request_body,
        },
    );

    if (!$response->{success}) {
        die "WaveSpeed submit fehlgeschlagen: $response->{status} $response->{content}\n";
    }

    my $submitted = decode_json($response->{content});
    my $request_id;
    if (ref($submitted->{data}) eq 'HASH' && defined $submitted->{data}{id}) {
        $request_id = $submitted->{data}{id};
    } else {
        $request_id = $submitted->{id};
    }

    my $result;
    for (my $attempt = 0; $attempt < 90; $attempt += 1) {
        sleep 4;

        my $poll = $http->request(
            'GET',
            "https://api.wavespeed.ai/api/v3/predictions/$request_id/result",
            {
                headers => {
                    Authorization => "Bearer $key",
                },
            },
        );

        $result = decode_json($poll->{content});
        my $status = ref($result->{data}) eq 'HASH' ? $result->{data}{status} : undef;

        last if defined $status && $status eq 'completed';
        die "WaveSpeed job fehlgeschlagen: $job->{id}\n"
            if defined $status && $status eq 'failed';
    }

    my $url;
    if (ref($result->{data}) eq 'HASH'
        && ref($result->{data}{outputs}) eq 'ARRAY'
        && @{$result->{data}{outputs}}) {
        $url = $result->{data}{outputs}[0];
    }
    die "Kein Output für $job->{id}\n" unless $url;

    my $download = $http->request('GET', $url);
    my $bytes = $download->{content};

    write_file($raw_path, $bytes);
    write_file($target_path, $bytes);

    push @$log, {
        id             => $job->{id},
        requestId      => $request_id,
        model          => 'google/nano-banana-2/edit',
        resolution     => '4k',
        plannedCostUsd => 0.14,
        output         => $output_name,
    };

    write_file($result_path, $json_encoder->encode($log));
    print "Abgeschlossen: $job->{id}\n";
}

write_file($result_path, $json_encoder->encode($log));
printf "WaveSpeed abgeschlossen: %d Assets, geplante Basiskosten \$%.2f.\n",
    scalar(@$log), scalar(@$log) * 0.14;

sub read_file {
    my ($path) = @_;
    open my $fh, '<:raw', $path or die "Kann $path nicht lesen: $!\n";
    local $/;
    my $content = <$fh>;
    close $fh or die "Kann $path nicht schliessen: $!\n";
    return $content;
}

sub write_file {
    my ($path, $content) = @_;
    open my $fh, '>:raw', $path or die "Kann $path nicht schreiben: $!\n";
    print {$fh} $content or die "Kann $path nicht schreiben: $!\n";
    close $fh or die "Kann $path nicht schliessen: $!\n";
}
