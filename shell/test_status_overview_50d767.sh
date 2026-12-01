#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "79b9c92ab51fec225935fb130dcb273649185a2f25843a4a4ea3764bd9920ca5", "source_sha256": "50d76760028236c95fd616361fde31bbf4f6004b925acf38c870ee7052931015", "target_language": "shell"}
# test_status_overview.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# This bash translation simulates the JavaScript tests by running the actual worker code
# in a controlled environment using node.js execution with mocked APIs.

# Create temporary directory for our test environment
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT

# Copy the worker file to our test directory (assuming it's available)
cp "../browser-extension/status-overview-worker.js" "$TEST_DIR/worker.js"

# Create a test runner script that executes the worker with mocked environment
cat > "$TEST_DIR/test_runner.js" << 'EOF'
const fs = require('fs');
const vm = require('vm');
const path = require('path');

// Read the worker source
const source = fs.readFileSync(path.join(__dirname, 'worker.js'), 'utf8');

function setup(fetchImpl, captured = null) {
    const local={},session={},alarms=new Map(),opened=[];let onAlarm;
    const storage=data=>({async get(keys){if(keys==null)return {...data};if(!Array.isArray(keys))keys=[keys];return Object.fromEntries(keys.filter(k=>k in data).map(k=>[k,data[k]]))},async set(values){Object.assign(data,values)},async remove(key){delete data[key]}});
    const chrome={storage:{local:storage(local),session:storage(session)},alarms:{onAlarm:{addListener(f){onAlarm=f}},async create(n,v){alarms.set(n,v)},async clear(n){alarms.delete(n)}},runtime:{onStartup:{addListener(){}},getURL:x=>'chrome-extension://test/'+x},tabs:{async create(v){opened.push(v)},async get(id){return {id,url:'chrome-extension://test/status-overview.html'}}}};
    const core={inspectMetadata(room){return {media:room.media||[]}},liveHandleFromUrl(url){return url.match(/@([^/]+)/)?.[1] || ''}};
    if(captured) { chrome.tabs.query=async()=>captured.tabs; chrome.tabs.sendMessage=async id=>{captured.scans.push(id)}; }
    const context={chrome,core,fetch:fetchImpl,getState:async id=>captured?.states[id] || {media:[]},URL,Date,Set,Map,Object,Array,Math,Number,String,Promise,AbortController,setTimeout,clearTimeout};vm.createContext(context);vm.runInContext(source+'\nglobalThis.overview=TLCOverview;',context);
    return {api:context.overview,opened,session,alarms,async fire(){onAlarm({name:'tlc-overview-check'});await new Promise(r=>setTimeout(r,10))}};
}

function html(handle,status,media=[]) {
    return `<script id="SIGI_STATE" type="application/json">${JSON.stringify({LiveRoom:{liveRoomUserInfo:{user:{uniqueId:handle},liveRoom:{status,media}}}})}</script>`;
}

// Test implementation functions
async function run_test_1() {
    const requested=[];const x=setup(async url=>{requested.push(url);const name=url.match(/@([^/]+)/)[1];return {ok:true,text:async()=>html(name,name==='one'?2:4,[{url:'https://cdn.test/a.flv',audioOnly:false}])}});
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['@One','Two'],interval:5}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});
    const rows=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows;
    if(rows[0].status!=='online'||rows[0].media.length!==1||rows[1].status!=='offline'||rows[1].media.length!==0||requested.length!==2||x.opened.length!==0||x.alarms.get('tlc-overview-check').periodInMinutes!==5) {
        throw new Error('Test 1 failed');
    }
    console.log('Test 1 passed');
}

async function run_test_2() {
    const x=setup(async url=>url.includes('@one/')?{ok:false}:{ok:true,text:async()=>html('other',4)});await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two']}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});const rows=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows;
    if(rows[0].status!=='error'||rows[1].status!=='error') {
        throw new Error('Test 2 failed');
    }
    console.log('Test 2 passed');
}

async function run_test_3() {
    const x=setup(async()=>{});
    try {
        await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['a','@A']}});
        throw new Error('Test 3a failed - should have thrown');
    } catch(e) {
        if(!e.message.includes('einmal')) throw e;
    }
    
    try {
        await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['bad/name']}});
        throw new Error('Test 3b failed - should have thrown');
    } catch(e) {
        if(!e.message.includes('Ungültiger')) throw e;
    }
    
    await x.api.message({type:'TLC_OVERVIEW_OPEN',windowId:23});
    if(x.opened[0].windowId!==23||!x.opened[0].url.includes('status-overview.html')) {
        throw new Error('Test 3c failed');
    }
    
    try {
        await x.api.message({type:'TLC_OVERVIEW_OPEN'});
        throw new Error('Test 3d failed - should have thrown');
    } catch(e) {
        if(!e.message.includes('Browserfenster')) throw e;
    }
    
    console.log('Test 3 passed');
}

async function run_test_4() {
    let release;const pending=new Promise(r=>release=r);const x=setup(async()=>{await pending;return {ok:true,text:async()=>html('one',2)}});await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one']}});const check=x.api.message({type:'TLC_OVERVIEW_CHECK'});await new Promise(r=>setTimeout(r,0));await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['two']}});release();await check;const row=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0];
    if(row.handle!=='two'||row.status!=='unknown') {
        throw new Error('Test 4 failed');
    }
    console.log('Test 4 passed');
}

async function run_test_5() {
    const seen=[];const x=setup(async url=>{seen.push(url);const name=url.match(/@([^/]+)/)[1];return {ok:true,text:async()=>html(name,2)}});
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],interval:5}});
    const sender={tab:{id:42},url:'chrome-extension://test/status-overview.html'};
    await x.api.message({type:'TLC_OVERVIEW_PLAYBACK',index:0,handle:'one',playing:true},sender);
    await x.api.message({type:'TLC_OVERVIEW_CHECK'});if(seen.length!==1||!seen[0].includes('@two')) {
        throw new Error('Test 5a failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_PLAYBACK',index:0,handle:'one',playing:false},sender);await x.api.message({type:'TLC_OVERVIEW_CHECK'});if(seen.length!==3) {
        throw new Error('Test 5b failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],enabled:false}});if(x.alarms.has('tlc-overview-check')!==false) {
        throw new Error('Test 5c failed');
    }
    await x.fire();if(seen.length!==3) {
        throw new Error('Test 5d failed');
    }
    console.log('Test 5 passed');
}

async function run_test_6() {
    const media=Array.from({length:35},(_,i)=>({url:`https://cdn.test/${i}.flv`,audioOnly:i===0}));
    const x=setup(async()=>({ok:true,text:async()=>html('one',2,media)}));
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],interval:7,maxLinks:30,showLinks:true,autoSort:true,skipOnline:false}});
    await x.api.message({type:'TLC_OVERVIEW_CHECK'}); let state=await x.api.message({type:'TLC_OVERVIEW_GET'});
    if(state.rows[0].media.length!==30||state.rows[0].media[0].audioOnly!==true) {
        throw new Error('Test 6a failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{maxLinks:5}});state=await x.api.message({type:'TLC_OVERVIEW_GET'});if(state.rows[0].media.length!==5) {
        throw new Error('Test 6b failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_RESET'});state=await x.api.message({type:'TLC_OVERVIEW_GET'});
    if(state.rows[0].handle!==''||state.rows[0].media.length!==0||state.config.interval!==7||state.config.autoSort!==true||state.config.showLinks!==true) {
        throw new Error('Test 6c failed');
    }
    console.log('Test 6 passed');
}

async function run_test_7() {
    let calls=0;const x=setup(async()=>{calls++;return {ok:true,text:async()=>html('one',2,[{url:'https://cdn.test/a.flv'}])}});
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],skipOnline:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});await x.api.message({type:'TLC_OVERVIEW_CHECK'});if(calls!==1) {
        throw new Error('Test 7a failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{skipOnline:false}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});if(calls!==2) {
        throw new Error('Test 7b failed');
    }
    console.log('Test 7 passed');
}

async function run_test_8() {
    const x=setup(async()=>{});await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],skipOnline:true}});
    x.session['tlc-overview-row-1']={handle:'two',status:'online',media:[{url:'https://cdn.test/a.flv'}]};
    await x.api.message({type:'TLC_OVERVIEW_RETRY',index:1,handle:'two'});if(x.session['tlc-overview-retry-1'].handle!=='two') {
        throw new Error('Test 8a failed');
    }
    try {
        await x.api.message({type:'TLC_OVERVIEW_RETRY',index:1,handle:'one'});
        throw new Error('Test 8b failed - should have thrown');
    } catch(e) {
        if(!e.message.includes('nicht gefunden')) throw e;
    }
    try {
        await x.api.message({type:'TLC_OVERVIEW_RETRY',index:9,handle:'two'});
        throw new Error('Test 8c failed - should have thrown');
    } catch(e) {
        if(!e.message.includes('nicht gefunden')) throw e;
    }
    console.log('Test 8 passed');
}

async function run_test_9() {
    const seen=[]; const x=setup(async url=>{const name=url.match(/@([^/]+)/)[1];seen.push(name);return {ok:true,text:async()=>html(name,2,name==='two'?[{url:'https://cdn.test/two.flv'}]:[])}});
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],skipOnline:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});await x.api.message({type:'TLC_OVERVIEW_CHECK'});if(JSON.stringify(seen)!==JSON.stringify(['one','two','one'])) {
        throw new Error('Test 9a failed: '+JSON.stringify(seen));
    }
    await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});if(JSON.stringify(seen)!==JSON.stringify(['one','two','one','one'])) {
        throw new Error('Test 9b failed: '+JSON.stringify(seen));
    }
    console.log('Test 9 passed');
}

async function run_test_10() {
    const x=setup(async()=>{});await x.api.message({type:'TLC_OVERVIEW_SET',config:{top:'monitor'}});if((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top!=='monitor') {
        throw new Error('Test 10a failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{top:'connection'}});if((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top!=='connection') {
        throw new Error('Test 10b failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_RESET'});if((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top!=='connection') {
        throw new Error('Test 10c failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{top:''}});if((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top!=='') {
        throw new Error('Test 10d failed');
    }
    console.log('Test 10 passed');
}

async function run_test_11() {
    const captured={tabs:[{id:1,url:'https://www.tiktok.com/@one/live'},{id:2,url:'https://www.tiktok.com/@two/live'}],states:{1:{media:[]},2:{media:[{url:'https://cdn.test/wrong.flv'}]}},scans:[]};
    const x=setup(async()=>({ok:true,text:async()=>html('one',2)}),captured);
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one']}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});if((await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0].media.length!==0) {
        throw new Error('Test 11a failed');
    }
    captured.states[1].media=[{url:'https://cdn.test/live.flv',protocol:'FLV'}];await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});
    const row=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0];if(row.media[0].url!=='https://cdn.test/live.flv'||JSON.stringify(captured.scans)!==JSON.stringify([1,1])) {
        throw new Error('Test 11b failed');
    }
    console.log('Test 11 passed');
}

async function run_test_12() {
    const x=setup(async url=>{const name=url.match(/@([^/]+)/)[1];return {ok:true,text:async()=>html(name,2,[{url:`https://cdn.test/${name}.flv`}])}});
    const handles=Array.from({length:20},(_,i)=>`user${i}`);await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles,expanded:true,reverse:true,grid2:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});
    let result=await x.api.message({type:'TLC_OVERVIEW_GET'});if(result.rows.length!==20||result.rows[19].status!=='online'||result.config.reverse!==true||result.config.grid2!==true) {
        throw new Error('Test 12a failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_RETRY',index:19,handle:'user19'});if(x.session['tlc-overview-retry-19'].handle!=='user19') {
        throw new Error('Test 12b failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{expanded:false}});result=await x.api.message({type:'TLC_OVERVIEW_GET'});if(result.config.handles[19]!=='user19') {
        throw new Error('Test 12c failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_RESET'});result=await x.api.message({type:'TLC_OVERVIEW_GET'});if(!result.config.handles.every(h=>!h)) {
        throw new Error('Test 12d failed');
    }
    console.log('Test 12 passed');
}

async function run_test_13() {
    let count=0;const x=setup(async()=>{count++;return {ok:true,text:async()=>html('one',2,[{url:`https://cdn.test/live-${count}.flv`}])}});
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],skipOnline:false}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});
    const sender={tab:{id:42},url:'chrome-extension://test/status-overview.html'};await x.api.message({type:'TLC_OVERVIEW_PLAYBACK',index:0,handle:'one',playing:true},sender);
    await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});if(count!==2||!(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0].media[0].url.includes('live-2')||x.session['tlc-overview-retry-0'].handle!=='one') {
        throw new Error('Test 13a failed');
    }
    await x.api.message({type:'TLC_OVERVIEW_SET',config:{skipOnline:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});if(count!==2) {
        throw new Error('Test 13b failed');
    }
    console.log('Test 13 passed');
}

// Run all tests
async function run_all_tests() {
    try {
        await run_test_1();
        await run_test_2();
        await run_test_3();
        await run_test_4();
        await run_test_5();
        await run_test_6();
        await run_test_7();
        await run_test_8();
        await run_test_9();
        await run_test_10();
        await run_test_11();
        await run_test_12();
        await run_test_13();
        console.log("All tests passed!");
    } catch(e) {
        console.error("Test failed:", e.message);
        process.exit(1);
    }
}

run_all_tests();
EOF

# Run the tests using node
node "$TEST_DIR/test_runner.js"
