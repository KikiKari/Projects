#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "ddb2e21cb4bc8bc45fe8281d2783469d53e216c5ea882995631c06804349628f", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "perl5"}
# test_package_skill.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
# auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use FindBin;
use lib $FindBin::RealBin;

use File::Basename qw(basename);
use File::Path qw(make_path);
use File::Temp qw(tempdir);
use IO::Uncompress::Unzip qw($UnzipError);
use Test::More;

# Regressionstests für das Sicherheitsverhalten beim Verpacken von Skills.

{
    package quick_validate;

    sub validate_skill {
        return (1, 'Skill is valid!');
    }
}

$INC{'quick_validate.pm'} = __FILE__;

require package_skill;

sub create_skill {
    my ($temp_dir, $name) = @_;
    my $skill_dir = "$temp_dir/$name";
    make_path($skill_dir);

    write_file("$skill_dir/SKILL.md", "---\nname: test-skill\ndescription: test\n---\n");
    write_file("$skill_dir/script.py", "print('ok')\n");

    return $skill_dir;
}

sub write_file {
    my ($path, $content) = @_;
    open my $fh, '>', $path or die "Cannot write $path: $!";
    print {$fh} $content or die "Cannot write to $path: $!";
    close $fh or die "Cannot close $path: $!";
}

sub archive_names {
    my ($path) = @_;
    my $archive = IO::Uncompress::Unzip->new($path)
        or die "Cannot open archive $path: $UnzipError";

    my %names;
    while (1) {
        my $header = $archive->getHeaderInfo();
        $names{$header->{Name}} = 1 if defined $header->{Name};

        my $status = $archive->nextStream();
        last if !$status;
    }

    return \%names;
}

sub test_packages_normal_files {
    my $temp_dir = tempdir('test_skill_XXXXXX', TMPDIR => 1, CLEANUP => 1);
    my $skill_dir = create_skill($temp_dir, 'normal-skill');
    my $out_dir = "$temp_dir/out";
    make_path($out_dir);

    my $result = package_skill::package_skill($skill_dir, $out_dir);

    ok(defined $result, 'packaging returns a result');
    my $skill_file = "$out_dir/normal-skill.skill";
    ok(-e $skill_file, 'archive exists');

    my $names = archive_names($skill_file);
    ok($names->{'normal-skill/SKILL.md'}, 'archive includes SKILL.md');
    ok($names->{'normal-skill/script.py'}, 'archive includes script.py');
}

sub test_skips_symlink_to_external_file {
    my $temp_dir = tempdir('test_skill_XXXXXX', TMPDIR => 1, CLEANUP => 1);
    my $skill_dir = create_skill($temp_dir, 'symlink-file-skill');
    my $outside = "$temp_dir/outside-secret.txt";
    write_file($outside, "super-secret\n");

    my $out_dir = "$temp_dir/out";
    make_path($out_dir);

    SKIP: {
        skip 'symlink unsupported on this platform', 5
            unless symlink($outside, "$skill_dir/loot.txt");

        my $result = package_skill::package_skill($skill_dir, $out_dir);
        ok(defined $result, 'packaging returns a result');

        my $skill_file = "$out_dir/symlink-file-skill.skill";
        ok(-e $skill_file, 'archive exists');

        my $names = archive_names($skill_file);
        ok($names->{'symlink-file-skill/SKILL.md'}, 'archive includes SKILL.md');
        ok($names->{'symlink-file-skill/script.py'}, 'archive includes script.py');
        ok(!$names->{'symlink-file-skill/loot.txt'}, 'archive excludes external symlink');
    }
}

sub test_skips_symlink_directory {
    my $temp_dir = tempdir('test_skill_XXXXXX', TMPDIR => 1, CLEANUP => 1);
    my $skill_dir = create_skill($temp_dir, 'symlink-dir-skill');
    my $outside_dir = "$temp_dir/outside";
    make_path($outside_dir);
    write_file("$outside_dir/secret.txt", "secret\n");

    my $out_dir = "$temp_dir/out";
    make_path($out_dir);

    SKIP: {
        skip 'symlink unsupported on this platform', 3
            unless symlink($outside_dir, "$skill_dir/docs");

        my $result = package_skill::package_skill($skill_dir, $out_dir);
        ok(defined $result, 'packaging returns a result');

        my $skill_file = "$out_dir/symlink-dir-skill.skill";
        my $names = archive_names($skill_file);
        ok($names->{'symlink-dir-skill/SKILL.md'}, 'archive includes SKILL.md');
        ok($names->{'symlink-dir-skill/script.py'}, 'archive includes script.py');
        ok(!$names->{'symlink-dir-skill/docs/secret.txt'}, 'archive excludes symlink directory contents');
    }
}

sub test_rejects_resolved_path_outside_skill_root {
    my $temp_dir = tempdir('test_skill_XXXXXX', TMPDIR => 1, CLEANUP => 1);
    my $skill_dir = create_skill($temp_dir, 'escape-skill');
    my $out_dir = "$temp_dir/out";
    make_path($out_dir);

    my $original_within = \&package_skill::_is_within;

    {
        no warnings 'redefine';
        local *package_skill::_is_within = sub {
            my ($path, $root) = @_;
            return 0 if basename($path) eq 'script.py';
            return $original_within->($path, $root);
        };

        my $result = package_skill::package_skill($skill_dir, $out_dir);
        ok(!defined $result, 'packaging rejects a path outside the skill root');
    }
}

sub test_allows_nested_regular_files {
    my $temp_dir = tempdir('test_skill_XXXXXX', TMPDIR => 1, CLEANUP => 1);
    my $skill_dir = create_skill($temp_dir, 'nested-skill');
    my $nested = "$skill_dir/lib/helpers";
    make_path($nested);
    write_file("$nested/util.py", "def run():\n    return 1\n");

    my $out_dir = "$temp_dir/out";
    make_path($out_dir);

    my $result = package_skill::package_skill($skill_dir, $out_dir);
    ok(defined $result, 'packaging returns a result');

    my $skill_file = "$out_dir/nested-skill.skill";
    my $names = archive_names($skill_file);
    ok($names->{'nested-skill/lib/helpers/util.py'}, 'archive includes nested regular file');
}

sub test_skips_output_archive_when_output_dir_is_skill_dir {
    my $temp_dir = tempdir('test_skill_XXXXXX', TMPDIR => 1, CLEANUP => 1);
    my $skill_dir = create_skill($temp_dir, 'self-output-skill');

    my $result = package_skill::package_skill($skill_dir, $skill_dir);
    ok(defined $result, 'packaging returns a result');

    my $skill_file = "$skill_dir/self-output-skill.skill";
    ok(-e $skill_file, 'archive exists');

    my $names = archive_names($skill_file);
    ok($names->{'self-output-skill/SKILL.md'}, 'archive includes SKILL.md');
    ok($names->{'self-output-skill/script.py'}, 'archive includes script.py');
    ok(!$names->{'self-output-skill/self-output-skill.skill'}, 'archive excludes itself');
}

test_packages_normal_files();
test_skips_symlink_to_external_file();
test_skips_symlink_directory();
test_rejects_resolved_path_outside_skill_root();
test_allows_nested_regular_files();
test_skips_output_archive_when_output_dir_is_skill_dir();

done_testing();
