#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "8afaab49a4c1edeeb26b69517a40259c864d8c6f6b97015a49264e3ea4a93e8b", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "perl5"}
# update_readme_stats.py — portiert nach perl5
# Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

use HTTP::Tiny;
use JSON::PP qw(decode_json);

binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

my $API_BASE = 'https://clawhub.ai/api/v1';
my $TOKEN = $ENV{CLAWHUB_TOKEN} // '';

my @SKILLS = (
    ['Cluster Gateway',            'cluster-gateway'],
    ['MCP Tool Utils',             'mcp-tool-utils'],
    ['Reports Creator',            'reports-creator'],
    ['Relay Node',                 'relay-node'],
    ['JSON Utils',                 'json-utils'],
    ['Log Collector',              'log-collector'],
    ['TikTok Live Monitor',        'tiktok-live-monitor'],
    ['Doc Scraper',                'doc-scraper'],
    ['Workspace Database Manager', 'workspace-database-manager'],
    ['Scripting Utils',            'scripting-utils'],
);

my $HTTP = HTTP::Tiny->new(timeout => 10);

sub fetch_skill {
    my ($slug) = @_;
    my %headers = (Accept => 'application/json');
    $headers{Authorization} = "Bearer $TOKEN" if $TOKEN;

    my $response = $HTTP->get("$API_BASE/skills/$slug", { headers => \%headers });
    die "HTTP request failed: $response->{status} $response->{reason}"
        unless $response->{success};

    return decode_json($response->{content});
}

sub parse_skill {
    my ($data) = @_;

    my $skill = $data->{skill} // {};
    my $stats = $skill->{stats} // {};
    my $latest_version = $data->{latestVersion} // {};
    my $version = $latest_version->{version} // '1.0.0';
    my $mod = $data->{moderation};

    my $downloads = exists $stats->{downloads} ? $stats->{downloads} : 0;

    my $security;
    if (!defined $mod) {
        $security = '✅ Pass';
    } elsif ($mod->{isMalwareBlocked}) {
        $security = '🚫 Blocked';
    } else {
        $security = '🔍 Review';
    }

    return {
        downloads => $downloads,
        version   => index($version, 'v') == 0 ? $version : "v$version",
        security  => $security,
    };
}

sub main {
    my %stats;
    my $errors = 0;

    for my $entry (@SKILLS) {
        my ($name, $slug) = @$entry;
        my $ok = eval {
            my $data = fetch_skill($slug);
            my $skill_stats = parse_skill($data);
            $stats{$slug} = $skill_stats;
            print "  OK  $slug: $skill_stats->{downloads} downloads, "
                . "$skill_stats->{version}, $skill_stats->{security}\n";
            1;
        };

        unless ($ok) {
            my $error = $@;
            $error =~ s/\s+\z//;
            print STDERR "  ERR $slug: $error\n";
            $errors++;
        }
    }

    unless (%stats) {
        print STDERR "No data fetched — aborting.\n";
        return 1;
    }

    open my $readme_in, '<:encoding(UTF-8)', 'README.md'
        or die "Cannot open README.md: $!";
    local $/;
    my $content = <$readme_in>;
    close $readme_in or die "Cannot close README.md: $!";

    for my $entry (@SKILLS) {
        my ($name, $slug) = @$entry;
        next unless exists $stats{$slug};

        my $downloads = $stats{$slug}{downloads};
        my $pattern = qr/(\|\s*\[?\Q$name\E\]?[^|]*\|[^|]*\|)\s*\d+\s*(\|)/i;
        my $new_content = $content;
        $new_content =~ s/$pattern/$1 . " $downloads " . $2/ige;

        if ($new_content ne $content) {
            $content = $new_content;
            print "  Updated: $name -> $downloads\n";
        }
    }

    open my $readme_out, '>:encoding(UTF-8)', 'README.md'
        or die "Cannot open README.md for writing: $!";
    print {$readme_out} $content;
    close $readme_out or die "Cannot close README.md: $!";

    print "Done: " . scalar(keys %stats) . " skills, $errors errors.\n";
    return 0;
}

exit main();
