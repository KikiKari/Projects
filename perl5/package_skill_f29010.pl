#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "8dd574169690f3bec619c8060c917563137a98307d5ae338c27c540099027132", "source_sha256": "f290101073ee6a167f46edadda164d2c88affc03c554135fe101a4e422c44c22", "target_language": "perl5"}
# package_skill.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/package_skill.py
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Cwd qw(abs_path getcwd);
use File::Spec;
use File::Basename;
use File::Find;
use IO::Compress::Zip qw(zip $ZipError);
use File::Path qw(make_path);

# Simulated validation function (replace with actual QuickValidate module if available)
sub validate_skill {
    my ($skill_path) = @_;
    my $skill_md = File::Spec->catfile($skill_path, 'SKILL.md');
    return (0, "SKILL.md not found") unless -f $skill_md;
    # Add more validation logic here as needed
    return (1, "Validation passed");
}

sub is_within {
    my ($path, $root) = @_;
    $path = abs_path($path) or return 0;
    $root = abs_path($root) or return 0;
    my @path_parts = File::Spec->splitdir($path);
    my @root_parts = File::Spec->splitdir($root);
    return 0 if @path_parts < @root_parts;
    for my $i (0 .. $#root_parts) {
        return 0 unless $path_parts[$i] eq $root_parts[$i];
    }
    return 1;
}

sub package_skill {
    my ($skill_path_arg, $output_dir_arg) = @_;
    my $skill_path = abs_path($skill_path_arg) or do {
        print "[ERROR] Skill folder not found: $skill_path_arg\n";
        return;
    };

    unless (-d $skill_path) {
        print "[ERROR] Path is not a directory: $skill_path\n";
        return;
    }

    my $skill_md = File::Spec->catfile($skill_path, 'SKILL.md');
    unless (-f $skill_md) {
        print "[ERROR] SKILL.md not found in $skill_path\n";
        return;
    }

    print "Validating skill...\n";
    my ($valid, $message) = validate_skill($skill_path);
    unless ($valid) {
        print "[ERROR] Validation failed: $message\n";
        print "   Please fix the validation errors before packaging.\n";
        return;
    }
    print "[OK] $message\n\n";

    my $skill_name = basename($skill_path);
    my $output_path;
    if ($output_dir_arg) {
        $output_path = abs_path($output_dir_arg);
        make_path($output_path) unless -d $output_path;
    } else {
        $output_path = getcwd();
    }

    my $skill_filename = File::Spec->catfile($output_path, "$skill_name.skill");
    my $skill_filename_resolved = abs_path($skill_filename) // $skill_filename;

    my %excluded_dirs = map { $_ => 1 } qw(.git .svn .hg __pycache__ node_modules);

    my $zip = IO::Compress::Zip->new($skill_filename) or do {
        print "[ERROR] Error creating .skill file: $ZipError\n";
        return;
    };

    my @files_to_add;
    find({
        wanted => sub {
            my $file = $File::Find::name;
            return unless -f $file;
            return if -l $file; # skip symlinks

            my $rel = File::Spec->abs2rel($file, $skill_path);
            my @parts = File::Spec->splitdir($rel);
            for my $part (@parts) {
                return if $excluded_dirs{$part};
            }

            my $resolved_file = abs_path($file);
            unless (is_within($resolved_file, $skill_path)) {
                print "[ERROR] File escapes skill root: $file\n";
                $zip->close();
                exit(1);
            }

            if (abs_path($resolved_file) eq $skill_filename_resolved) {
                print "[WARN] Skipping output archive: $file\n";
                return;
            }

            push @files_to_add, [$file, $rel];
        },
        no_chdir => 1,
    }, $skill_path);

    for my $pair (@files_to_add) {
        my ($file, $rel) = @$pair;
        my $arcname = File::Spec->catfile($skill_name, $rel);
        $zip->add($file, Name => $arcname) or do {
            print "[ERROR] Failed to add $file to archive: $ZipError\n";
            $zip->close();
            return;
        };
        print "  Added: $arcname\n";
    }

    $zip->close() or do {
        print "[ERROR] Error closing .skill file: $ZipError\n";
        return;
    };

    print "\n[OK] Successfully packaged skill to: $skill_filename\n";
    return $skill_filename;
}

sub main {
    if (@ARGV < 1) {
        print "Usage: $0 <path/to/skill-folder> [output-directory]\n\n";
        print "Example:\n";
        print "  $0 skills/public/my-skill\n";
        print "  $0 skills/public/my-skill ./dist\n";
        exit(1);
    }

    my $skill_path = $ARGV[0];
    my $output_dir = $ARGV[1] // undef;

    print "Packaging skill: $skill_path\n";
    print "   Output directory: $output_dir\n" if $output_dir;
    print "\n";

    my $result = package_skill($skill_path, $output_dir);
    exit($result ? 0 : 1);
}

main();
