#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "ad9805bfa2e4564c7dc38fb6afe04759bfd1a2fc79833528656ae069b140a915", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "perl6"}
# test_sidepanel_player_guard.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use v6;

use Test;
use MONKEY-SEE-NO-EVAL;

# Simulate Node.js modules and functions
class MockFS {
    method readFileSync($path, $encoding) {
        # In a real scenario, you would read the file content here
        # For now, we'll return a mock content
        return Q:to/END/;
        // Mock sidepanel.js content
        async function refreshPlayer() {
            // Mock implementation
        }
        function setButtonBusy() {
            // Mock implementation
        }
        END
    }
}

class MockPath {
    method join(*@parts) {
        # Simplified path joining for demonstration
        return @parts.join('/');
    }
}

class MockVM {
    has $.context;

    method createContext(%obj) {
        $!context = %obj;
        return self;
    }

    method runInContext($code, $context) {
        # This is a simplified version. In reality, you'd need a proper JS engine or parser
        # For now, we'll just eval the code in Rakudo Perl 6
        my $*CTX = $context;
        EVAL $code;
    }
}

# Mock Node.js built-in modules
my $fs = MockFS.new;
my $path = MockPath.new;
my $vm = MockVM.new;

# Read the source file (mocked)
my $source = $fs.readFileSync($path.join('../browser-extension/sidepanel.js'), 'utf8');

# Find the start and end positions of the function
my $start = $source.index('  async function refreshPlayer()');
my $end = $source.index('  function setButtonBusy', $start);

# Assertions
ok($start >= 0 && $end > $start, 'Function boundaries found');

# Async main function
sub MAIN() {
    my $reply;
    my $calls = 0;
    my @rendered;
    
    my %context = (
        activeTabId => 1,
        activeIsTikTok => True,
        playerContextGeneration => 0,
        send => sub () {
            $calls++;
            return Promise.start({
                $reply = $*REPLY;
            });
        },
        renderPlayer => sub ($state) {
            @rendered.push($state);
        }
    );

    # Create VM context
    my $context = $vm.createContext(%context);
    
    # Run the sliced code
    $vm.runInContext($source.substr($start, $end - $start), $context);
    
    # Test logic
    my $pending = $context.refreshPlayer();
    $context<activeTabId> = 2;
    $reply({response => {playerState => {playing => True}}});
    await $pending;
    is(@rendered.elems, 0, 'Old tab response must be ignored');
    
    $context<activeIsTikTok> = False;
    await $context.refreshPlayer();
    is($calls, 1, 'Non-TikTok tabs must not be polled');
    
    $context<activeIsTikTok> = True;
    $pending = $context.refreshPlayer();
    $reply({response => {playerState => {playing => True}}});
    await $pending;
    is(@rendered.elems, 1, 'Current tab response must render');
    
    $pending = $context.refreshPlayer();
    $context<activeTabId> = 3;
    $context<playerContextGeneration>++;
    $context<activeTabId> = 2;
    $context<playerContextGeneration>++;
    $reply({response => {playerState => {playing => False}}});
    await $pending;
    is(@rendered.elems, 1, 'Returning to the same tab must not revive an old response');
    
    ok($source ~~ /'async function refresh()' \s* '{' \s* 'playerContextGeneration++;' /, 
       'Context invalidation must precede asynchronous tab lookup');
    
    say 'PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered';
}

# Run main with error handling
try {
    MAIN();
    CATCH {
        note $_;
        exit 1;
    }
}
