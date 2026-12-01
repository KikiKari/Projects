#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "e573be436a3433528f766420d7333386b1718a5a2b3608a714040a95eec86968", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "perl6"}
# test_mobile_bridge.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use v6;

use Test;

my $root = $*CWD.child('..').absolute;
my $bridge-path = $root.child('mobile-shared').child('webview-bridge.js');
my $source = $bridge-path.IO.slurp;

# Try to compile the JavaScript source
try {
    EVAL $source;
    ok True, "JavaScript source compiles without error";
    CATCH {
        flunk "JavaScript source compilation failed: $_";
    }
}

ok $source ~~ /'location.hostname !== "www.tiktok.com"'/, 'Contains location check';
ok $source ~~ /'root.top === root'/, 'Contains root frame check';
ok $source ~~ /'if (!isTop) return'/, 'Contains early return for non-top frames';
ok $source ~~ /'MAX_MESSAGE_BYTES = 64 * 1024'/, 'Contains message size limit';
ok $source ~~ /'MAX_AUDIO_SECONDS = 12'/, 'Contains audio duration limit';
ok $source ~~ /'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400'/, 'Contains reload cooldown';
ok $source ~~ /'ALLOWED_COMMANDS'/, 'Contains allowed commands list';
ok $source ~~ /'"set-auto-reconnect"'/, 'Contains auto-reconnect command';
ok $source ~~ /'"set-limiter"'/, 'Contains set-limiter command';
ok $source ~~ /'"scan-recommendations"'/, 'Contains scan-recommendations command';
ok $source ~~ /'"cancel-recommendation-scan"'/, 'Contains cancel-recommendation-scan command';
ok $source ~~ /'MAX_MEDIA_URLS = 12'/, 'Contains media URLs limit';
ok $source ~~ /'const mediaUrls = new Map()'/, 'Contains media URLs map';
ok $source ~~ /'emit("media-url"'/, 'Contains media URL emit';
ok $source ~~ /'addEventListener("message"'/, 'Contains message event listener';

ok !($source ~~ /'.send ='/), 'Does not contain direct send assignment';
ok !($source ~~ /'document.cookie'/), 'Does not contain document.cookie';
ok !($source ~~ /'localStorage'/), 'Does not contain localStorage';
ok $source ~~ /'FORCE_RETURN_KEY = "tlc-force-return"'/, 'Contains force return key';
ok $source ~~ /'sessionStorage.getItem(FORCE_RETURN_KEY)'/, 'Contains sessionStorage getItem';
ok !($source ~~ /'sessionStorage.clear'/), 'Does not contain sessionStorage.clear';
ok !($source ~~ /'innerHTML'/), 'Does not contain innerHTML';

my @copies = (
    $root.child('..').child('mobile').child('ios').child('Resources').child('webview-bridge.js'),
    $root.child('..').child('mobile').child('android').child('app').child('src').child('main').child('res').child('raw').child('webview_bridge.js')
);

for @copies -> $copy {
    my $copy-content = $copy.IO.slurp;
    is $copy-content, $source, "Bridge copy matches: {$copy.absolute}";
}

done-testing;
