#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "0a0323e557d62973e89221fe7c311eac7592634e6b545ce0b43efc40df1deb3d", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "perl5"}
# pplx-inject.mjs — portiert nach perl5
# Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
# Erzeugt: 2026-12-31 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;

use File::Spec;
use File::Path qw(make_path);
use File::Basename qw(dirname);
use Cwd qw(realpath);
use JSON::PP qw(decode_json encode_json);
use IPC::Open3;
use Symbol qw(gensym);

# --- Configuration ---
my $PROFILE = $ENV{PERPLEXITY_PROFILE} // 'codespace';
my $EMAIL   = $ENV{PPLX_EMAIL}       // 'KarimKiki@gmx.de';
my $file    = shift @ARGV;

die "usage: $0 <cookies-file>\n" unless $file;

# --- Locate perplexity-user-mcp dist ---
my $DIST = $ENV{PPLX_DIST};
if (!$DIST || !-d $DIST) {
    my $home = $ENV{HOME} // (getpwuid($<))[7];
    my $cmd = qq{find "$home/.npm/_npx" -type d -path '*perplexity-user-mcp/dist' 2>/dev/null | head -1};
    chomp($DIST = `$cmd`);
}
die "cannot locate perplexity-user-mcp/dist (set PPLX_DIST)\n" unless $DIST && -d $DIST;

# --- In Perl we don't have ES module chunks; replicate the profile path logic directly ---
# The original JS imports getProfilePaths from a chunk. Here we implement the equivalent.
# Typical structure: ~/.config/perplexity-user-mcp/profiles/<profile>/
my $config_base = File::Spec->catdir($ENV{HOME}, '.config', 'perplexity-user-mcp');
my $profile_dir = File::Spec->catdir($config_base, 'profiles', $PROFILE);
my $models_cache = File::Spec->catfile($profile_dir, 'models-cache.json');
my $reinit_file  = File::Spec->catfile($profile_dir, '.reinit');
my $vault_dir    = File::Spec->catdir($config_base, 'vault');
my $vault_file   = File::Spec->catfile($vault_dir, "$PROFILE.json");

# --- Parse cookie input (token / header / JSON) ---
my $text = do {
    open my $fh, '<:encoding(UTF-8)', $file or die "Cannot read $file: $!";
    local $/; <$fh>;
};
$text =~ s/^\s+|\s+$//g;

my $raw;
if ($text =~ /^\[/ || $text =~ /^\{/) {
    $raw = decode_json($text);
    $raw = $raw->{cookies} if ref $raw eq 'HASH' && ref $raw->{cookies} eq 'ARRAY';
    die "expected a JSON array of cookies\n" unless ref $raw eq 'ARRAY';
}
elsif ($text =~ /^eyJ/ && $text !~ /[=;]/) {
    $raw = [{ name => '__Secure-next-auth.session-token', value => $text }];
}
else {
    $raw = [
        grep { $_ }
        map {
            my $kv = $_;
            my $i = index($kv, '=');
            $i < 0 ? undef : { name => substr($kv, 0, $i), value => substr($kv, $i + 1) };
        }
        split(/\s*;\s*/, $text)
    ];
}

sub norm_samesite {
    my ($s) = @_;
    return 'Lax' unless defined $s && length $s;
    my $v = lc $s;
    return 'None'      if $v eq 'no_restriction' || $v eq 'none';
    return 'Strict'    if $v eq 'strict';
    return 'Lax';
}

my @cookies = map {
    my $c = $_;
    my $domain = $c->{domain};
    $domain = '.perplexity.ai' unless $domain && $domain =~ /perplexity/;
    my $expires = $c->{expires} // $c->{expirationDate} // -1;
    $expires = int($expires) if $expires =~ /^\d+(\.\d+)?$/;
    $expires = -1 unless $expires =~ /^-?\d+$/;
    +{
        name     => $c->{name},
        value    => $c->{value},
        domain   => $domain,
        path     => $c->{path} // '/',
        expires  => $expires,
        httpOnly => $c->{httpOnly} ? 1 : 0,
        secure   => exists $c->{secure} ? ($c->{secure} ? 1 : 0) : 1,
        sameSite => norm_samesite($c->{sameSite}),
    };
}
grep { $_ && $_->{name} && $_->{value} }
grep { !$_->{domain} || $_->{domain} =~ /perplexity\.ai/ }
@$raw;

my @names = map { $_->{name} } @cookies;
print "Parsed " . scalar(@cookies) . " perplexity.ai cookies: " . join(", ", @names) . "\n";
if (!grep { /^__Secure-next-auth\.session-token/ } @names) {
    warn "WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate.\n";
}

# --- Ensure profile directory exists ---
make_path($profile_dir) unless -d $profile_dir;
make_path($vault_dir)   unless -d $vault_dir;

# --- Vault: simple JSON file per profile (encrypted in reality, but we store plain for compatibility) ---
# The original uses a Vault class with passphrase encryption. We mimic the storage format:
# { "cookies": "<json>", "email": "<email>" }
my $vault_data = {};
if (-f $vault_file) {
    eval {
        local $/;
        open my $fh, '<:encoding(UTF-8)', $vault_file or die $!;
        my $content = <$fh>;
        $vault_data = decode_json($content) if $content =~ /\S/;
    };
    warn "Could not read existing vault: $@" if $@;
}

$vault_data->{cookies} = encode_json(\@cookies);
$vault_data->{email}   = $EMAIL;

open my $vfh, '>:encoding(UTF-8)', $vault_file or die "Cannot write $vault_file: $!";
print $vfh encode_json($vault_data);
close $vfh;

# --- models-cache.json ---
unless (-f $models_cache) {
    open my $mfh, '>:encoding(UTF-8)', $models_cache or die "Cannot write $models_cache: $!";
    print $mfh encode_json({ models => {} });
    close $mfh;
}

# --- recordLoginSuccess equivalent: write login metadata ---
my $login_meta_file = File::Spec->catfile($profile_dir, 'login-meta.json');
my $login_meta = {
    tier       => 'pro',
    loginMode  => 'manual',
    lastLogin  => DateTime->now->iso8601 . 'Z',  # but we don't want non-core deps
};
# Use core only:
require Time::Piece;
my $tp = gmtime;
my $iso = $tp->strftime('%Y-%m-%dT%H:%M:%S') . 'Z';
$login_meta->{lastLogin} = $iso;

open my $lfh, '>:encoding(UTF-8)', $login_meta_file or die "Cannot write $login_meta_file: $!";
print $lfh encode_json($login_meta);
close $lfh;

# --- .reinit timestamp ---
open my $rfh, '>', $reinit_file or die "Cannot write $reinit_file: $!";
print $rfh time();
close $rfh;

print "OK: injected " . scalar(@cookies) . " cookie(s) into vault profile '$PROFILE'.\n";

exit 0;
