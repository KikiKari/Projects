#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "1e1400329adac2e45b69c3e7c8114ce3479249a7342b5e8e0ecea4a598c99446", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "perl6"}
# test_status_overview_player.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use Test;
use JSON::Fast;

my $source = $*PROGRAM.parent
    .add('../browser-extension/status-overview-player.js')
    .resolve
    .Str;

my $bridge = q:to/JS/;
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
      if (this.src.includes('bad')) this.emit('error');
      else {
        this.currentTime += 1;
        this.emit('playing');
        this.emit('timeupdate');
      }
    });
    return Promise.resolve();
  }
}

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
const source = fs.readFileSync(process.argv[1], 'utf8');

function makeContext(grid, rows, config = { interval: 5 }) {
  let change;
  const context = {
    document: {
      getElementById: () => grid,
      createElement: tag => new Element(tag)
    },
    chrome: {
      runtime: {
        sendMessage: async () => ({ ok: true, config, rows })
      },
      storage: {
        onChanged: { addListener: fn => { change = fn; } }
      }
    },
    window: { addEventListener() {} },
    URL,
    Date,
    Promise,
    Number,
    String,
    Array,
    JSON,
    Object,
    Map,
    setTimeout,
    clearTimeout
  };
  vm.createContext(context);
  vm.runInContext(source, context);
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
      { protocol: 'hls', url: 'https://example.test/good.m3u8' }
    ]
  }));
  const getChange = makeContext(grid, rows);
  await sleep(20);

  const initial = {
    count: grid.children.length,
    tiles: grid.children.slice(0, 9).map(tile => ({
      muted: tile.children[1].muted,
      src: tile.children[1].src,
      text: tile.children[2].textContent
    }))
  };

  rows[0] = {
    handle: 'user0',
    status: 'offline',
    checkedAt: Date.now(),
    media: []
  };
  getChange()({ 'tlc-overview-row-0': {} }, 'session');
  await sleep(10);

  return {
    ...initial,
    firstHidden: grid.children[0].hidden,
    secondSrc: grid.children[1].children[1].src
  };
}

async function retryScenario() {
  const grid = new Element('main');
  const rows = Array.from({ length: 9 }, (_, i) => ({
    handle: 'user' + i,
    status: 'online',
    checkedAt: Date.now() - 600000,
    media: [
      { protocol: 'hls', url: `https://example.test/${i}-first.m3u8` },
      { protocol: 'hls', url: `https://example.test/${i}-bad.m3u8` },
      { protocol: 'hls', url: `https://example.test/${i}-next.m3u8` }
    ]
  }));
  for (const row of rows) row.checkedAt = Date.now();

  const getChange = makeContext(grid, rows);
  await sleep(20);

  const untouched = grid.children[1].children[1].src;
  const initialSrc = grid.children[0].children[1].src;

  getChange()({
    'tlc-overview-retry-0': { newValue: { handle: 'user0', nonce: 1 } }
  }, 'session');
  await sleep(20);
  const afterFirstRetry = {
    requestedSrc: grid.children[0].children[1].src,
    untouchedSrc: grid.children[1].children[1].src
  };

  getChange()({
    'tlc-overview-retry-0': { newValue: { handle: 'other', nonce: 2 } }
  }, 'session');
  await sleep(10);
  const afterWrongHandle = grid.children[0].children[1].src;

  rows[0].media = [
    { protocol: 'hls', url: 'https://example.test/only.m3u8' }
  ];
  rows[0].checkedAt = Date.now();
  getChange()({ 'tlc-overview-row-0': {} }, 'session');
  await sleep(10);

  getChange()({
    'tlc-overview-retry-0': { newValue: { handle: 'user0', nonce: 3 } }
  }, 'session');
  await sleep(10);

  return {
    initialSrc,
    untouched,
    afterFirstRetry,
    afterWrongHandle,
    singleSourceSrc: grid.children[0].children[1].src
  };
}

async function selectionScenario() {
  const grid = new Element('main');
  const config = {
    interval: 5,
    expanded: true,
    grid2: true,
    reverse: false,
    autoSort: true
  };
  let change;
  const rows = Array.from({ length: 20 }, (_, i) => ({
    handle: 'user' + i,
    status: i % 2 ? 'online' : 'offline',
    checkedAt: Date.now(),
    media: [
      { protocol: 'hls', url: `https://example.test/${i}.m3u8` }
    ]
  }));

  const context = {
    document: {
      getElementById: () => grid,
      createElement: tag => new Element(tag)
    },
    chrome: {
      runtime: {
        sendMessage: async () => ({ ok: true, config, rows })
      },
      storage: {
        onChanged: { addListener: fn => { change = fn; } }
      }
    },
    window: { addEventListener() {} },
    URL,
    Date,
    Promise,
    Number,
    String,
    Array,
    JSON,
    Object,
    Map,
    setTimeout,
    clearTimeout
  };
  vm.createContext(context);
  vm.runInContext(source, context);
  await sleep(20);

  const shown = () => grid.children
    .slice(0, 20)
    .map((tile, i) => tile.hidden ? null : i)
    .filter(x => x !== null);

  const initialShown = shown();

  config.reverse = true;
  change({ 'tlc-overview-config': {} }, 'local');
  await sleep(20);
  const reversedShown = shown();
  const reversedOrder = grid.children[19].style.order;

  config.grid2 = false;
  change({ 'tlc-overview-config': {} }, 'local');
  await sleep(20);
  const singleGridShown = shown();
  const singleGridOrder = grid.children[19].style.order;

  config.expanded = false;
  change({ 'tlc-overview-config': {} }, 'local');
  await sleep(20);

  return {
    initialShown,
    reversedShown,
    reversedOrder,
    singleGridShown,
    singleGridOrder,
    collapsedShown: shown()
  };
}

(async () => {
  const result = {
    first: await firstScenario(),
    retry: await retryScenario(),
    selection: await selectionScenario()
  };
  process.stdout.write(JSON.stringify(result));
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
JS

my $proc = run 'node', '-e', $bridge, $source, :out, :err;
my $output = $proc.out.slurp;
my $error = $proc.err.slurp;

die "Node.js bridge failed: $error" if $proc.exitcode != 0;

my $result = from-json($output);

subtest 'nine independent tiles start muted and try the next source' => {
    my $first = $result<first>;

    is $first<count>, 29, 'the grid contains nine tiles and its other elements';
    is $first<tiles>.elems, 9, 'nine tiles are initialized';

    for $first<tiles>.list -> $tile {
        is $tile<muted>, True, 'tile audio starts muted';
        like $tile<src>, /good/, 'the next source is tried after the bad source';
        like $tile<text>, /abgespielt/, 'the tile shows its playback status';
    }

    is $first<firstHidden>, True, 'an offline tile is hidden';
    like $first<secondSrc>, /good/, 'the other tile continues playing';
};

subtest 'retry switches only the requested tile and can restart a single source' => {
    my $retry = $result<retry>;

    like $retry<initialSrc>, /first/, 'the first source is initially selected';
    like $retry<afterFirstRetry><requestedSrc>, /next/,
        'retry advances through the remaining sources';
    is $retry<afterFirstRetry><untouchedSrc>, $retry<untouched>,
        'retry leaves the other tile untouched';
    like $retry<afterWrongHandle>, /next/,
        'a retry for another handle does not change the tile';
    like $retry<singleSourceSrc>, /only/,
        'retry can restart a single-source stream';
};

subtest 'selection, reverse order and four-tile mode retain the expected tiles' => {
    my $selection = $result<selection>;

    is-deeply $selection<initialShown>, [1, 3, 5, 7],
        'four-tile mode selects the first online entries';
    is-deeply $selection<reversedShown>, [13, 15, 17, 19],
        'reverse order selects the last online entries';
    is $selection<reversedOrder>, '0',
        'the final tile has order zero in reverse mode';
    is $selection<singleGridShown>.elems, 9,
        'normal grid mode shows nine tiles';
    is $selection<singleGridOrder>, '0',
        'the final tile retains order zero';
    is-deeply $selection<collapsedShown>, [1, 3, 5, 7],
        'collapsing the grid restores the four-tile selection';
};

done-testing;
