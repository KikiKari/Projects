#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "c497d400964ca8e2ea91f4348a9a04243f320888472ea65e3555aac5362402c1", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "perl5"}
# verify-downloads.py — portiert nach perl5
# Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use Digest::SHA qw(sha256_hex);
use File::Basename qw(dirname);
use File::Spec;
use Getopt::Long qw(GetOptions);
use HTTP::Tiny;
use IO::Uncompress::Unzip qw($UnzipError);
use JSON::PP ();

my ($base_url, $report_path);
GetOptions(
    'base-url=s' => \$base_url,
    'report=s'   => \$report_path,
) or die "Usage: $0 --base-url URL --report PATH\n";
die "Usage: $0 --base-url URL --report PATH\n"
    unless defined $base_url && defined $report_path && !@ARGV;

my $script_path = abs_path($0);
die "Cannot resolve script path: $0\n" unless defined $script_path;
my $root = dirname(dirname($script_path));

my $checksum_path = File::Spec->catfile(
    $root, 'public', 'downloads', 'tiktok-live-companion-0.8.2-SHA256.txt'
);
my $downloads_dir = File::Spec->catdir($root, 'public', 'downloads');

sub read_bytes {
    my ($path) = @_;
    open my $fh, '<:raw', $path or die "Cannot read $path: $!\n";
    local $/;
    my $data = <$fh>;
    close $fh or die "Cannot close $path: $!\n";
    return defined $data ? $data : '';
}

sub write_bytes {
    my ($path, $data) = @_;
    open my $fh, '>:raw', $path or die "Cannot write $path: $!\n";
    print {$fh} $data or die "Cannot write $path: $!\n";
    close $fh or die "Cannot close $path: $!\n";
}

my $checksum_text = read_bytes($checksum_path);
my @lines = split /\r\n|\n|\r/, $checksum_text;
my @results;
my $http = HTTP::Tiny->new(timeout => 30);
my $json = JSON::PP->new->ascii;

for my $line (@lines) {
    next if $line eq '' && $checksum_text =~ /\n\z/ && !@results && !defined $line;
    my $separator = index($line, '  ');
    die "Invalid checksum line: $line\n" if $separator < 0;

    my $expected = substr($line, 0, $separator);
    my $name = substr($line, $separator + 2);
    my $url = $base_url;
    $url =~ s{/+\z}{};
    $url .= '/downloads/' . $name;

    my $response = $http->get($url);
    die "HTTP request failed for $url: $response->{status} $response->{reason}\n"
        unless $response->{success};
    my $data = $response->{content};

    my $actual = sha256_hex($data);
    my $committed = read_bytes(File::Spec->catfile($downloads_dir, $name));
    die "HTTP artifact mismatch: $name\n"
        if $actual ne $expected || $data ne $committed;

    my $archive = IO::Uncompress::Unzip->new(\$data)
        or die "Cannot open archive $name: $UnzipError\n";
    my %members;
    while (1) {
        my $next = $archive->nextStream();
        last unless $next;

        my $header = $archive->getHeaderInfo();
        my $member_name = $header->{Name};
        my $contents = '';
        while (1) {
            my $buffer = '';
            my $count = $archive->read($buffer);
            die "Corrupt archive: $name\n"
                unless defined($count) && $count >= 0;
            last if $count == 0;
            $contents .= $buffer;
        }
        $members{$member_name} = $contents
            if defined($member_name) && !exists $members{$member_name};
    }

    if (index($name, '-extension-') >= 0) {
        die "Corrupt archive: $name\n" unless exists $members{'manifest.json'};
        my $manifest = eval { JSON::PP->new->utf8->decode($members{'manifest.json'}) };
        die "Wrong extension version\n"
            unless ref($manifest) eq 'HASH'
                && defined($manifest->{version})
                && $manifest->{version} eq '0.8.2';

        for my $source (qw(background.js content.js sidepanel.js sidepanel.html)) {
            my $source_path = File::Spec->catfile(
                $root, '..', 'plugin-source', 'browser-extension', $source
            );
            die "Extension source mismatch: $source\n"
                unless exists($members{$source})
                    && $members{$source} eq read_bytes($source_path);
        }
    }

    push @results, {
        name     => $name,
        sha256   => $actual,
        bytes    => length($data),
        verified => JSON::PP::true,
    };
}

sub json_string {
    return $json->encode($_[0]);
}

my $results_json = "[\n";
for my $i (0 .. $#results) {
    my $item = $results[$i];
    $results_json .= "  {\n";
    $results_json .= '    "name": ' . json_string($item->{name}) . ",\n";
    $results_json .= '    "sha256": ' . json_string($item->{sha256}) . ",\n";
    $results_json .= '    "bytes": ' . $item->{bytes} . ",\n";
    $results_json .= '    "verified": true' . "\n";
    $results_json .= '  }' . ($i < $#results ? ",\n" : "\n");
}
$results_json .= "]";

my $report_json = "{\n";
$report_json .= '  "base_url": ' . json_string($base_url) . ",\n";
$report_json .= '  "artifacts": ' . $results_json =~ s/^/  /mgr;
$report_json .= "\n}";

write_bytes($report_path, $report_json);
print $results_json, "\n";
