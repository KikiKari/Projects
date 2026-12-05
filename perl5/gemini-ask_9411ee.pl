#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "bbebc385677ce13681c9c89abb82ec109f735df48994e8f36d96c76ca730e5c5", "source_sha256": "9411ee01f75190a7b3bf9f276fc6bb624d2c943629885c1ddfc9f71a0039070e", "target_language": "perl5"}
# gemini-ask.js — portiert nach perl5
# Quelle: javascript, OpenClaw@gateway1:scripts/gemini-ask.js
# auch in: OpenClaw@gateway2:scripts/gemini-ask.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use JSON::PP;
use HTTP::Tiny;
use Encode qw(decode);

my $DEFAULT_MODEL = $ENV{GEMINI_MODEL} || 'gemini-pro';

sub main {
    # API-Schluessel pruefen
    if (!$ENV{GEMINI_API_KEY}) {
        print STDERR "Error: GEMINI_API_KEY environment variable is required\n";
        exit 1;
    }

    # Argumente parsen
    my $prompt       = '';
    my $model_name   = $DEFAULT_MODEL;
    my @args         = @ARGV;

    # --model / -m
    my $model_index = -1;
    for my $i (0 .. $#args) {
        if ($args[$i] eq '--model' || $args[$i] eq '-m') {
            $model_index = $i;
            last;
        }
    }
    if ($model_index != -1 && defined $args[$model_index + 1]) {
        $model_name = $args[$model_index + 1];
        splice(@args, $model_index, 2);
    }

    # --system / -s (System-Prompt)
    my $system_prompt = '';
    my $system_index  = -1;
    for my $i (0 .. $#args) {
        if ($args[$i] eq '--system' || $args[$i] eq '-s') {
            $system_index = $i;
            last;
        }
    }
    if ($system_index != -1 && defined $args[$system_index + 1]) {
        $system_prompt = $args[$system_index + 1];
        splice(@args, $system_index, 2);
    }

    my $file_index = -1;
    for my $i (0 .. $#args) {
        if ($args[$i] eq '--file' || $args[$i] eq '-f') {
            $file_index = $i;
            last;
        }
    }
    if ($file_index != -1) {
        my $file_path = $args[$file_index + 1];
        if (!defined $file_path) {
            print STDERR "Error: No file specified\n";
            exit 1;
        }
        open(my $fh, '<:encoding(UTF-8)', $file_path)
            or do {
                print STDERR "Error: Cannot read file '$file_path': $!\n";
                exit 1;
            };
        local $/;
        $prompt = <$fh>;
        close $fh;
        # --file und Pfad aus den Argumenten entfernen
        splice(@args, $file_index, 2);
    }
    elsif (@args > 0) {
        $prompt = join(' ', @args);
    }
    elsif (!-t STDIN) {
        # Von stdin lesen
        local $/;
        my $raw = <STDIN>;
        $prompt = defined $raw ? decode('UTF-8', $raw) : '';
    }

    if ($prompt !~ /\S/) {
        print STDERR "Error: No prompt provided\n";
        print STDERR "Usage: gemini-ask \"your question\"\n";
        print STDERR "       gemini-ask --model gemini-pro \"your question\"\n";
        print STDERR "       echo \"your question\" | gemini-ask\n";
        exit 1;
    }

    my $ok = eval {
        my $http = HTTP::Tiny->new(timeout => 120, verify_SSL => 1);
        my $url  = "https://generativelanguage.googleapis.com/v1beta/models/$model_name:generateContent?key=$ENV{GEMINI_API_KEY}";

        my @contents;
        if ($system_prompt) {
            # Chat mit System-Prompt
            push @contents, { role => 'user',  parts => [{ text => $system_prompt }] };
            push @contents, { role => 'model', parts => [{ text => 'Understood. I will follow that instruction.' }] };
        }
        push @contents, { role => 'user', parts => [{ text => $prompt }] };

        my $body = {
            contents         => \@contents,
            generationConfig => {
                maxOutputTokens => 8192,
                temperature     => 0.7,
                topP            => 0.95,
            },
        };

        my $json = JSON::PP->new->utf8->encode($body);
        my $res  = $http->post($url, {
            headers => { 'Content-Type' => 'application/json' },
            content => $json,
        });

        my $content = $res->{content};
        if (!$res->{success}) {
            my $msg = "$res->{status} $res->{reason}";
            if (defined $content && length $content) {
                my $err = eval { JSON::PP->new->utf8->decode($content) };
                if ($err && ref $err eq 'HASH' && $err->{error} && $err->{error}{message}) {
                    $msg = $err->{error}{message};
                }
            }
            die "Error: $msg\n";
        }

        my $data = JSON::PP->new->utf8->decode($content);
        my $text = '';
        if ($data->{candidates} && @{ $data->{candidates} }) {
            my $cand = $data->{candidates}[0];
            if ($cand->{content} && $cand->{content}{parts}) {
                for my $part (@{ $cand->{content}{parts} }) {
                    $text .= $part->{text} if defined $part->{text};
                }
            }
        }

        print $text, "\n";
        1;
    };

    if (!$ok) {
        my $err = $@;
        chomp $err;
        print STDERR "$err\n";
        if ($err =~ /API key/) {
            print STDERR "Make sure GEMINI_API_KEY is set correctly\n";
        }
        exit 1;
    }
}

main();
