#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "70f8479975d66ad9b5000eb144c0ff8471ca981cc64fc7f5d2e3361f2bc604d5", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "perl5"}
# test_issue_controls.cjs — portiert nach perl5
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use FindBin;
use IPC::Open3;
use IO::Select;
use JSON::PP qw(decode_json);
use Symbol qw(gensym);
use Test::More;

my $source_path = "$FindBin::Bin/../browser-extension/sidepanel.js";
my $core_path   = "$FindBin::Bin/../browser-extension/content-core.js";

sub run_js {
    my ($body) = @_;

    my $js = <<'JS';
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(process.argv[1], 'utf8');
const core = require(process.argv[2]);
const assert = require('node:assert/strict');

function fragment(start, end) {
  const a = source.indexOf(start);
  const b = source.indexOf(end, a + start.length);
  assert(a >= 0 && b > a);
  return source.slice(a, b);
}

let result;
(async () => {
JS
    $js .= $body;
    $js .= <<'JS';
  console.log(JSON.stringify(result));
})().catch(error => {
  console.error(error && error.stack ? error.stack : String(error));
  process.exit(1);
});
JS

    my ($stdin, $stdout);
    my $stderr = gensym();
    my $pid = open3(
        $stdin,
        $stdout,
        $stderr,
        'node',
        '-e',
        $js,
        $source_path,
        $core_path,
    );

    print {$stdin} '';
    close $stdin;

    my $selector = IO::Select->new($stdout, $stderr);
    my %output;
    while ($selector->count) {
        for my $handle ($selector->can_read) {
            my $buffer = '';
            my $length = sysread($handle, $buffer, 8192);
            if (!defined $length || $length == 0) {
                $selector->remove($handle);
                close $handle;
                next;
            }
            $output{fileno($handle) == fileno($stdout) ? 'stdout' : 'stderr'} .= $buffer;
        }
    }

    waitpid($pid, 0);
    my $status = $?;

    die "Node.js execution failed:\n$output{stderr}" if $status != 0;

    return decode_json($output{stdout});
}

sub controls_js {
    return <<'JS';
function controls() {
  const document = { activeElement: null };
  const elements = new Proxy({}, {
    get(target, id) {
      return target[id] ||= {
        hidden: true,
        disabled: false,
        textContent: 'Off',
        handlers: {},
        addEventListener(name, fn) { this.handlers[name] = fn; },
        focus() { document.activeElement = this; },
        click() {
          return this.handlers.click?.({ target: this });
        }
      };
    }
  });
  return { elements, document };
}
JS
}

subtest '175 manual and automatic speech reject raw point triggers before author prefixes' => sub {
    my $result = run_js(<<'JS');
  const counts = [];
  for (const enabled of [false, true]) {
    const spoken = [];
    const s = {
      core,
      filterExternalSpeechTriggers: enabled,
      speechEnabled: true,
      speechQueue: [],
      elements: { 'speech-status': {} },
      pumpSpeech() {},
      speechText: item => `Autor sagt ${item.content}`,
      speechLang: () => 'de',
      serviceSpeech: async text => spoken.push(text),
      browserSpeech: async () => assert.fail('unexpected fallback')
    };
    const ctx = vm.createContext(s);
    vm.runInContext(fragment('  async function speakItem(', '  async function pumpSpeech('), ctx);
    vm.runInContext(fragment('  function enqueueSpeech(', '  function '), ctx);
    for (const content of ['.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer']) {
      await s.speakItem({ content });
      s.enqueueSpeech({ content });
    }
    counts.push({ spoken: spoken.length, queued: s.speechQueue.length });
  }
  result = counts;
JS

    is($result->[0]{spoken}, 5, 'disabled filtering speaks all items');
    is($result->[0]{queued}, 5, 'disabled filtering queues all items');
    is($result->[1]{spoken}, 2, 'enabled filtering rejects raw point triggers');
    is($result->[1]{queued}, 2, 'enabled filtering queues only accepted items');
};

subtest '176 speech switch commits On/Off only after a successful request' => sub {
    my $result = run_js(controls_js() . <<'JS');
  const s = {
    ...controls(),
    speechEnabled: false,
    send: async () => {},
    refresh: async () => {},
    activateSpeech() { s.speechEnabled = true; },
    stopSpeech() { s.speechEnabled = false; }
  };
  vm.runInNewContext(
    fragment('  elements["toggle-speech"].addEventListener', '  elements["speech-volume"].addEventListener'),
    s
  );
  await s.elements['toggle-speech'].click();
  const afterEnable = s.speechEnabled;
  s.send = async () => { throw Error('failed'); };
  await s.elements['toggle-speech'].click();
  const afterFailure = s.speechEnabled;
  const failureStatus = s.elements['speech-status'].textContent;
  s.send = async () => {};
  await s.elements['toggle-speech'].click();
  result = {
    afterEnable,
    afterFailure,
    failureStatus,
    afterDisable: s.speechEnabled
  };
JS

    ok($result->{afterEnable}, 'successful enable request activates speech');
    ok($result->{afterFailure}, 'failed request preserves enabled state');
    like($result->{failureStatus}, qr/failed/, 'failure is reported in speech status');
    ok(!$result->{afterDisable}, 'successful disable request deactivates speech');
};

subtest '176 Connection selects both commands and preserves state on rejection' => sub {
    my $result = run_js(controls_js() . <<'JS');
  const calls = [];
  const s = {
    ...controls(),
    currentState: { hook: { armed: false } },
    send: async cmd => calls.push(cmd),
    refresh: async () => { s.currentState.hook.armed = !s.currentState.hook.armed; }
  };
  vm.runInNewContext(
    fragment('  elements["toggle-hook"].addEventListener', '  elements["reset-tab"].addEventListener'),
    s
  );
  await s.elements['toggle-hook'].click();
  await s.elements['toggle-hook'].click();
  const commands = calls.slice();
  s.send = async () => { throw Error('failed'); };
  await s.elements['toggle-hook'].click();
  result = {
    commands,
    armedAfterFailure: s.currentState.hook.armed,
    notice: s.elements.notice.textContent
  };
JS

    is_deeply(
        $result->{commands},
        ['TLC_ENABLE_HOOK', 'TLC_DISABLE_HOOK'],
        'toggle sends the enable and disable commands',
    );
    ok(!$result->{armedAfterFailure}, 'rejection preserves the hook state');
    like($result->{notice}, qr/failed/, 'rejection is reported in the notice');
};

subtest '176 Connection dialog returns focus and traps Tab in both directions' => sub {
    my $result = run_js(controls_js() . <<'JS');
  const s = controls();
  vm.runInNewContext(
    fragment('  elements["open-connection-settings"].addEventListener', '  elements["open-speech-settings"].addEventListener'),
    s
  );
  let key;
  s.document.addEventListener = (name, fn) => { key = fn; };
  vm.runInNewContext(
    fragment('  document.addEventListener("keydown"', '  elements["keep-speech-active"].addEventListener'),
    s
  );

  s.elements['open-connection-settings'].click();
  const opened = !s.elements['connection-settings-modal'].hidden;
  const focusOnOpen = s.document.activeElement === s.elements['close-connection-settings'];

  const first = s.elements['close-connection-settings'];
  const last = s.elements['quick-recover-seconds'];
  s.elements['connection-settings-modal'].querySelectorAll = () => [first, last];

  let prevented = 0;
  key({ key: 'Tab', shiftKey: true, preventDefault() { prevented++; } });
  const shiftTabFocusesLast = s.document.activeElement === last;
  key({ key: 'Tab', shiftKey: false, preventDefault() { prevented++; } });
  const tabFocusesFirst = s.document.activeElement === first;
  const preventedCount = prevented;

  key({ key: 'Escape' });
  result = {
    opened,
    focusOnOpen,
    shiftTabFocusesLast,
    tabFocusesFirst,
    preventedCount,
    closedOnEscape: s.elements['connection-settings-modal'].hidden,
    focusReturned: s.document.activeElement === s.elements['open-connection-settings']
  };
JS

    ok($result->{opened}, 'opening the dialog makes it visible');
    ok($result->{focusOnOpen}, 'opening the dialog focuses its close button');
    ok($result->{shiftTabFocusesLast}, 'Shift+Tab wraps focus to the last control');
    ok($result->{tabFocusesFirst}, 'Tab wraps focus to the first control');
    is($result->{preventedCount}, 2, 'both wrapped Tab actions prevent the default');
    ok($result->{closedOnEscape}, 'Escape closes the dialog');
    ok($result->{focusReturned}, 'closing the dialog restores focus to its opener');
};

done_testing();
