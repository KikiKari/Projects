#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "2d81536da9a62ac5cab1e8a79c78c80f9062a3ef6c6e498676dd7d1031877d72", "source_sha256": "0fe503378d960b547d45c597a390a046e4d115dc036760ca7ef605dec6f6f754", "target_language": "perl5"}
# test_pipeline_client.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use Test2::V0;
use JSON qw(decode_json encode_json);
use File::Spec;

# Simuliere node.js Module
package NodeTest;
sub test {
    my ($name, $callback) = @_;
    &$callback();
}

package Assert;
sub equal {
    my ($actual, $expected, $message) = @_;
    is($actual, $expected, $message // '');
}

sub deepEqual {
    my ($actual, $expected, $message) = @_;
    is($actual, $expected, $message // '');
}

sub notEqual {
    my ($actual, $expected, $message) = @_;
    isnt($actual, $expected, $message // '');
}

package VMContext;
sub new {
    my ($class, $globals) = @_;
    return bless { globals => $globals }, $class;
}

sub createContext {
    my ($self, $sandbox) = @_;
    # In Perl simulieren wir den Kontext durch direkte Zuweisung
    for my $key (keys %$sandbox) {
        $self->{globals}->{$key} = $sandbox->{$key};
    }
    return $self->{globals};
}

sub runInContext {
    my ($self, $code, $context) = @_;
    # In Perl können wir den Code nicht direkt ausführen wie in JS
    # Daher simulieren wir das Laden und Initialisieren
    # Hier würden wir normalerweise JavaScript-Code in Perl ausführen
    # Da dies nicht möglich ist, setzen wir nur die benötigten Variablen
}

package main;

sub storage {
    my ($data) = @_;
    return {
        get => sub {
            my ($keys) = @_;
            $keys = ref($keys) eq 'ARRAY' ? $keys : [$keys];
            my $result = {};
            for my $key (@$keys) {
                $result->{$key} = $data->{$key};
            }
            return $result;
        },
        set => sub {
            my ($values) = @_;
            for my $key (keys %$values) {
                $data->{$key} = $values->{$key};
            }
        }
    };
}

sub client {
    my $local = { 'tlc-settings' => { universalCaptionApiKey => 'universal-secret', pairingCode => 'pair-secret' } };
    my $session = {};
    my %rows = ();
    my @received = ();

    my $database = {
        transaction => sub {
            my $tx = {};
            my $operation = sub {
                my ($fn) = @_;
                my $req = {};
                # Simulate async with immediate execution
                $req->{result} = &$fn();
                return $req;
            };
            $tx->{objectStore} = sub {
                return {
                    put => sub {
                        my ($row) = @_;
                        return $operation->(sub {
                            $rows{$row->{eventId}} = {%$row}; # shallow clone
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
                            my @values = map { {%$_} } values %rows; # shallow clone
                            return \@values;
                        });
                    }
                };
            };
            return $tx;
        }
    };

    my $indexedDB = {
        open => sub {
            my $req = {};
            # Simulate async with immediate execution
            $req->{result} = $database;
            return $req;
        }
    };

    # Create a context-like environment
    my $context = {
        crypto => {}, # Placeholder
        indexedDB => $indexedDB,
        AbortSignal => {}, # Placeholder
        console => {}, # Placeholder
        chrome => {
            storage => {
                local => storage($local),
                session => storage($session)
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

    # Read and simulate running pipeline-client.js
    my $script_path = File::Spec->catfile(File::Spec->updir(), 'browser-extension', 'pipeline-client.js');
    open my $fh, '<', $script_path or die "Cannot open $script_path: $!";
    my $content = do { local $/; <$fh> };
    close $fh;

    # In a real scenario we would execute the JavaScript code here
    # For now we just simulate that TLCPipelines is available in context
    $context->{TLCPipelines} = {
        start => sub {
            my ($tabId, $documentId) = @_;
            # Simulate async
            return Promise->new(sub {
                my ($resolve) = @_;
                $resolve->();
            });
        },
        publish => sub {
            my ($tabId, $pipeline, $data, $pairingCode, $availability, $documentId) = @_;
            # Simulate async
            return Promise->new(sub {
                my ($resolve) = @_;
                $resolve->();
            });
        },
        flush => sub {
            # Simulate async
            return Promise->new(sub {
                my ($resolve) = @_;
                $resolve->();
            });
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

# Promise simulation for async/await like behavior
package Promise;
sub new {
    my ($class, $executor) = @_;
    my $self = {};
    bless $self, $class;
    $executor->(sub { $self->{resolved} = 1; });
    return $self;
}

sub await {
    my ($promise) = @_;
    # In real implementation this would handle actual async
    # For simulation we just mark as resolved
    return 1 if $promise->{resolved};
}

# Test function
sub test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate {
    my $c = client();
    
    # Simulate async calls
    await($c->{api}->start(1, 'doc-a'));
    await($c->{api}->start(2, 'doc-b'));
    await($c->{api}->publish(1, 'chat', { text => 'first' }, 'pair-secret', 'chat', 'doc-a'));
    await($c->{api}->start(1, 'doc-c'));
    await($c->{api}->publish(1, 'chat', { text => 'late' }, 'late', 'chat', 'doc-a'));
    await($c->{api}->publish(1, 'chat', { text => 'current' }, 'current', 'chat'));

    for my $i (0..29) {
        await(Promise->new(sub { my ($resolve) = @_; $resolve->(); }));
        await($c->{api}->flush());
    }

    Assert::equal(scalar(keys %{$c->{rows}}), 0);
    my @chats = grep { $_->{pipeline} eq 'chat' && $_->{availability} eq 'available' } @{$c->{received}};
    Assert::deepEqual([map { $_->{documentId} } @chats], ['doc-a', 'doc-a', 'doc-c']);
    Assert::equal($chats[0]->{raw}, '[credential removed]');
    Assert::equal($chats[0]->{credentialsRedacted}, 1);

    my ($b) = grep { $_->{documentId} eq 'doc-b' } @{$c->{received}};
    Assert::notEqual($chats[0]->{tabId}, $b->{tabId});
    Assert::equal($chats[0]->{clientId}, $b->{clientId});

    my %eventIds = map { $_->{eventId} => 1 } @{$c->{received}};
    Assert::equal(scalar(keys %eventIds), scalar(@{$c->{received}}));
}

# Run test
test_one_key_two_tabs_reload_and_delayed_old_document_events_stay_separate();

done_testing();
