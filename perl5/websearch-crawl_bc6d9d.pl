#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "6ecc293945f2e331a9cf05fe86913ce8c02a26149663bed7b630d1098e683bed", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "perl5"}
# websearch-crawl.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
# auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use File::Path qw(make_path);
use HTTP::Tiny;
use JSON::PP;
use POSIX qw(strftime);

# Web-Suchskript: Website-Crawling mit Firecrawl
# Verwendung: ./websearch-crawl.pl <URL> [OUTPUT_DIR]

my $website_url = $ARGV[0] // '';
my $output_dir  = defined $ARGV[1] ? $ARGV[1] : './crawled';

sub read_fallback_api_key {
    my $home = $ENV{HOME};
    if (!defined $home || $home eq '') {
        my @pw = getpwuid($<);
        $home = $pw[7] if @pw;
    }
    return '' if !defined $home || $home eq '';

    my $env_file = "$home/.openclaw/openclaw.env";
    open my $fh, '<', $env_file or return '';

    my @values;
    while (my $line = <$fh>) {
        next if $line !~ /OPENROUTER/;
        my @fields = split /"/, $line, -1;
        push @values, $fields[1] // '';
    }
    close $fh;

    return join "\n", @values;
}

my $api_key = $ENV{FIRECRAWL_API_KEY};
$api_key = read_fallback_api_key() if !defined $api_key || $api_key eq '';

if ($website_url eq '') {
    print "Verwendung: $0 <URL> [OUTPUT_DIR]\n";
    exit 1;
}

eval { make_path($output_dir) };
warn $@ if $@;

print "Crawling $website_url...\n";

my $json = JSON::PP->new;
my $http = HTTP::Tiny->new;
my $authorization = "Bearer $api_key";

sub request_body {
    my ($method, $url, $options) = @_;
    my $response = $http->request($method, $url, %{$options // {}});
    return '' if $response->{status} == 599;
    return $response->{content} // '';
}

sub decode_json {
    my ($text) = @_;
    my $value = eval { $json->decode($text) };
    return (0, undef) if $@;
    return (1, $value);
}

sub jq_raw_value {
    my ($value) = @_;
    return 'null' if !defined $value;
    return $value if !ref $value;
    return $json->encode($value);
}

my $crawl_request = $json->encode({
    url           => $website_url,
    limit         => 100,
    scrapeOptions => { formats => ['markdown'] },
});

my $crawl_response = request_body(
    'POST',
    'https://api.firecrawl.dev/v1/crawl',
    {
        headers => {
            'Authorization' => $authorization,
            'Content-Type'  => 'application/json',
        },
        content => $crawl_request,
    },
);

my ($crawl_valid, $crawl_data) = decode_json($crawl_response);
my $crawl_id = '';
if ($crawl_valid && ref($crawl_data) eq 'HASH'
    && defined $crawl_data->{id}) {
    $crawl_id = jq_raw_value($crawl_data->{id});
}

if ($crawl_id eq '') {
    print "Fehler: Crawl konnte nicht gestartet werden\n";
    if ($crawl_valid) {
        print $json->pretty->canonical->encode($crawl_data);
    }
    exit 1;
}

print "Crawl ID: $crawl_id\n";

# Status prüfen
while (1) {
    my $status_response = request_body(
        'GET',
        "https://api.firecrawl.dev/v1/crawl/$crawl_id",
        {
            headers => {
                'Authorization' => $authorization,
            },
        },
    );

    my ($status_valid, $status_data) = decode_json($status_response);
    my $status = 'unknown';
    if ($status_valid && ref($status_data) eq 'HASH'
        && defined $status_data->{status}) {
        $status = jq_raw_value($status_data->{status});
    }

    print "Status: $status\n";

    if ($status eq 'completed') {
        my $date = strftime('%Y%m%d', localtime);
        my $filename = "$output_dir/${date}_crawl.json";
        my $content = $status_response;
        $content =~ s/\n+\z//;
        if (open my $fh, '>', $filename) {
            print {$fh} "$content\n";
            close $fh;
        } else {
            warn "Kann $filename nicht schreiben: $!\n";
        }
        print "Gespeichert in $output_dir\n";
        last;
    } elsif ($status eq 'failed') {
        print "Crawl fehlgeschlagen\n";
        exit 1;
    }

    sleep 5;
}
