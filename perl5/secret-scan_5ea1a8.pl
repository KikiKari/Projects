#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "1fef50e5c3f62571ebd1bed50cf9c2cd5eae678320832ce7dc12f010a4c43aa2", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "perl5"}
# secret-scan.mjs — portiert nach perl5
# Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use File::Find;
use File::Spec;
use Cwd 'abs_path';

my $root = abs_path(File::Spec->catdir(__FILE__, '..'));
my %skipped = map { $_ => 1 } (
    "node_modules",
    ".next",
    ".git",
    ".pytest_cache",
    "__pycache__",
    "media-production/raw",
    "media-production/private"
);
my @patterns = (
    qr/sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}/,
    qr/(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}/,
    qr/ELEVENLABS_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}/,
    qr/WAVESPEED_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}/
);
my %findings = ();

sub should_skip {
    my ($rel_path) = @_;
    
    return 1 if $rel_path eq '.env';
    return 1 if $rel_path =~ /^\.env\./ && $rel_path ne '.env.example';
    
    my @parts = split('/', $rel_path);
    for my $part (@parts) {
        return 1 if exists $skipped{$part};
    }
    
    for my $skip (keys %skipped) {
        return 1 if $rel_path eq $skip;
        return 1 if index($rel_path, "$skip/") == 0;
    }
    
    return 0;
}

sub check_file {
    my $file = $File::Find::name;
    my $rel_path = File::Spec->abs2rel($file, $root);
    
    return if should_skip($rel_path);
    
    if (-f $file && -s $file < 2_000_000) {
        open(my $fh, '<', $file) or return;
        my $content = do { local $/; <$fh> };
        close($fh);
        
        for my $pattern (@patterns) {
            if ($content =~ /$pattern/) {
                $findings{$rel_path} = 1;
                last;
            }
        }
    }
}

find(\&check_file, $root);

if (keys %findings) {
    print STDERR "Secret-Scan fehlgeschlagen: " . join(", ", sort keys %findings) . "\n";
    exit 1;
}

print "Secret-Scan bestanden.\n";
