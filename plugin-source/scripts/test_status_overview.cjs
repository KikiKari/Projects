const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs'), vm = require('node:vm'), path = require('node:path');
const source = fs.readFileSync(path.join(__dirname,'../browser-extension/status-overview-worker.js'),'utf8');
function setup(fetchImpl, captured = null, full = false) {
 const local={},session={},alarms=new Map(),opened=[];let onAlarm;
 const storage=data=>({async get(keys){if(keys==null)return {...data};if(!Array.isArray(keys))keys=[keys];return Object.fromEntries(keys.filter(k=>k in data).map(k=>[k,data[k]]))},async set(values){Object.assign(data,values)},async remove(key){delete data[key]}});
 const chrome={storage:{local:storage(local),session:storage(session)},alarms:{onAlarm:{addListener(f){onAlarm=f}},async create(n,v){alarms.set(n,v)},async clear(n){alarms.delete(n)}},runtime:{onStartup:{addListener(){}},getURL:x=>'chrome-extension://test/'+x},tabs:{async create(v){opened.push(v)},async get(id){return captured?.tabs.find(t=>t.id===id)|| {id,url:'chrome-extension://test/status-overview.html'}}}};
 const core={inspectMetadata(room){return {media:room.media||[]}},liveHandleFromUrl(url){return url.match(/@([^/]+)/)?.[1] || ''}};
 if(captured) { chrome.tabs.query=async()=>captured.tabs; chrome.tabs.sendMessage=async id=>{captured.scans.push(id)}; }
 const context={chrome,core,fetch:full?fetchImpl:(url,opts)=>url.startsWith('https://pull.tiktokcdn.com/')?Promise.resolve({ok:true,body:{getReader:()=>({read:async()=>({value:Buffer.from(url.includes('m3u8')?'#EXTM3U':'FLV')})})}}):url.endsWith('/live')?fetchImpl(url,opts):Promise.resolve({ok:false,status:403}),getState:async id=>captured?.states[id] || {media:[]},URL,Date,Set,Map,Object,Array,Math,Number,String,Promise,AbortController,setTimeout,clearTimeout};vm.createContext(context);vm.runInContext(source+'\nglobalThis.overview=TLCOverview;',context);
 return {api:context.overview,opened,session,alarms,async fire(){onAlarm({name:'tlc-overview-check'});await new Promise(r=>setTimeout(r,10))}};
}
const html=(handle,status,media=[])=>`<script id="SIGI_STATE" type="application/json">${JSON.stringify({LiveRoom:{liveRoomUserInfo:{user:{uniqueId:handle},liveRoom:{status,media}}}})}</script>`;
test('checks LIVE and offline via direct requests without opening tabs',async()=>{
 const requested=[];const x=setup(async (url,options)=>{requested.push(url);assert.equal(options.credentials,'include');const name=url.match(/@([^/]+)/)[1];return {ok:true,text:async()=>html(name,name==='one'?2:4,[{url:'https://pull.tiktokcdn.com/a.flv',audioOnly:false}])}});
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['@One','Two'],interval:5}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});
 const rows=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows;assert.equal(rows[0].status,'online');assert.equal(rows[0].media.length,1);assert.equal(rows[1].status,'offline');assert.equal(rows[1].media.length,0);assert.equal(requested.length,2);assert.equal(x.opened.length,0);assert.equal(x.alarms.get('tlc-overview-check').periodInMinutes,5);
});
test('unavailable or mismatched response is an error, never falsely offline',async()=>{
 const x=setup(async url=>url.includes('@one/')?{ok:false}:{ok:true,text:async()=>html('other',4)});await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two']}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});const rows=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows;assert.equal(rows[0].status,'error');assert.equal(rows[1].status,'error');
});
test('classifies a Please wait interstitial without exposing its contents',async()=>{
 const x=setup(async()=>({ok:true,text:async()=>'<html><body>Please wait... secret-token</body></html>'}));
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one']}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});
 const row=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0];assert.equal(row.status,'error');assert.equal(row.reason,'interstitial');assert.equal(JSON.stringify(row).includes('secret-token'),false);
});
test('rejects duplicate and invalid names; opens overview in requested window',async()=>{
 const x=setup(async()=>{});await assert.rejects(x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['a','@A']}}),/einmal/);await assert.rejects(x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['bad/name']}}),/Ungültiger/);await x.api.message({type:'TLC_OVERVIEW_OPEN',windowId:23});assert.equal(x.opened[0].windowId,23);assert.match(x.opened[0].url,/status-overview.html/);await assert.rejects(x.api.message({type:'TLC_OVERVIEW_OPEN'}),/Browserfenster/);
});
test('does not apply an obsolete result after changing a handle',async()=>{
 let release;const pending=new Promise(r=>release=r);const x=setup(async()=>{await pending;return {ok:true,text:async()=>html('one',2)}});await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one']}});const check=x.api.message({type:'TLC_OVERVIEW_CHECK'});await new Promise(r=>setTimeout(r,0));await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['two']}});release();await check;const row=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0];assert.equal(row.handle,'two');assert.equal(row.status,'unknown');
});

test('timer skips playing streams and can be disabled',async()=>{
 const seen=[];const x=setup(async url=>{seen.push(url);const name=url.match(/@([^/]+)/)[1];return {ok:true,text:async()=>html(name,2)}});
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],interval:5}});
 const sender={tab:{id:42},url:'chrome-extension://test/status-overview.html'};
 await x.api.message({type:'TLC_OVERVIEW_PLAYBACK',index:0,handle:'one',playing:true},sender);
 await x.fire();assert.equal(seen.length,1);assert.match(seen[0],/@two/);
 await x.api.message({type:'TLC_OVERVIEW_PLAYBACK',index:0,handle:'one',playing:false},sender);await x.api.message({type:'TLC_OVERVIEW_CHECK'});assert.equal(seen.length,3);
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],enabled:false}});assert.equal(x.alarms.has('tlc-overview-check'),false);await x.fire();assert.equal(seen.length,3);
});

test('persists settings, limits sources, and resets only handles', async()=>{
 const media=Array.from({length:35},(_,i)=>({url:`https://pull.tiktokcdn.com/${i}.flv`,audioOnly:i===0}));
 const x=setup(async()=>({ok:true,text:async()=>html('one',2,media)}));
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],interval:7,maxLinks:30,showLinks:true,autoSort:true,skipOnline:false}});
 await x.api.message({type:'TLC_OVERVIEW_CHECK'}); let state=await x.api.message({type:'TLC_OVERVIEW_GET'});
 assert.equal(state.rows[0].media.length,30);assert.equal(state.rows[0].media[0].audioOnly,true);
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{maxLinks:5}});state=await x.api.message({type:'TLC_OVERVIEW_GET'});assert.equal(state.rows[0].media.length,5);
 await x.api.message({type:'TLC_OVERVIEW_RESET'});state=await x.api.message({type:'TLC_OVERVIEW_GET'});
 assert.equal(state.rows[0].handle,'');assert.equal(state.rows[0].media.length,0);assert.equal(state.config.interval,7);assert.equal(state.config.autoSort,true);assert.equal(state.config.showLinks,true);
});
test('skips online streams only when the option is enabled',async()=>{
 let calls=0;const x=setup(async()=>{calls++;return {ok:true,text:async()=>html('one',2,[{url:'https://pull.tiktokcdn.com/a.flv'}])}});
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],skipOnline:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});await x.api.message({type:'TLC_OVERVIEW_CHECK'});assert.equal(calls,1);
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{skipOnline:false}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});assert.equal(calls,2);
});
test('retry targets the original handle and rejects stale or invalid slots',async()=>{
 const x=setup(async()=>{});await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],skipOnline:true}});
 x.session['tlc-overview-row-1']={handle:'two',status:'online',media:[{url:'https://pull.tiktokcdn.com/a.flv'}]};
 await x.api.message({type:'TLC_OVERVIEW_RETRY',index:1,handle:'two'});assert.equal(x.session['tlc-overview-retry-1'].handle,'two');
 await assert.rejects(x.api.message({type:'TLC_OVERVIEW_RETRY',index:1,handle:'one'}),/nicht gefunden/);
 await assert.rejects(x.api.message({type:'TLC_OVERVIEW_RETRY',index:9,handle:'two'}),/nicht gefunden/);
});

test('online without links is checked on schedule and retries only its own slot',async()=>{
 const seen=[]; const x=setup(async url=>{const name=url.match(/@([^/]+)/)[1];seen.push(name);return {ok:true,text:async()=>html(name,2,name==='two'?[{url:'https://pull.tiktokcdn.com/two.flv'}]:[])}});
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one','two'],skipOnline:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});await x.api.message({type:'TLC_OVERVIEW_CHECK'});assert.deepEqual(seen,['one','two','one']);
 await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});assert.deepEqual(seen,['one','two','one','one']);
});
test('top selection is persisted and reset preserves it',async()=>{const x=setup(async()=>{});await x.api.message({type:'TLC_OVERVIEW_SET',config:{top:'monitor'}});assert.equal((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top,'monitor');await x.api.message({type:'TLC_OVERVIEW_SET',config:{top:'connection'}});assert.equal((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top,'connection');await x.api.message({type:'TLC_OVERVIEW_RESET'});assert.equal((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top,'connection');await x.api.message({type:'TLC_OVERVIEW_SET',config:{top:''}});assert.equal((await x.api.message({type:'TLC_OVERVIEW_GET'})).config.top,'');});

test('manual zero-link retry rescans only matching LIVE tab and imports its captured sources',async()=>{
 const captured={tabs:[{id:1,url:'https://www.tiktok.com/@one/live'},{id:2,url:'https://www.tiktok.com/@two/live'}],states:{1:{media:[]},2:{media:[{url:'https://pull.tiktokcdn.com/wrong.flv'}]}},scans:[]};
 const x=setup(async()=>({ok:true,text:async()=>html('one',2)}),captured);
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one']}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});assert.equal((await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0].media.length,0);
 captured.states[1].media=[{url:'https://pull.tiktokcdn.com/live.flv',protocol:'FLV'}];await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});
 const row=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0];assert.equal(row.media[0].url,'https://pull.tiktokcdn.com/live.flv');assert.deepEqual(captured.scans,[1,1]);
});

test('twenty handles, persistent grid options and high-index actions are supported',async()=>{
 const x=setup(async url=>{const name=url.match(/@([^/]+)/)[1];return {ok:true,text:async()=>html(name,2,[{url:`https://pull.tiktokcdn.com/${name}.flv`}])}});
 const handles=Array.from({length:20},(_,i)=>`user${i}`);await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles,expanded:true,reverse:true,grid2:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});
 let result=await x.api.message({type:'TLC_OVERVIEW_GET'});assert.equal(result.rows.length,20);assert.equal(result.rows[19].status,'online');assert.equal(result.config.reverse,true);assert.equal(result.config.grid2,true);
 await x.api.message({type:'TLC_OVERVIEW_RETRY',index:19,handle:'user19'});assert.equal(x.session['tlc-overview-retry-19'].handle,'user19');
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{expanded:false}});result=await x.api.message({type:'TLC_OVERVIEW_GET'});assert.equal(result.config.handles[19],'user19');
 await x.api.message({type:'TLC_OVERVIEW_RESET'});result=await x.api.message({type:'TLC_OVERVIEW_GET'});assert.equal(result.config.handles.every(h=>!h),true);
});

test('manual retry refreshes playing stream URLs only when skipOnline is disabled',async()=>{
 let count=0;const x=setup(async()=>{count++;return {ok:true,text:async()=>html('one',2,[{url:`https://pull.tiktokcdn.com/live-${count}.flv`}])}});
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],skipOnline:false}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});
 const sender={tab:{id:42},url:'chrome-extension://test/status-overview.html'};await x.api.message({type:'TLC_OVERVIEW_PLAYBACK',index:0,handle:'one',playing:true},sender);
 await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});assert.equal(count,2);assert.match((await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0].media[0].url,/live-2/);assert.equal(x.session['tlc-overview-retry-0'].handle,'one');
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{skipOnline:true}});await x.api.message({type:'TLC_OVERVIEW_CHECK'});await x.api.message({type:'TLC_OVERVIEW_RETRY',index:0,handle:'one'});assert.equal(count,2);
});

const response = data=>({ok:true,status:200,text:async()=>JSON.stringify(data)});
const denied={ok:false,status:403};
const profile = user=>({ok:true,status:200,text:async()=>'<script id="__UNIVERSAL_DATA_FOR_REHYDRATION__">'+JSON.stringify({__DEFAULT_SCOPE__:{'webapp.user-detail':{statusCode:0,userInfo:{user:{uniqueId:'one',privateAccount:false,...user}}}}})+'</script>'});
async function run(fetcher){
 const x=setup(fetcher,null,true);
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one']}});
 await x.api.message({type:'TLC_OVERVIEW_CHECK'});
 assert.equal(x.opened.length,0);
 return (await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0];
}
test('public empty roomId and LIVE 403',async()=>{
 assert.equal((await run(async url=>url.endsWith('@one')?profile({roomId:''}):denied)).status,'offline');
});
test('missing room, hidden profile, similar name, 403 or network failure stay yellow',async()=>{
 for(const data of [{},{roomId:null},{privateAccount:true,roomId:''},{uniqueId:'one2',roomId:''}]){
  assert.equal((await run(async url=>url.endsWith('@one')?profile(data):denied)).status,'error');
 }
 assert.equal((await run(async()=>denied)).status,'error');
 const row=await run(async()=>{throw Error('secret-token')});
 assert.equal(row.status,'error');assert.ok(!JSON.stringify(row).includes('secret-token'));
});
test('exact search wins and only real FLV bytes pass',async()=>{
 const urls=[];
 const row=await run(async url=>{
  urls.push(url);
  if(url.includes('search/user'))return response({status_code:0,user_list:[{user_info:{unique_id:'one2',room_id:'11'}},{user_info:{unique_id:'one',room_id:'22'}}]});
  if(url.includes('room_id=22'))return response({status_code:0,data:{status:2,id_str:'22',owner:{display_id:'one'},stream_url:{media:['good.flv','bad.flv','bad.m3u8','old.flv?expire=1'].map(path=>({url:'https://pull.tiktokcdn.com/'+path}))}}});
  if(url.endsWith('bad.m3u8'))return denied;
  return {ok:true,body:{getReader:()=>({read:async()=>({value:Buffer.from(url.endsWith('good.flv')?'FLV':'HTML')})})}};
 });
 assert.match(urls[0],/search\/user/);assert.match(urls[1],/room_id=22/);
 assert.equal(row.media.length,1);assert.match(row.media[0].url,/good.flv/);assert.ok(urls[2].endsWith('/live'));assert.equal(urls.length,6);
});
test('slow profile with roomId remains online without links',async()=>{
 const row=await run(async url=>{if(!url.endsWith('@one'))return denied;await new Promise(r=>setTimeout(r,5100));return profile({roomId:'1234567890123456789'})});
 assert.equal(row.status,'online');assert.equal(row.media.length,0);
});

test('parallel CDN and query variants survive tab capture',async()=>{
 const bg=fs.readFileSync(path.join(__dirname,'../browser-extension/background.js'),'utf8');
 const state={media:[]};
 const context={getState:async()=>state,setState:async()=>{},core:require('../browser-extension/content-core.js'),TLCPipelines:{publish:async()=>{}}};
 vm.runInNewContext(bg.match(/async function addMedia\([^]*?\n\}/)[0],context);
 const base='https://pull.tiktokcdn.com/path_hd.flv';
 const links=[base+'?a=1',base+'?a=2',base.replace('pull','pull2')+'?a=1',base+'?a=1&only_audio=1'];
 await context.addMedia(1,links,'network');await context.addMedia(1,links,'metadata');
 assert.deepEqual(Array.from(state.media,x=>x.url),links);
});
test('combine room, live, and tab URLs with same path and quality',async()=>{
 const links=Array.from({length:15},(_,i)=>({url:'https://pull.tiktokcdn.com/test_hd.flv?v='+i,quality:'720p'}));
 const captured={tabs:[{id:1,url:'https://www.tiktok.com/@one/live'}],states:{1:{media:links.slice(9)}},scans:[]};
 const x=setup(async url=>{
  if(url.includes('search/user'))return response({status_code:0,user_list:[{user_info:{unique_id:'one',room_id:'22'}}]});
  if(url.includes('room_id=22'))return response({status_code:0,data:{status:2,id_str:'22',owner:{display_id:'one'},stream_url:{media:links.slice(0,6)}}});
  if(url.endsWith('/live'))return {ok:true,text:async()=>html('one',2,links.slice(5,10))};
  return {ok:true,body:{getReader:()=>({read:async()=>({value:Buffer.from('FLV')})})}};
 },captured,true);
 await x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],maxLinks:30}});
 await x.api.message({type:'TLC_OVERVIEW_CHECK'});
 const row=(await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0];
 assert.deepEqual(Array.from(row.media,x=>x.url),links.map(x=>x.url));
});

test('manual checks accumulate verified links during playback, respect skip and isolate rooms',async()=>{
 let id='123',n=0,broken=false;
 const x=setup(async url=>{
  if(url.endsWith('/live')){
   n++;
   return {ok:true,text:async()=>html('one',2,[{url:'https://pull.tiktokcdn.com/test.flv?v='+n}]).replace('"status":2','"id_str":"'+id+'","status":2')};
  }
  if(!url.includes('tiktokcdn') || broken && url.endsWith('v=1'))return denied;
  return {ok:true,body:{getReader:()=>({read:async()=>({value:Buffer.from('FLV')})})}};
 },null,true);
 const config=skipOnline=>x.api.message({type:'TLC_OVERVIEW_SET',config:{handles:['one'],skipOnline}});
 const check=async()=>{await x.api.message({type:'TLC_OVERVIEW_CHECK'});return (await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0].media.length};
 await config(false);assert.equal(await check(),1);
 await x.api.message({type:'TLC_OVERVIEW_PLAYBACK',index:0,handle:'one',playing:true},{tab:{id:42},url:'chrome-extension://test/status-overview.html'});
 assert.equal(await check(),2);assert.equal(await check(),3);
 await config(true);assert.equal(await check(),3);assert.equal(n,3);
 await config(false);broken=true;assert.equal(await check(),3);
 id='456';assert.equal(await check(),1);
 await Promise.all([check(),check()]);assert.equal(n,7);
 assert.equal((await x.api.message({type:'TLC_OVERVIEW_GET'})).rows[0].media.length,3);
});
