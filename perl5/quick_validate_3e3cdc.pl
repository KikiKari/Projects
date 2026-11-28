#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "0271e9214284107bba97a5bea395ef018a8440587070b7566c40e5db3e23d4df", "source_sha256": "3e3cdceba2daa893e260551c8c5f09937f94be1153307185c7fc7c24c0896750", "target_language": "perl5"}
# quick_validate.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/quick_validate.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/quick_validate.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use utf8;
use File::Slurp qw(read_file);
use File::Spec::Functions qw(catfile);

# Quick validation script for skills - minimal version

my $MAX_SKILL_NAME_LENGTH = 64;

sub _extract_frontmatter {
    my ($content) = @_;
    my @lines = split /\n/, $content;
    return undef unless @lines && $lines[0] =~ /^\s*---\s*$/;
    for my $i (1 .. $#lines) {
        if ($lines[$i] =~ /^\s*---\s*$/) {
            return join("\n", @lines[1..$i-1]);
        }
    }
    return undef;
}

sub _parse_simple_frontmatter {
    my ($frontmatter_text) = @_;
    my %parsed;
    my $current_key;
    for my $raw_line (split /\n/, $frontmatter_text) {
        my $stripped = $raw_line;
        $stripped =~ s/^\s+|\s+$//g;
        next if !$stripped || $stripped =~ /^#/;
        my $is_indented = substr($raw_line, 0, 1) =~ /^\s/;
        if ($is_indented) {
            return undef unless defined $current_key;
            my $current_value = $parsed{$current_key};
            $parsed{$current_key} = $current_value ? "$current_value\n$stripped" : $stripped;
            next;
        }
        return undef unless $stripped =~ /:/;
        my ($key, $value) = split /:/, $stripped, 2;
        $key =~ s/^\s+|\s+$//g;
        $value =~ s/^\s+|\s+$//g;
        return undef unless $key;
        if (($value =~ /^".*"$/ || $value =~ /^'.*'$/) && length($value) >= 2) {
            $value = substr($value, 1, length($value)-2);
        }
        $parsed{$key} = $value;
        $current_key = $key;
    }
    return \%parsed;
}

sub validate_skill {
    my ($skill_path) = @_;
    $skill_path =~ s/\/$//; # Remove trailing slash if present
    my $skill_md = catfile($skill_path, "SKILL.md");
    
    unless (-f $skill_md) {
        return (0, "SKILL.md not found");
    }

    my $content;
    eval {
        $content = read_file($skill_md, binmode => ':utf8');
    };
    if ($@) {
        chomp(my $error = $@);
        return (0, "Could not read SKILL.md: $error");
    }

    my $frontmatter_text = _extract_frontmatter($content);
    unless (defined $frontmatter_text) {
        return (0, "Invalid frontmatter format");
    }

    my $frontmatter;
    eval {
        require YAML::XS;
        $frontmatter = YAML::XS::Load($frontmatter_text);
        unless (ref($frontmatter) eq 'HASH') {
            die "Frontmatter must be a YAML dictionary";
        }
    };
    if ($@) {
        # Fallback to simple parser
        $frontmatter = _parse_simple_frontmatter($frontmatter_text);
        unless (defined $frontmatter) {
            return (0, "Invalid YAML in frontmatter: unsupported syntax without YAML module installed");
        }
    }

    my %allowed_properties = map { $_ => 1 } qw(name description license allowed-tools metadata);
    my @unexpected_keys = grep { !$allowed_properties{$_} } keys %$frontmatter;
    if (@unexpected_keys) {
        my $allowed = join(", ", sort keys %allowed_properties);
        my $unexpected = join(", ", sort @unexpected_keys);
        return (0, "Unexpected key(s) in SKILL.md frontmatter: $unexpected. Allowed properties are: $allowed");
    }

    unless (exists $frontmatter->{name}) {
        return (0, "Missing 'name' in frontmatter");
    }
    unless (exists $frontmatter->{description}) {
        return (0, "Missing 'description' in frontmatter");
    }

    my $name = $frontmatter->{name};
    if (ref($name)) {
        return (0, "Name must be a string, got " . ref($name));
    }
    $name =~ s/^\s+|\s+$//g;
    if ($name) {
        if ($name !~ /^[a-z0-9-]+$/) {
            return (0, "Name '$name' should be hyphen-case (lowercase letters, digits, and hyphens only)");
        }
        if ($name =~ /^-/ || $name =~ /-$/ || $name =~ /--/) {
            return (0, "Name '$name' cannot start/end with hyphen or contain consecutive hyphens");
        }
        if (length($name) > $MAX_SKILL_NAME_LENGTH) {
            return (0, "Name is too long (" . length($name) . " characters). Maximum is $MAX_SKILL_NAME_LENGTH characters.");
        }
    }

    my $description = $frontmatter->{description};
    if (ref($description)) {
        return (0, "Description must be a string, got " . ref($description));
    }
    $description =~ s/^\s+|\s+$//g;
    if ($description) {
        if ($description =~ /[<>]/) {
            return (0, "Description cannot contain angle brackets (< or >)");
        }
        if (length($description) > 1024) {
            return (0, "Description is too long (" . length($description) . " characters). Maximum is 1024 characters.");
        }
    }

    return (1, "Skill is valid!");
}

if (!caller) {
    if (@ARGV != 1) {
        print "Usage: perl quick_validate.pl <skill_directory>\n";
        exit 1;
    }

    my ($valid, $message) = validate_skill($ARGV[0]);
    print "$message\n";
    exit $valid ? 0 : 1;
}

1;
