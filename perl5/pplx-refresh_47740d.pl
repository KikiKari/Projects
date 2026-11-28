#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "1ec95235107944b7fe3d8a7c1d719ae9f736ae6135eb90a0fb7fc134db1ec29c", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "perl5"}
# pplx-refresh.sh — portiert nach perl5
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Basename;
use Cwd qw(abs_path);
use JSON;

# Refresh the codespace Perplexity session from a locally-exported cookie.
#
# Usage:
#   ./pplx-refresh.sh [cookie-file]
#
# cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
# __Secure-next-auth.session-token value (raw), or the whole Cookie header,
# or a JSON cookie export, into that file first.
#
# Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
#        -> trigger reinit -> verify authenticated.

my $here = dirname(abs_path($0));
my $cfg = $ENV{'PERPLEXITY_CONFIG_DIR'} // "$ENV{'HOME'}/.perplexity-mcp";
my $profile = $ENV{'PERPLEXITY_PROFILE'} // 'codespace';
my $cookie_file = $ARGV[0] // "$ENV{'HOME'}/pplx-cookies.txt";

if (!-s $cookie_file) {
    print STDERR "✗ Cookie file empty/missing: $cookie_file\n";
    print STDERR "  Export __Secure-next-auth.session-token from your local browser\n";
    print STDERR "  (DevTools → Application → Cookies → www.perplexity.ai) into that file.\n";
    exit 1;
}

# 1. ensure the extension daemon has a usable browser (idempotent)
system("bash", "$here/pplx-setup.sh");
die "Setup failed: $?" if $?;

# 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
my $lock = "$cfg/daemon.lock";
if (!-f $lock) {
    print STDERR "✗ no daemon.lock at $lock — is the extension running?\n";
    exit 1;
}

open my $fh, '<', $lock or die "Cannot open $lock: $!";
my $json_text = do { local $/; <$fh> };
close $fh;
my $data = decode_json($json_text);
my $pid = $data->{'pid'};

if (!kill(0, $pid)) {
    print STDERR "✗ daemon pid $pid not running\n";
    exit 1;
}

open my $environ_fh, '<', "/proc/$pid/environ" or die "Cannot open environ: $!";
my $env_content;
{
    local $/;
    $env_content = <$environ_fh>;
}
close $environ_fh;

my @env_vars = split /\0/, $env_content;
my ($pass) = map { s/^PERPLEXITY_VAULT_PASSPHRASE=//r } grep /^PERPLEXITY_VAULT_PASSPHRASE=/, @env_vars;

if (!$pass) {
    print STDERR "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env\n";
    exit 1;
}

# 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
my $dist = `find "$ENV{'HOME'}/.npm/_npx" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1`;
chomp $dist;

if (!$dist) {
    system("npx -y perplexity-user-mcp --version >/dev/null 2>&1");
    $dist = `find "$ENV{'HOME'}/.npm/_npx" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1`;
    chomp $dist;
}

# 4. inject
$ENV{'PERPLEXITY_VAULT_PASSPHRASE'} = $pass;
$ENV{'PERPLEXITY_CONFIG_DIR'} = $cfg;
$ENV{'PERPLEXITY_PROFILE'} = $profile;
$ENV{'PPLX_DIST'} = $dist;
system("node", "$here/pplx-inject.mjs", $cookie_file);
die "Inject failed: $?" if $?;

# 5. trigger daemon reinit
my $reinit_file = "$cfg/profiles/$profile/.reinit";
open my $rfh, '>', $reinit_file or die "Cannot write to $reinit_file: $!";
print $rfh time();
close $rfh;
print "→ reinit triggered, waiting for daemon...\n";

# 6. verify
my $stat = "$cfg/profiles/$profile/daemon-status.json";
for my $i (1..20) {
    sleep(1.5);
    my $auth;
    my $tier;
    eval {
        open my $sfh, '<', $stat or die "Cannot open $stat: $!";
        my $status_text = do { local $/; <$sfh> };
        close $sfh;
        my $status_data = decode_json($status_text);
        $auth = $status_data->{'authenticated'};
        $tier = $status_data->{'tier'};
    };
    if (defined $auth && $auth eq 'True') {
        print "✅ authenticated — tier: $tier\n";
        exit 0;
    }
}
print "⚠️  not authenticated yet. Check: tail -20 $cfg/daemon.log\n";
exit 1;
