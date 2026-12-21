#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "51c7ab49d4ed7c5ef9bf3464d837a2a973cb8f8d00bfce2fa71dda115b78d89b", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "perl5"}
# validate_tool_output.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
# auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Getopt::Long qw(GetOptions);
use JSON::PP;
use Scalar::Util qw(looks_like_number);

sub read_file {
    my ($path) = @_;
    open my $fh, '<:encoding(UTF-8)', $path
        or die "Could not read '$path': $!";
    local $/;
    my $content = <$fh>;
    close $fh or die "Could not close '$path': $!";
    return defined $content ? $content : '';
}

sub decode_json_input {
    my ($text, $repair) = @_;
    my $json = JSON::PP->new->allow_nonref;

    my $result;
    my $ok = eval {
        $result = $json->decode($text);
        1;
    };
    return $result if $ok;
    my $original_error = $@;

    die $original_error unless $repair;

    my @candidates;
    my $cleaned = $text;
    $cleaned =~ s/^\s*```(?:json)?\s*//i;
    $cleaned =~ s/\s*```\s*$//;
    push @candidates, $cleaned;

    if ($cleaned =~ /(\{.*\}|\[.*\])/s) {
        push @candidates, $1;
    }

    for my $candidate (@candidates) {
        my $repaired = $candidate;
        $repaired =~ s/,\s*([}\]])/$1/g;
        my $decoded;
        my $repaired_ok = eval {
            $decoded = $json->decode($repaired);
            1;
        };
        return $decoded if $repaired_ok;
    }

    die $original_error;
}

sub coerce_value {
    my ($value, $type, $strict, $field_name) = @_;

    if (!defined $value) {
        die "Field '$field_name' may not be null"
            if $strict;
        return undef;
    }

    if ($type eq 'string') {
        if (ref $value) {
            die "Field '$field_name' must be a string"
                if $strict;
            die "Field '$field_name' must be a string";
        }
        return "$value";
    }

    if ($type eq 'integer') {
        if (JSON::PP::is_bool($value)) {
            die "Field '$field_name' must be an integer" if $strict;
            return $value ? 1 : 0;
        }
        if (ref $value) {
            die "Field '$field_name' must be an integer";
        }
        if (!$strict && looks_like_number($value) && int($value) == $value) {
            return int($value);
        }
        die "Field '$field_name' must be an integer";
    }

    if ($type eq 'number') {
        if (JSON::PP::is_bool($value)) {
            die "Field '$field_name' must be a number" if $strict;
            return $value ? 1 : 0;
        }
        if (!ref($value) && looks_like_number($value)) {
            return 0 + $value unless $strict && "$value" !~ /^-?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?$/;
        }
        die "Field '$field_name' must be a number";
    }

    if ($type eq 'boolean') {
        return $value ? JSON::PP::true : JSON::PP::false
            if JSON::PP::is_bool($value);
        if (!$strict && !ref($value)) {
            return JSON::PP::true if $value =~ /^(?:1|true|yes|on)$/i;
            return JSON::PP::false if $value =~ /^(?:0|false|no|off)$/i;
        }
        die "Field '$field_name' must be a boolean";
    }

    if ($type eq 'array') {
        die "Field '$field_name' must be an array" unless ref($value) eq 'ARRAY';
        return $value;
    }

    if ($type eq 'object') {
        die "Field '$field_name' must be an object" unless ref($value) eq 'HASH';
        return $value;
    }

    if (ref $value) {
        die "Field '$field_name' must be a string";
    }
    return "$value";
}

sub create_dynamic_model {
    my ($schema, $input, $strict) = @_;

    die 'Input must be a JSON object' unless ref($input) eq 'HASH';

    my $properties = $schema->{properties};
    $properties = {} unless ref($properties) eq 'HASH';

    my %required = map { $_ => 1 }
        (ref($schema->{required}) eq 'ARRAY' ? @{$schema->{required}} : ());
    my %result;

    for my $field_name (keys %{$properties}) {
        my $field_info = $properties->{$field_name};
        $field_info = {} unless ref($field_info) eq 'HASH';

        my $type = $field_info->{type} // 'string';

        if (exists $input->{$field_name}) {
            my $value = $input->{$field_name};
            if (!defined($value) && !$required{$field_name}) {
                $result{$field_name} = undef;
            } else {
                $result{$field_name} = coerce_value(
                    $value, $type, $strict, $field_name
                );
            }
        } elsif (exists $field_info->{default}) {
            $result{$field_name} = $field_info->{default};
        } elsif ($required{$field_name}) {
            die "Field '$field_name' is required";
        } else {
            $result{$field_name} = undef;
        }
    }

    return \%result;
}

sub main {
    my $schema_path;
    my $is_file = 0;
    my $strict = 0;
    my $repair = 1;

    Getopt::Long::Configure('bundling', 'no_auto_abbrev');
    my $options_ok = GetOptions(
        'schema|s=s' => \$schema_path,
        'file|f'     => \$is_file,
        'repair|r'   => \$repair,
        'strict'     => \$strict,
    );

    if (!$options_ok || !defined $schema_path || @ARGV != 1) {
        print STDERR "Usage: validate_tool_output.pl [--file] [--repair] [--strict] --schema SCHEMA JSON_INPUT\n";
        return 2;
    }

    my $json_input = $ARGV[0];

    my $schema_text = eval { read_file($schema_path) };
    if ($@) {
        my $error = $@;
        chomp $error;
        print STDERR "Error loading schema: $error\n";
        return 1;
    }

    my $schema = eval { JSON::PP->new->allow_nonref->decode($schema_text) };
    if ($@) {
        my $error = $@;
        chomp $error;
        print STDERR "Error loading schema: $error\n";
        return 1;
    }

    my $raw_input;
    if ($is_file) {
        $raw_input = eval { read_file($json_input) };
        if ($@) {
            my $error = $@;
            chomp $error;
            print STDERR "Error loading input: $error\n";
            return 1;
        }
    } else {
        $raw_input = $json_input;
    }

    my $result = eval {
        my $decoded = decode_json_input($raw_input, $repair);
        create_dynamic_model($schema, $decoded, $strict);
    };

    if ($@) {
        my $error = $@;
        chomp $error;
        print STDERR "Validation error: $error\n";
        return 1;
    }

    my $output = JSON::PP->new
        ->pretty
        ->indent_length(2)
        ->allow_nonref
        ->encode($result);
    print $output;
    return 0;
}

exit main();
