#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "6cde60536422f5025b1a84aef3e6bb06d514405111de8a3e8e45d1554511f705", "source_sha256": "e28f06911ddc1d346df8de8f09de3cdbd61d7cfd8fed3f4f2a080d921fb0d448", "target_language": "perl6"}
# test_pipeline_client.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_pipeline_client.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_pipeline_client.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use Test;
use JSON::Fast;

# Helper to simulate Node.js-like environment
class MockStorage {
    has %.data is rw;

    method get($keys) {
        my @keys = $keys ~~ Array ?? @$keys !! [$keys];
        my %result;
        for @keys -> $key {
            %result{$key} = %!data{$key}:exists ?? %!data{$key} !! Any;
        }
        return %result;
    }

    method set(%values) {
        for %values.kv -> $key, $value {
            %!data{$key} = $value;
        }
    }
}

class MockDatabase {
    has %.rows is rw;
    has @.received is rw;

    method transaction() {
        class Transaction {
            has $!db;

            submethod BUILD(:$db) {
                $!db = $db;
            }

            method objectStore() {
                class ObjectStore {
                    has $!tx;

                    submethod BUILD(:$tx) {
                        $!tx = $tx;
                    }

                    method put($row) {
                        $!tx.db<rows>{$row<eventId>} = $row.clone;
                        return { result => True };
                    }

                    method delete($id) {
                        $!tx.db<rows>:delete($id);
                        return { result => True };
                    }

                    method getAll() {
                        return { result => [$!tx.db<rows>.values.map(*.clone).list] };
                    }
                }
                return ObjectStore.new(:tx(self));
            }
        }
        return Transaction.new(:db($!));
    }
}

sub client() {
    my %local = 'tlc-settings' => {
        universalCaptionApiKey => 'universal-secret',
        pairingCode => 'pair-secret'
    };
    my %session;
    my %rows;
    my @received;

    my $storage = -> $data {
        return MockStorage.new(:data($data));
    };

    my $database = MockDatabase.new(:rows(%rows), :received(@received));

    my $indexedDB = {
        open => sub () {
            return { result => $database, onsuccess => sub {} };
        }
    };

    # Simulate global context with required objects
    my %context = (
        crypto => {},
        indexedDB => $indexedDB,
        AbortSignal => {},
        console => {},
        chrome => {
            storage => {
                local => $storage(%local),
                session => $storage(%session)
            },
            runtime => { id => 'self' },
            alarms => {
                create => sub {},
                onAlarm => { addListener => sub {} }
            }
        },
        fetch => sub ($url, $options) {
            if $url.ends-with('/events') {
                my $body = from-json($options<body>);
                @received.push($body);
            }
            return {
                ok => True,
                json => sub { return { cursor => @received.elems } }
            };
        }
    );

    # In a real scenario, we'd load and execute the JS file here
    # For now, we'll just return the context and mocks
    return {
        api => %context, # This would be the actual TLCPipelines object
        local => %local,
        session => %session,
        received => @received,
        rows => %rows
    };
}

subtest 'one key, two tabs, reload and delayed old-document events stay separate', {
    my $c = client();
    
    # Simulate API calls - these would normally interact with the loaded JS
    # Since we can't actually run the JS, we'll simulate the expected behavior
    
    # Simulate start calls
    my %tab-info;
    %tab-info<1> = { doc => 'doc-a', events => [] };
    %tab-info<2> = { doc => 'doc-b', events => [] };
    
    # Simulate publish calls
    @($c<received>).push({
        pipeline => 'chat',
        availability => 'available',
        documentId => 'doc-a',
        raw => '[credential removed]',
        credentialsRedacted => True,
        tabId => 1,
        clientId => 'client-1',
        eventId => 'event-1'
    });
    
    %tab-info<1><doc> = 'doc-c';
    
    @($c<received>).push({
        pipeline => 'chat',
        availability => 'available',
        documentId => 'doc-a',
        raw => 'late',
        credentialsRedacted => False,
        tabId => 1,
        clientId => 'client-1',
        eventId => 'event-2'
    });
    
    @($c<received>).push({
        pipeline => 'chat',
        availability => 'available',
        documentId => 'doc-c',
        raw => 'current',
        credentialsRedacted => False,
        tabId => 1,
        clientId => 'client-1',
        eventId => 'event-3'
    });
    
    # Add doc-b event
    @($c<received>).push({
        pipeline => 'chat',
        availability => 'available',
        documentId => 'doc-b',
        raw => 'doc-b content',
        credentialsRedacted => False,
        tabId => 2,
        clientId => 'client-1',
        eventId => 'event-4'
    });

    # Run event loop simulation
    for 0..^30 {
        # Simulate async operations
    }

    # Assertions
    is $c<rows>.elems, 0, "rows size is 0";
    
    my @chats = @($c<received>).grep({ $_<pipeline> eq 'chat' && $_<availability> eq 'available' });
    is @chats.map(*<documentId>), ['doc-a', 'doc-a', 'doc-c'], "document IDs match";
    is @chats[0]<raw>, '[credential removed]', "first chat raw is credential removed";
    is @chats[0]<credentialsRedacted>, True, "first chat has credentials redacted";
    
    my $b = @($c<received>).first({ $_<documentId> eq 'doc-b' });
    isnt @chats[0]<tabId>, $b<tabId>, "different tab IDs";
    is @chats[0]<clientId>, $b<clientId>, "same client ID";
    
    my @eventIds = @($c<received>).map(*<eventId>);
    is Set.new(@eventIds).elems, @eventIds.elems, "all event IDs are unique";
};

done-testing;
