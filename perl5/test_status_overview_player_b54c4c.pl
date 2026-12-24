#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "bd0c801675143fe6ea89886635e1ee4c73859a8924f80d133525d63b1c5f383f", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "perl5"}
# test_status_overview_player.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use Cwd qw(abs_path);
use File::Basename qw(dirname);
use File::Spec;
use JSON::PP qw(decode_json);
use Test::More;

my $source_path = File::Spec->catfile(
    abs_path(dirname(__FILE__)),
    '..',
    'browser-extension',
    'status-overview-player.js',
);

my $worker = <<'JAVASCRIPT';
const fs = require('node:fs');
const vm = require('node:vm');

class Element {
  constructor(tag) {
    this.tag = tag;
    this.style = {};
    this.classList = { toggle() {} };
    this.children = [];
    this.listeners = {};
    this.muted = false;
    this.paused = true;
    this.src = '';
    this.currentTime = 0;
  }
  append(...nodes) { this.children.push(...nodes); }
  addEventListener(name, fn) {
    (this.listeners[name] ||= new Set()).add(fn);
  }
  removeEventListener(name, fn) {
    this.listeners[name]?.delete(fn);
  }
  emit(name) {
    for (const fn of [...(this.listeners[name] || [])]) fn();
  }
  pause() { this.paused = true; }
  removeAttribute() { this.src = ''; }
  load() {}
  play() {
    this.paused = false;
    queueMicrotask(() => {
      if (this.src.includes('bad')) {
        this.emit('error');
      } else {
        this.currentTime += 1;
        this.emit('playing');
        this.emit('timeupdate');
      }
    });
    return Promise.resolve();
  }
}

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

function makeContext(grid, rows, config) {
  let change;
  const context = {
    document: {
      getElementById: () => grid,
      createElement: tag => new Element(tag),
    },
    chrome: {
      runtime: {
        sendMessage: async () => ({ ok: true, config, rows }),
      },
      storage: {
        onChanged: {
          addListener: fn => { change = fn; },
        },
      },
    },
    window: { addEventListener() {} },
    URL, Date, Promise, Number, String, Array, JSON, Object, Map,
    setTimeout, clearTimeout,
  };
  vm.createContext(context);
  vm.runInContext(fs.readFileSync(process.argv[1], 'utf8'), context);
  return () => change;
}

async function firstScenario() {
  const grid = new Element('main');
  const rows = Array.from({ length: 9 }, (_, i) => ({
    handle: 'user' + i,
    status: 'online',
    checkedAt: Date.now(),
    media: [
      { protocol: 'hls', url: 'https://example.test/bad.m3u8' },
      { protocol: 'hls', url: 'https://example.test/good.m3u8' },
    ],
  }));
  const getChange = makeContext(grid, rows, { interval: 5 });
  await sleep(20);

  const initial = grid.children.slice(0, 9).map(tile => ({
    muted: tile.children[1].muted,
    src: tile.children[1].src,
    text: tile.children[2].textContent || '',
  }));

  rows[0] = {
    handle: 'user0',
    status: 'offline',
    checkedAt: Date.now(),
    media: [],
  };
  getChange()({ 'tlc-overview-row-0': {} }, 'session');
  await sleep(10);

  return {
    gridLength: grid.children.length,
    initial,
    firstHidden: grid.children[0].hidden,
    secondSrc: grid.children[1].children[1].src,
  };
}

async function secondScenario() {
  const grid = new Element('main');
  const rows = Array.from({ length: 9 }, (_, i) => ({
    handle: 'user' + i,
    status: 'online',
    checkedAt: Date.now() - 600000,
    media: [
      { protocol: 'hls', url: `https://example.test/${i}-first.m3u8` },
      { protocol: 'hls', url: `https://example.test/${i}-bad.m3u8` },
      { protocol: 'hls', url: `https://example.test/${i}-next.m3u8` },
    ],
  }));
  for (const row of rows) row.checkedAt = Date.now();

  const getChange = makeContext(grid, rows, { interval: 5 });
  await sleep(20);

  const untouched = grid.children[1].children[1].src;
  const initial = grid.children[0].children[1].src;

  getChange()({
    'tlc-overview-retry-0': { newValue: { handle: 'user0', nonce: 1 } },
  }, 'session');
  await sleep(20);
  const afterRetry = grid.children[0].children[1].src;
  const untouchedAfterRetry = grid.children[1].children[1].src;

  getChange()({
    'tlc-overview-retry-0': { newValue: { handle: 'other', nonce: 2 } },
  }, 'session');
  await sleep(10);
  const afterOtherHandle = grid.children[0].children[1].src;

  rows[0].media = [
    { protocol: 'hls', url: 'https://example.test/only.m3u8' },
  ];
  rows[0].checkedAt = Date.now();
  getChange()({ 'tlc-overview-row-0': {} }, 'session');
  await sleep(10);

  getChange()({
    'tlc-overview-retry-0': { newValue: { handle: 'user0', nonce: 3 } },
  }, 'session');
  await sleep(10);

  return {
    initial,
    untouched,
    afterRetry,
    untouchedAfterRetry,
    afterOtherHandle,
    afterSingleSource: grid.children[0].children[1].src,
  };
}

async function thirdScenario() {
  const grid = new Element('main');
  const config = {
    interval: 5,
    expanded: true,
    grid2: true,
    reverse: false,
    autoSort: true,
  };
  const rows = Array.from({ length: 20 }, (_, i) => ({
    handle: 'user' + i,
    status: i % 2 ? 'online' : 'offline',
    checkedAt: Date.now(),
    media: [
      { protocol: 'hls', url: `https://example.test/${i}.m3u8` },
    ],
  }));

  const getChange = makeContext(grid, rows, config);
  await sleep(20);

  const shown = () => grid.children
    .slice(0, 20)
    .map((tile, i) => tile.hidden ? null : i)
    .filter(x => x !== null);

  const initial = shown();
  config.reverse = true;
  getChange()({ 'tlc-overview-config': {} }, 'local');
  await sleep(20);
  const reversed = shown();
  const reversedOrder = grid.children[19].style.order;

  config.grid2 = false;
  getChange()({ 'tlc-overview-config': {} }, 'local');
  await sleep(20);
  const fourTileMode = shown();
  const fourTileOrder = grid.children[19].style.order;

  config.expanded = false;
  getChange()({ 'tlc-overview-config': {} }, 'local');
  await sleep(20);

  return {
    initial,
    reversed,
    reversedOrder,
    fourTileMode,
    fourTileOrder,
    collapsed: shown(),
  };
}

(async () => {
  const result = {
    first: await firstScenario(),
    second: await secondScenario(),
    third: await thirdScenario(),
  };
  process.stdout.write(JSON.stringify(result));
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
JAVASCRIPT

open my $node, '-|', 'node', '-e', $worker, $source_path
    or die "Could not start Node.js: $!";
local $/;
my $json = <$node>;
close $node or die "Node.js worker failed";
my $result = decode_json($json);

is($result->{first}{gridLength}, 29, 'creates nine independent tiles');
for my $index (0 .. 8) {
    my $tile = $result->{first}{initial}[$index];
    ok($tile->{muted}, "tile $index starts muted");
    like($tile->{src}, qr/good/, "tile $index tries the next source");
    like($tile->{text}, qr/abgespielt/, "tile $index reports playback");
}
ok($result->{first}{firstHidden}, 'offline tile is hidden after its row changes');
like($result->{first}{secondSrc}, qr/good/, 'other tile keeps playing');

like($result->{second}{initial}, qr/first/, 'tile initially uses its first source');
like($result->{second}{afterRetry}, qr/next/, 'retry tries the remaining source');
is(
    $result->{second}{untouchedAfterRetry},
    $result->{second}{untouched},
    'retry does not switch another tile',
);
like($result->{second}{afterOtherHandle}, qr/next/, 'other handle is ignored');
like($result->{second}{afterSingleSource}, qr/only/, 'retry restarts a single source');

is_deeply($result->{third}{initial}, [1, 3, 5, 7], 'shows the first online entries');
is_deeply($result->{third}{reversed}, [13, 15, 17, 19], 'reverse mode selects entries in reverse order');
is("$result->{third}{reversedOrder}", '0', 'reverse-mode tile order is set');
is(scalar @{ $result->{third}{fourTileMode} }, 9, 'four-tile mode shows nine entries');
is("$result->{third}{fourTileOrder}", '0', 'four-tile mode preserves tile order');
is_deeply($result->{third}{collapsed}, [1, 3, 5, 7], 'collapsed mode shows the first online entries');

done_testing();
