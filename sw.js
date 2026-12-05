// Cache only the public app shell. Never cache authenticated data or API responses.
const CACHE_NAME='sim-pkbm-mubtadiin-v3.1.0';
const APP_SHELL=['/','/index.html','/manifest.json','/config.js','/icons/icon-192.png','/icons/icon-512.png','/icons/apple-touch-icon.png'];
self.addEventListener('install',event=>event.waitUntil(caches.open(CACHE_NAME).then(cache=>cache.addAll(APP_SHELL)).then(()=>self.skipWaiting())));
self.addEventListener('activate',event=>event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('sim-pkbm-mubtadiin-')&&k!==CACHE_NAME).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',event=>{
 const req=event.request,url=new URL(req.url);
 if(req.method!=='GET'||url.origin!==self.location.origin||!APP_SHELL.includes(url.pathname)||url.search)return;
 event.respondWith(fetch(req).then(res=>{if(res.ok){const copy=res.clone();event.waitUntil(caches.open(CACHE_NAME).then(cache=>cache.put(req,copy)));}return res;}).catch(async()=>await caches.match(req)|| (req.mode==='navigate'?await caches.match('/index.html'):Response.error()) || Response.error()));
});
