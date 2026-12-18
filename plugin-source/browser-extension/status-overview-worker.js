/* Monitor settings persist locally; signed media URLs stay in session storage. */
const TLCOverview = (() => {
  const CONFIG = 'tlc-overview-config', PREFIX = 'tlc-overview-row-', PLAYING = 'tlc-overview-playing-', SLOTS = 20, ALARM = 'tlc-overview-check';
  const normalize = value => String(value || '').trim().replace(/^@/, '').toLowerCase();
  const valid = handle => !handle || /^[a-z0-9._]{1,24}$/.test(handle);
  const blank = handle => ({ handle, status: 'unknown', media: [], checkedAt: null });
  async function config() {
    const data = (await chrome.storage.local.get(CONFIG))[CONFIG] || {};
    return { handles: Array.from({length: SLOTS}, (_, i) => normalize(data.handles?.[i])), interval: Math.max(1, Math.min(60, Math.round(Number(data.interval) || 5))), enabled: data.enabled !== false, maxLinks: Math.max(5, Math.min(30, Math.round(Number(data.maxLinks) || 5))), showLinks: data.showLinks === true, autoSort: data.autoSort === true, skipOnline: data.skipOnline === true, top: ['monitor','connection'].includes(data.top) ? data.top : '', expanded: data.expanded === true, reverse: data.reverse === true, grid2: data.grid2 === true };
  }
  async function rows() {
    const cfg = await config();
    const data = await chrome.storage.session.get(cfg.handles.map((_, i) => PREFIX + i));
    return cfg.handles.map((handle, i) => data[PREFIX + i]?.handle === handle ? { ...data[PREFIX + i], media: (data[PREFIX + i].media || []).filter(usable).slice(0, cfg.maxLinks) } : blank(handle));
  }
  async function configure(value) {
    const previous = await config();
    const handles = Array.from({length: SLOTS}, (_, i) => normalize((value.handles ?? previous.handles)?.[i]));
    if (handles.some(h => !valid(h))) throw new Error('Ungültiger Handle: nur Buchstaben, Zahlen, Punkt und Unterstrich verwenden.');
    const nonempty = handles.filter(Boolean);
    if (new Set(nonempty).size !== nonempty.length) throw new Error('Jeder Stream darf nur einmal eingetragen werden.');
    const interval = Math.max(1, Math.min(60, Math.round(Number(value.interval ?? previous.interval) || 5)));
    const enabled = value.enabled === undefined ? previous.enabled : Boolean(value.enabled);
    const maxLinks = Math.max(5, Math.min(30, Math.round(Number(value.maxLinks ?? previous.maxLinks) || 5)));
    const showLinks = value.showLinks === undefined ? previous.showLinks : Boolean(value.showLinks);
    const autoSort = value.autoSort === undefined ? previous.autoSort : Boolean(value.autoSort);
    const skipOnline = value.skipOnline === undefined ? previous.skipOnline : Boolean(value.skipOnline);
    const top = value.top === undefined ? previous.top : (['monitor','connection'].includes(value.top) ? value.top : '');
    const expanded = value.expanded === undefined ? previous.expanded : Boolean(value.expanded);
    const reverse = value.reverse === undefined ? previous.reverse : Boolean(value.reverse);
    const grid2 = value.grid2 === undefined ? previous.grid2 : Boolean(value.grid2);
    const updated = { handles, interval, enabled, maxLinks, showLinks, autoSort, skipOnline, top, expanded, reverse, grid2 };
    await chrome.storage.local.set({ [CONFIG]: updated });
    for (let i = 0; i < SLOTS; i++) if (previous.handles[i] !== handles[i]) await chrome.storage.session.remove(PREFIX + i);
    if (enabled) await chrome.alarms.create(ALARM, { periodInMinutes: interval });
    else await chrome.alarms.clear(ALARM);
    return { ok: true, config: updated, rows: await rows() };
  }
  function usable(item) {
    try {
      const u = new URL(item.url), expiry = u.searchParams.get('expire');
      return u.protocol === 'https:' && !u.username && !u.password &&
        /\.(?:flv|m3u8)$/i.test(u.pathname) && (expiry === null || Number(expiry)*1000 > Date.now());
    } catch { return false; }
  }
  async function playable(item) {
    if (!usable(item) || !/\.(?:tiktokcdn(?:-eu|-us|-in)?|ttlivecdn)\.com$/i.test(new URL(item.url).hostname)) return false;
    const controller=new AbortController(), timer=setTimeout(()=>controller.abort(),5000);
    try {
      const response=await fetch(item.url,{credentials:'omit',cache:'no-store',redirect:'error',signal:controller.signal});
      if (!response.ok || !response.body) return false;
      const reader=response.body.getReader();
      const signature=new URL(item.url).pathname.endsWith('.flv')?'FLV':'#EXTM3U';
      let prefix='';
      while (prefix.length<signature.length) {
        const {done,value}=await reader.read();
        if (done) return false;
        prefix+=String.fromCharCode(...value.subarray(0,signature.length-prefix.length));
      }
      return prefix===signature;
    } catch { return false; }
    finally {clearTimeout(timer);controller.abort();}
  }
  async function verified(items,limit) {
    const queue=[...new Map(items.filter(usable).map(x=>[x.url,x])).values()], ok=[];
    for (let i=0;i<queue.length && ok.length<limit;i+=4) {
      const group=queue.slice(i,i+4), checks=await Promise.all(group.map(playable));
      ok.push(...group.filter((_,j)=>checks[j]));
    }
    return ok.slice(0,limit);
  }
  async function rendered(handle) {
    if (!chrome.scripting?.executeScript) return false;
    const tabs = await chrome.tabs.query({url:'https://www.tiktok.com/*'});
    const eligible = tabs.filter(t => Boolean(t.incognito) === Boolean(chrome.extension?.inIncognitoContext));
    for (const kind of ['search','profile']) for (const tab of eligible) {
      const path = new URL(tab.url).pathname.toLowerCase();
      if (kind === 'search' ? !/^\/search(?:\/user)?\/?$/.test(path) : path !== '/@'+handle) continue;
      const [hit] = await chrome.scripting.executeScript({target:{tabId:tab.id},args:[handle],func:name=>{
        const target = '/@'+name;
        for (const a of document.querySelectorAll('a[href]')) {
          if (a.origin !== location.origin || !a.getClientRects().length) continue;
          const path = a.pathname.toLowerCase().replace(/\/$/,'');
          if (path !== target && path !== target+'/live') continue;
          if (!a.querySelector('img,[data-e2e="user-avatar"]')) continue;
          if (path.endsWith('/live') || [...a.querySelectorAll('span,div')].some(n=>n.innerText?.trim()==='LIVE' && n.getClientRects().length)) return true;
        }
        return false;
      }}).catch(()=>[]);
      if (hit?.result) return true;
    }
    return false;
  }
  async function probe(handle,maxLinks) {
    const trace = [];
    const result = (status,source,media=[]) => ({handle,status,source,trace,roomId,checkedAt:Date.now(),media:media.filter(usable)});
    async function read(stage,path,parse) {
      const controller = new AbortController(), timer = setTimeout(()=>controller.abort(),15000);
      const event = {stage}, start = Date.now();
      trace.push(event);
      try {
        const response = await fetch(path,{credentials:stage==='live'?'include':'omit',cache:'no-store',signal:controller.signal});
        event.http = response.status;
        if (!response.ok) { event.reason='http_error'; return; }
        const body = await response.text();
        if (!body.trim()) { event.reason='empty'; return; }
        const data = parse(body);
        if (!data) event.reason = /Please wait\s*(?:\.{3}|…)/i.test(body)?'interstitial':'missing_status_data';
        return data;
      } catch(e) {
        event.reason = controller.signal.aborted?'timeout':e instanceof SyntaxError?'invalid_status_data':'network_error';
      } finally { clearTimeout(timer); event.ms=Date.now()-start; }
    }
    const base = 'https://www.tiktok.com/';
    const script = (body,id) => {
      const value = body.match(new RegExp('<script\\b[^>]*\\bid=["\']'+id+'["\'][^>]*>([\\s\\S]*?)</script>','i'));
      return value && JSON.parse(value[1]);
    };
    const exact = user => normalize(user?.uniqueId ?? user?.unique_id) === handle;
    const idOf = user => {
      const id = user?.roomId ?? user?.room_id ?? user?.room_id_str;
      return typeof id==='string' && /^[1-9]\d{0,19}$/.test(id) ? id : '';
    };
    const badge = await rendered(handle).catch(()=>false);
    const search = await read('search',base+'api/search/user/full/?aid=1988&keyword='+encodeURIComponent(handle)+'&count=10&offset=0',body=>{
      const data=JSON.parse(body);
      if (data.status_code===0) return data.user_list?.map(x=>x.user_info).find(exact);
    });
    let roomId=idOf(search);
    const positive = badge || !!roomId || search?.is_live===true;
    const profile = roomId ? null : await read('profile',base+'@'+handle,body=>{
      const detail=script(body,'__UNIVERSAL_DATA_FOR_REHYDRATION__')?.__DEFAULT_SCOPE__?.['webapp.user-detail'];
      if (detail?.statusCode===0 && exact(detail.userInfo?.user)) return detail.userInfo.user;
    });
    roomId ||= idOf(profile);
    const media = room => core.inspectMetadata(room,{profileUniqueId:handle}).media;
    let roomResult;
    if (roomId) {
      const room=await read('room','https://webcast.tiktok.com/webcast/room/info/?aid=1988&room_id='+roomId,body=>{
        const data=JSON.parse(body), r=data.data;
        if (data.status_code===0 && normalize(r?.owner?.display_id)===handle && (!r.id_str || r.id_str===roomId)) return r;
      });
      if (Number(room?.status)===4) return result('offline','room');
      if (Number(room?.status)===2) {
        const found=result('online','room',media(room.stream_url || room.streamUrl || {}));
        roomResult=found;
      }
    }
    const info=await read('live',base+'@'+handle+'/live',body=>script(body,'SIGI_STATE')?.LiveRoom?.liveRoomUserInfo);
    const liveId=info?.liveRoom?.id_str || info?.liveRoom?.idStr;
    if (exact(info?.user) && !(roomId && liveId && String(liveId)!==roomId)) {
      if (typeof liveId==='string' && /^[1-9]\d{0,19}$/.test(liveId)) roomId ||= liveId;
      if (!roomResult && Number(info.liveRoom?.status)===4) return result('offline','live');
      if (Number(info.liveRoom?.status)===2) return result('online',roomResult?'room+live':'live',[...(roomResult?.media || []),...media(info.liveRoom)]);
    }
    if (roomResult) return roomResult;
    if (roomId || positive || profile?.isLive===true) return result('online',roomId?'roomId':'badge');
    if (profile && profile.privateAccount===false && !profile.secret && !profile.isEmbedBanned &&
        (profile.roomId==='' || profile.roomId==='0' || profile.isLive===false)) return result('offline','profile');
    const failure=result('error','unresolved');
    failure.reason=trace.at(-1)?.reason || (info?'identity_or_status':'missing_status_data');
    return failure;
  }
  async function capturedSources(handle) {
    if (!chrome.tabs?.query || typeof getState !== 'function') return [];
    const tabs = await chrome.tabs.query({url: 'https://www.tiktok.com/*'});
    const sources = new Map();
    for (const tab of tabs) {
      if (!Number.isInteger(tab.id) || normalize(core.liveHandleFromUrl(tab.url)) !== handle) continue;
      if (typeof chrome.extension?.inIncognitoContext === 'boolean' && Boolean(tab.incognito) !== chrome.extension.inIncognitoContext) continue;
      try { await chrome.tabs.sendMessage(tab.id, {type:'TLC_SCAN'}); } catch (_) { /* Existing network capture can still contain sources. */ }
      const state = await getState(tab.id);
      if (state.profileInfo?.uniqueId && normalize(state.profileInfo.uniqueId)!==handle) continue;
      if (tab.url && chrome.tabs.get && (await chrome.tabs.get(tab.id)).url!==tab.url) continue;
      for (const item of state.media || []) {
        try {
          if (!usable(item)) continue;
          sources.set(item.url, item);
        } catch (_) { /* Ignore malformed media URLs. */ }
      }
    }
    return [...sources.values()];
  }
  async function playing(handle, index) {
    const data = await chrome.storage.session.get(null);
    for (const [key, item] of Object.entries(data)) {
      if (!key.startsWith(PLAYING) || item?.handle !== handle || item?.index !== index) continue;
      if (Date.now() - Number(item.updatedAt || 0) > 45000) { await chrome.storage.session.remove(key); continue; }
      const tab = await chrome.tabs.get(item.tabId).catch(() => null);
      if (tab?.url?.startsWith(chrome.runtime.getURL('status-overview.html'))) return true;
      await chrome.storage.session.remove(key);
    }
    return false;
  }
  let checking = null;
  const checkingSlots = new Map();
  function checkSlot(index, forced = false, manual = false) {
    if (checkingSlots.has(index)) return forced || manual ? checkingSlots.get(index).then(() => checkSlot(index, forced, manual)) : checkingSlots.get(index);
    const task = (async () => {
      const cfg = await config(), previous = (await rows())[index], handle = cfg.handles[index];
      if (!handle) return;
      const hasLinks = previous.media?.some(item => item?.url);
      if (!forced && ((cfg.skipOnline && previous.status === 'online' && hasLinks) || (!manual && (previous.status !== 'online' || hasLinks) && await playing(handle, index)))) return;
      const key = PREFIX + index;
      await chrome.storage.session.set({ [key]: previous.status === 'online' ? { ...previous, checking: true } : { ...blank(handle), status: 'checking' } });
      let result;
      try {
        result = await probe(handle, cfg.maxLinks);
        if (result.status !== 'offline') {
          const captured=await capturedSources(handle).catch(()=>[]);
          const sameRoom=result.status==='online' && result.roomId && previous.roomId===result.roomId;
          const prior=sameRoom ? previous.media.filter(usable) : [];
          const oldUrls=new Set(prior.map(item=>item.url));
          const candidates=[...result.media,...captured,...prior];
          const unique=new Set(candidates.map(x=>x.url)).size;
          result.media=await verified(candidates,cfg.maxLinks);
          if (result.media.length && result.status==='error') {
            result.status='online'; result.source='live_tab'; delete result.reason;
          }
          result.trace.push({stage:'Medien',reason:
            unique+' verschiedene URLs, '+(candidates.length-unique)+' identisch, '+
            result.media.length+' geprüft und gültig, davon '+result.media.filter(x=>!oldUrls.has(x.url)).length+' neu, Limit '+cfg.maxLinks});
        }
      }
      catch (error) {
        const known = ['http_error', 'interstitial', 'missing_status_data', 'invalid_status_data', 'identity_mismatch', 'ambiguous_status'];
        const reason = error?.name === 'AbortError' ? 'timeout' : known.includes(error?.message) ? error.message : 'network_error';
        result = { handle, status: 'error', media: [], checkedAt: Date.now(), reason };
      }
      if ((await config()).handles[index] !== handle) return;
      if (!manual && !forced && hasLinks && await playing(handle, index)) {
        const current = (await chrome.storage.session.get(key))[key];
        if (current?.handle === handle && current.checking) await chrome.storage.session.set({ [key]: { ...current, checking: false } });
      } else await chrome.storage.session.set({ [key]: result });
    })().finally(() => { checkingSlots.delete(index); });
    checkingSlots.set(index, task);
    return task;
  }
  function start(manual=false) {
    if (checking) return manual ? checking.then(()=>start(true)) : checking;
    let next = 0;
    checking = Promise.all(Array.from({length: 4}, async () => { while (next < SLOTS) await checkSlot(next++,false,manual); })).finally(() => { checking = null; });
    return checking;
  }
  chrome.alarms.onAlarm.addListener(alarm => { if (alarm.name === ALARM) config().then(c => c.enabled && start()).catch(() => {}); });
  chrome.runtime.onStartup.addListener(() => config().then(c => c.enabled && chrome.alarms.create(ALARM, { periodInMinutes: c.interval })).catch(() => {}));
  async function message(msg, sender = {}) {
    if (msg.type === 'TLC_OVERVIEW_PLAYBACK') {
      const tabId = sender.tab?.id, index = msg.index;
      if (!Number.isInteger(tabId) || !Number.isInteger(index) || index < 0 || index >= SLOTS || !String(sender.url || '').startsWith(chrome.runtime.getURL('status-overview.html'))) throw new Error('Ungültiger Player.');
      const key = `${PLAYING}${tabId}-${index}`;
      if (!msg.playing) await chrome.storage.session.remove(key);
      else { const cfg = await config(); const handle = normalize(msg.handle); if (handle && cfg.handles[index] === handle) await chrome.storage.session.set({ [key]: { tabId, index, handle, updatedAt: Date.now() } }); }
      return { ok: true };
    }
    if (msg.type === 'TLC_OVERVIEW_GET') return { ok: true, config: await config(), rows: await rows() };
    if (msg.type === 'TLC_OVERVIEW_SET') return configure(msg.config || {});
    if (msg.type === 'TLC_OVERVIEW_RETRY') {
      const index = msg.index, cfg = await config();
      if (!Number.isInteger(index) || index < 0 || index >= SLOTS || !cfg.handles[index] || cfg.handles[index] !== normalize(msg.handle)) throw new Error('Stream nicht gefunden.');
      const row = (await rows())[index];
      if (row.status !== 'online') throw new Error('Stream ist nicht online.');
      if (!cfg.skipOnline || !row.media?.some(item => item.url)) {
        await checkSlot(index, true);
        const current = (await rows())[index];
        if (current.handle !== cfg.handles[index] || current.status !== 'online' || !current.media?.some(item => item.url)) return { ok: true };
      }
      await chrome.storage.session.set({ ['tlc-overview-retry-' + index]: { handle: cfg.handles[index], nonce: Math.random() } });
      return { ok: true };
    }
    if (msg.type === 'TLC_OVERVIEW_RESET') return configure({ ...(await config()), handles: Array(SLOTS).fill('') });
    if (msg.type === 'TLC_OVERVIEW_CHECK') { await start(true); return { ok: true }; }
    if (msg.type === 'TLC_OVERVIEW_OPEN') {
      if (!Number.isInteger(msg.windowId)) throw new Error('Browserfenster konnte nicht bestimmt werden.');
      await chrome.tabs.create({ windowId: msg.windowId, url: chrome.runtime.getURL('status-overview.html') });
      return { ok: true };
    }
    return { ok: false, error: 'Unbekannte Aktion' };
  }
  return { message };
})();
