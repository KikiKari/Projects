#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "75d9aedf13122f0b6a4bd77ffe16c1c0fc7993d58d93e20dae0d2f936232ab77", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "perl5"}
# test_pipeline_client.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Test2::V0;
use JSON::PP;
use File::Spec;

# Simulate Node.js modules and functions
sub client {
    my $local = { 'tlc-settings' => { universalCaptionApiKey => 'universal-secret', pairingCode => 'pair-secret' } };
    my $session = {};
    my %rows = ();
    my @received = ();

    # Storage mock
    my $storage = sub {
        my ($data) = @_;
        return {
            get => sub {
                my ($keys) = @_;
                $keys = [$keys] unless ref($keys) eq 'ARRAY';
                my %result;
                for my $key (@$keys) {
                    $result{$key} = $data->{$key};
                }
                return \%result;
            },
            set => sub {
                my ($values) = @_;
                for my $key (keys %$values) {
                    $data->{$key} = $values->{$key};
                }
                return $data;
            }
        };
    };

    # Database mock
    my $database = {
        transaction => sub {
            my $tx = {};
            my $operation = sub {
                my ($fn) = @_;
                my $req = {};
                # Simulate async behavior with immediate execution
                $req->{result} = $fn->();
                $req->{onsuccess}->() if $req->{onsuccess};
                $tx->{oncomplete}->() if $tx->{oncomplete};
                return $req;
            };
            $tx->{objectStore} = sub {
                return {
                    put => sub {
                        my ($row) = @_;
                        return $operation->(sub {
                            $rows{$row->{eventId}} = {%$row}; # Deep copy simulation
                        });
                    },
                    delete => sub {
                        my ($id) = @_;
                        return $operation->(sub {
                            delete $rows{$id};
                        });
                    },
                    getAll => sub {
                        return $operation->(sub {
                            my @values = map { {%$_} } values %rows; # Deep copy simulation
                            return \@values;
                        });
                    }
                };
            };
            return $tx;
        }
    };

    # IndexedDB mock
    my $indexedDB = {
        open => sub {
            my $req = {};
            # Simulate async behavior
            $req->{result} = $database;
            $req->{onsuccess}->() if $req->{onsuccess};
            return $req;
        }
    };

    # Context mock
    my $context = {
        crypto => {}, # Simplified crypto mock
        indexedDB => $indexedDB,
        AbortSignal => {}, # Simplified AbortSignal mock
        console => {}, # Simplified console mock
        chrome => {
            storage => {
                local => $storage->($local),
                session => $storage->($session)
            },
            runtime => { id => 'self' },
            alarms => {
                create => sub {},
                onAlarm => { addListener => sub {} }
            }
        },
        fetch => sub {
            my ($url, $options) = @_;
            if ($url =~ /\/events$/) {
                push @received, decode_json($options->{body});
            }
            return {
                ok => 1,
                json => sub {
                    return { cursor => scalar(@received) };
                }
            };
        }
    };

    # Read and execute pipeline-client.js
    my $script_path = File::Spec->catfile(File::Spec->catdir(File::Spec->curdir(), '..'), 'browser-extension', 'pipeline-client.js');
    open my $fh, '<', $script_path or die "Could not open file '$script_path': $!";
    my $script_content = do { local $/; <$fh> };
    close $fh;

    # Execute the script content in the context (simulated)
    # In Perl, we can't directly execute JavaScript, so we'll assume
    # TLCPipelines is defined in the context after execution
    # For this translation, we'll mock TLCPipelines
    $context->{TLCPipelines} = {
        start => sub {
            my ($tabId, $documentId) = @_;
            # Simulate async behavior
            return;
        },
        publish => sub {
            my ($tabId, $pipeline, $data, $credential, $type, $documentId) = @_;
            # Simulate async behavior
            return;
        },
        flush => sub {
            # Simulate async behavior
            return;
        }
    };

    return {
        api => $context->{TLCPipelines},
        local => $local,
        session => $session,
        received => \@received,
        rows => \%rows
    };
}

# Test case
subtest 'one key, two tabs, reload and delayed old-document events stay separate' => sub {
    my $c = client();
    $c->{api}->{start}(1, 'doc-a');
    $c->{api}->{start}(2, 'doc-b');
    $c->{api}->{publish}(1, 'chat', { text => 'first' }, 'pair-secret', 'chat', 'doc-a');
    $c->{api}->{start}(1, 'doc-c');
    $c->{api}->{publish}(1, 'chat', { text => 'late' }, 'late', 'chat', 'doc-a');
    $c->{api}->{publish}(1, 'chat', { text => 'current' }, 'current', 'chat');

    # Simulate async operations
    for my $i (0..29) {
        # Simulate setImmediate
        select(undef, undef, undef, 0.001);
        $c->{api}->{flush}();
    }

    is(scalar(keys %{$c->{rows}}), 0, 'Rows should be empty');

    my @chats = grep { $_->{pipeline} eq 'chat' && $_->{availability} eq 'available' } @{$c->{received}};
    is([map { $_->{documentId} } @chats], ['doc-a', 'doc-a', 'doc-c'], 'Document IDs should match');

    is($chats[0]->{raw}, '[credential removed]', 'Raw should be redacted');
    is($chats[0]->{credentialsRedacted}, 1, 'Credentials should be marked as redacted');

    my ($b) = grep { $_->{documentId} eq 'doc-b' } @{$c->{received}};
    isnt($chats[0]->{tabId}, $b->{tabId}, 'Tab IDs should be different');
    is($chats[0]->{clientId}, $b->{clientId}, 'Client IDs should be the same');

    my %event_ids = map { $_->{eventId} => 1 } @{$c->{received}};
    is(scalar(keys %event_ids), scalar(@{$c->{received}}), 'Event IDs should be unique');
};

done_testing();
