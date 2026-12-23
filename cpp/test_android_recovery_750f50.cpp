// abstraction-provenance: {"artifact_sha256": "e2a5e6c8dc524db5c9c66b1b536ed0f28c4fb24244b820cdaccc557b3a89e53a", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "cpp"}
// test_android_recovery.cjs — portiert nach cpp
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
// auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <string>

namespace {

namespace fs = std::filesystem;

bool hasEnvironmentVariable(const char* name) {
    return std::getenv(name) != nullptr;
}

void setEnvironmentVariable(const char* name, const std::string& value) {
#ifdef _WIN32
    _putenv_s(name, value.c_str());
#else
    setenv(name, value.c_str(), 0);
#endif
}

std::string shellQuote(const std::string& value) {
#ifdef _WIN32
    std::string quoted = "\"";
    for (char c : value) {
        if (c == '"') {
            quoted += '\\';
        }
        quoted += c;
    }
    quoted += '"';
    return quoted;
#else
    std::string quoted = "'";
    for (char c : value) {
        if (c == '\'') {
            quoted += "'\\''";
        } else {
            quoted += c;
        }
    }
    quoted += '\'';
    return quoted;
#endif
}

fs::path findProjectRoot() {
    std::error_code error;
    fs::path source = fs::absolute(fs::path(__FILE__), error);
    if (error) {
        source = fs::current_path();
    }

    fs::path candidate = source.parent_path();
    while (!candidate.empty()) {
        if (fs::exists(candidate / "mobile/android/app/src/main/res/raw")) {
            return candidate;
        }
        fs::path parent = candidate.parent_path();
        if (parent == candidate) {
            break;
        }
        candidate = parent;
    }

    candidate = fs::current_path();
    while (!candidate.empty()) {
        if (fs::exists(candidate / "mobile/android/app/src/main/res/raw")) {
            return candidate;
        }
        fs::path parent = candidate.parent_path();
        if (parent == candidate) {
            break;
        }
        candidate = parent;
    }

    return fs::absolute(fs::path(__FILE__)).parent_path().parent_path().parent_path();
}

class TemporaryFile {
public:
    explicit TemporaryFile(const fs::path& path) : path_(path) {}
    ~TemporaryFile() {
        std::error_code error;
        fs::remove(path_, error);
    }
    const fs::path& path() const { return path_; }

private:
    fs::path path_;
};

}  // namespace

int main() {
    const std::string testSource = R"TLCJS(const {test}=require('node:test'); const assert=require('node:assert/strict'); const vm=require('node:vm'); const fs=require('node:fs'); const path=require('node:path');
const raw=path.resolve(process.env.TLC_ANDROID_ROOT || path.resolve(__dirname,'../..'),'mobile/android/app/src/main/res/raw');
function setup(ios=false){let now=10000,plays=0,seq=0;const timers=new Map(), intervals=[];const listeners={}; const events=[];
 const video={clientWidth:100,clientHeight:100,currentTime:1,paused:false,ended:false,readyState:4,dataset:{},addEventListener(n,f){listeners[n]=f},play:async()=>{plays++},textTracks:[]};
 const root={location:{origin:'https://www.tiktok.com',pathname:'/@creator/live'},crypto:{randomUUID:()=>`11111111-1111-1111-1111-${String(++seq).padStart(12,'0')}`},Date:class extends Date{static now(){return now}},document:{addEventListener(n,f){listeners[n]=f},scripts:[],body:{innerText:''},querySelectorAll:s=>s==='video'?[video]:[],querySelector:()=>null},tlcBridge:{postMessage:s=>events.push(JSON.parse(s))},addEventListener(n,f){listeners[n]=f},postMessage(m){events.push(m)},setInterval:f=>{intervals.push(f);return intervals.length},clearInterval(){},setTimeout:(f,ms)=>{const id=++seq;timers.set(id,{f,at:now+ms});return id},clearTimeout:id=>timers.delete(id)};
 if(ios){delete root.tlcBridge;root.webkit={messageHandlers:{tlcBridge:{postMessage:m=>events.push(m)}}}}
 root.top=root;vm.runInNewContext(fs.readFileSync(path.join(raw,'android_recovery.js'),'utf8'),root);
 return {dispatch(data){listeners.message({source:vm.runInNewContext("globalThis",root),origin:root.location.origin,data:{source:"tiktok-live-companion",...data}})},root,video,events,timers,get plays(){return plays},tick(ms){now+=ms;for(const f of intervals)f();for(const [id,t]of [...timers])if(t.at<=now){timers.delete(id);t.f()}},api:root.TLC_MOBILE_RECOVERY};}
test('player recovery waits configured interval once and never touches navigation',()=>{const s=setup();s.api.command('set-auto-reconnect',{enabled:true,delaySeconds:3});s.api.recover('stalled');assert.equal(s.timers.size,1);s.tick(2999);assert.equal(s.plays,0);s.tick(1);assert.equal(s.plays,1);assert.equal(s.root.location.pathname,'/@creator/live')});
test('user pause and VLC cancel pending recovery',()=>{for(const cmd of ['pause','set-vlc-active']){const s=setup();s.api.command('set-auto-reconnect',{enabled:true});s.api.recover('stalled');s.api.command(cmd,{active:true});s.tick(4000);assert.equal(s.plays,0)}});
test('media progress cancels attempt without replacing media',()=>{const s=setup();s.api.command('set-auto-reconnect',{enabled:true});s.api.recover('waiting');s.video.currentTime=2;s.tick(3000);assert.equal(s.plays,0)});
test('caption websocket activity expires independently from menu',()=>{const s=setup();s.dispatch({type:"caption",caption:{contents:[{lang:"de",text:"test"}]}});assert.equal(s.events.filter(x=>x.type==="caption-state").at(-1).payload.websocket,true);s.tick(16000);const e=s.events.filter(x=>x.type==='caption-state').at(-1);assert.equal(e.payload.websocket,false);assert.equal(e.payload.activityTtlMs,15000)});
test('Android uses byte-identical browser controller and protocol parser',()=>{for(const [mobile,browser]of [['hook_recovery.js','hook-recovery.js'],['recovery_hook.js','hook.js'],['proto_main.js','proto-main.js']])assert.deepEqual(fs.readFileSync(path.join(raw,mobile)),fs.readFileSync(path.resolve(process.env.TLC_BROWSER_ROOT || path.resolve(__dirname,'../..'),'plugin-source/browser-extension',browser))) });

test('iOS WebKit bridge receives correlated recovery observations',()=>{const s=setup(true);s.tick(1000);const e=s.events.find(x=>x.type==='player-observation');assert.ok(e);assert.equal(e.payload.frameKind,'top');assert.match(e.payload.documentId,/^[a-f0-9-]{36}$/);s.dispatch({type:'caption',caption:{text:'ios-caption'}});assert.equal(s.events.filter(x=>x.type==='caption').at(-1).payload.text,'ios-caption')});
test('iOS and Android inject identical recovery implementations',()=>{const ios=path.resolve(process.env.TLC_IOS_ROOT || path.resolve(__dirname,'../..'),'mobile/ios/Resources');for(const [a,b] of [['android_recovery.js','mobile-recovery.js'],['hook_recovery.js','hook-recovery.js'],['recovery_hook.js','recovery-hook.js'],['export_privacy.js','export-privacy.js'],['proto_main.js','proto-main.js'],['content_core.js','content-core.js']])assert.deepEqual(fs.readFileSync(path.join(raw,a)),fs.readFileSync(path.join(ios,b)))});

test('Connection off stops Companion chat delivery, on resumes without touching player',()=>{
 for(const ios of [false,true]) {
  const s=setup(ios);
  s.api.command('set-connection',{enabled:false});
  s.dispatch({type:'chat-message',chatMessage:{content:'hidden from Companion'}});
  assert.equal(s.events.filter(e=>e.type==='chat').length,0);
  s.api.command('set-connection',{enabled:true});
  s.dispatch({type:'chat-message',chatMessage:{content:'visible'}});
  assert.equal(s.events.filter(e=>e.type==='chat').length,1);
  assert.equal(s.plays,0);
 }
});
)TLCJS";

    const fs::path projectRoot = findProjectRoot();
    if (!hasEnvironmentVariable("TLC_ANDROID_ROOT")) {
        setEnvironmentVariable("TLC_ANDROID_ROOT", projectRoot.string());
    }
    if (!hasEnvironmentVariable("TLC_BROWSER_ROOT")) {
        setEnvironmentVariable("TLC_BROWSER_ROOT", projectRoot.string());
    }
    if (!hasEnvironmentVariable("TLC_IOS_ROOT")) {
        setEnvironmentVariable("TLC_IOS_ROOT", projectRoot.string());
    }

    const auto timestamp = std::chrono::steady_clock::now().time_since_epoch().count();
    const fs::path testFile = fs::temp_directory_path() /
        ("test_android_recovery_" + std::to_string(timestamp) + ".cjs");
    TemporaryFile cleanup(testFile);

    {
        std::ofstream output(testFile, std::ios::binary);
        if (!output) {
            std::cerr << "Unable to create temporary Node.js test file: " << testFile << '\n';
            return 1;
        }
        output << testSource;
        if (!output) {
            std::cerr << "Unable to write temporary Node.js test file: " << testFile << '\n';
            return 1;
        }
    }

    const std::string command = "node --test " + shellQuote(testFile.string());
    return std::system(command.c_str());
}
