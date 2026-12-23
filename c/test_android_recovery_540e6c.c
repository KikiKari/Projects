// abstraction-provenance: {"artifact_sha256": "c126612fb04644137d7ecb9138495702d959b1ffb3f7084e72b971d637febcef", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "c"}
// test_android_recovery.cjs — portiert nach c
// Quelle: javascript, Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <process.h>

int main(void)
{
    char filename[128];
    char command[256];
    FILE *file;
    int status;

    snprintf(filename, sizeof(filename), ".test_android_recovery_%ld.cjs",
             (long)getpid());

    file = fopen(filename, "wb");
    if (file == NULL) {
        perror("Could not create test file");
        return 1;
    }

    if (fputs(
        "const {test}=require('node:test'); const assert=require('node:assert/strict'); const vm=require('node:vm'); const fs=require('node:fs'); const path=require('node:path');\n"
        "const raw=path.resolve(__dirname,'../../mobile/android/app/src/main/res/raw');\n"
        "function setup(ios=false){let now=10000,plays=0,seq=0;const timers=new Map(), intervals=[];const listeners={}; const events=[];\n"
        " const video={clientWidth:100,clientHeight:100,currentTime:1,paused:false,ended:false,readyState:4,dataset:{},addEventListener(n,f){listeners[n]=f},play:async()=>{plays++},textTracks:[]};\n"
        " const root={location:{origin:'https://www.tiktok.com',pathname:'/@creator/live'},crypto:{randomUUID:()=>`11111111-1111-1111-1111-${String(++seq).padStart(12,'0')}`},Date:class extends Date{static now(){return now}},document:{scripts:[],body:{innerText:''},querySelectorAll:s=>s==='video'?[video]:[],querySelector:()=>null},tlcBridge:{postMessage:s=>events.push(JSON.parse(s))},addEventListener(n,f){listeners[n]=f},postMessage(m){events.push(m)},setInterval:f=>{intervals.push(f);return intervals.length},clearInterval(){},setTimeout:(f,ms)=>{const id=++seq;timers.set(id,{f,at:now+ms});return id},clearTimeout:id=>timers.delete(id)};\n"
        " if(ios){delete root.tlcBridge;root.webkit={messageHandlers:{tlcBridge:{postMessage:m=>events.push(m)}}}}\n"
        " root.top=root;vm.runInNewContext(fs.readFileSync(path.join(raw,'android_recovery.js'),'utf8'),root);\n"
        " return {dispatch(data){listeners.message({source:vm.runInNewContext(\"globalThis\",root),origin:root.location.origin,data:{source:\"tiktok-live-companion\",...data}})},root,video,events,timers,get plays(){return plays},tick(ms){now+=ms;for(const f of intervals)f();for(const [id,t]of [...timers])if(t.at<=now){timers.delete(id);t.f()}},api:root.TLC_MOBILE_RECOVERY};}\n"
        "test('player recovery waits configured interval once and never touches navigation',()=>{const s=setup();s.api.command('set-auto-reconnect',{enabled:true,delaySeconds:3});s.api.recover('stalled');assert.equal(s.timers.size,1);s.tick(2999);assert.equal(s.plays,0);s.tick(1);assert.equal(s.plays,1);assert.equal(s.root.location.pathname,'/@creator/live')});\n"
        "test('user pause and VLC cancel pending recovery',()=>{for(const cmd of ['pause','set-vlc-active']){const s=setup();s.api.command('set-auto-reconnect',{enabled:true});s.api.recover('stalled');s.api.command(cmd,{active:true});s.tick(4000);assert.equal(s.plays,0)}});\n"
        "test('media progress cancels attempt without replacing media',()=>{const s=setup();s.api.command('set-auto-reconnect',{enabled:true});s.api.recover('waiting');s.video.currentTime=2;s.tick(3000);assert.equal(s.plays,0)});\n"
        "test('caption websocket activity expires independently from menu',()=>{const s=setup();s.dispatch({type:\"caption\",caption:{contents:[{lang:\"de\",text:\"test\"}]}});assert.equal(s.events.filter(x=>x.type===\"caption-state\").at(-1).payload.websocket,true);s.tick(16000);const e=s.events.filter(x=>x.type==='caption-state').at(-1);assert.equal(e.payload.websocket,false);assert.equal(e.payload.activityTtlMs,15000)});\n"
        "test('Android uses byte-identical browser controller and protocol parser',()=>{for(const [mobile,browser]of [['hook_recovery.js','hook-recovery.js'],['recovery_hook.js','hook.js'],['proto_main.js','proto-main.js']])assert.deepEqual(fs.readFileSync(path.join(raw,mobile)),fs.readFileSync(path.resolve(__dirname,'../browser-extension',browser))) });\n"
        "test('iOS WebKit bridge receives correlated recovery observations',()=>{const s=setup(true);s.tick(1000);const e=s.events.find(x=>x.type==='player-observation');assert.ok(e);assert.equal(e.payload.frameKind,'top');assert.match(e.payload.documentId,/^[a-f0-9-]{36}$/);s.dispatch({type:'caption',caption:{text:'ios-caption'}});assert.equal(s.events.filter(x=>x.type==='caption').at(-1).payload.text,'ios-caption')});\n"
        "test('iOS and Android inject identical recovery implementations',()=>{const ios=path.resolve(__dirname,'../../mobile/ios/Resources');for(const [a,b] of [['android_recovery.js','mobile-recovery.js'],['hook_recovery.js','hook-recovery.js'],['recovery_hook.js','recovery-hook.js'],['export_privacy.js','export-privacy.js'],['proto_main.js','proto-main.js'],['content_core.js','content-core.js']])assert.deepEqual(fs.readFileSync(path.join(raw,a)),fs.readFileSync(path.join(ios,b)))});\n"
        "test('Connection off stops Companion chat delivery, on resumes without touching player',()=>{\n"
        " for(const ios of [false,true]) {\n"
        "  const s=setup(ios);\n"
        "  s.api.command('set-connection',{enabled:false});\n"
        "  s.dispatch({type:'chat-message',chatMessage:{content:'hidden from Companion'}});\n"
        "  assert.equal(s.events.filter(e=>e.type==='chat').length,0);\n"
        "  s.api.command('set-connection',{enabled:true});\n"
        "  s.dispatch({type:'chat-message',chatMessage:{content:'visible'}});\n"
        "  assert.equal(s.events.filter(e=>e.type==='chat').length,1);\n"
        "  assert.equal(s.plays,0);\n"
        " }\n"
        "});\n",
        file) == EOF) {
        fclose(file);
        remove(filename);
        fprintf(stderr, "Could not write test file\n");
        return 1;
    }

    if (fclose(file) != 0) {
        perror("Could not close test file");
        remove(filename);
        return 1;
    }

    snprintf(command, sizeof(command), "node --test ./%s", filename);
    status = system(command);
    remove(filename);

    if (status == -1) {
        perror("Could not run Node.js");
        return 1;
    }

    return status;
}
