// Tests actual helpers from index.html in an isolated VM. No live database.
const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync('index.html','utf8');
const scripts=[...html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)].map(x=>x[1]);
const src=scripts.find(s=>s.includes('const STANDARD_CLASSES'));
const std=src.slice(src.indexOf('const STANDARD_CLASSES'),src.indexOf('function safeGet'));
const helpers=src.slice(src.indexOf('function extractGradeNumber'),src.indexOf('// Ensures selected class'));
const auth=src.slice(src.indexOf('async function verifiedProfile'),src.indexOf('function showAppShell'));
const date=src.slice(src.indexOf('function todayISO'),src.indexOf('function dedupeById'));
const ctx=vm.createContext({state:{data:{kelas:[]}},Intl,Date});
vm.runInContext(std+helpers+auth+date,ctx);
const run=s=>vm.runInContext(s,ctx);
assert.equal(run('getAvailableClasses("Semua").length'),12);
assert.equal(run('getAvailableClasses("Paket A").length'),6);
assert.equal(run('getAvailableClasses("Paket B").length'),3);
assert.equal(run('getAvailableClasses("Paket C").length'),3);
run(`state.data.kelas=[{id:'real10',nama_kelas:'X',paket:'Paket C',tingkat:'Kelas 10',tahun_ajaran:'2026/2027'}]`);
assert.equal(run('getAvailableClasses("Paket C").length'),3);
assert.equal(run('getAvailableClasses("Paket C")[0].id'),'real10');
assert.match(run('todayISO()'),/^\d{4}-\d{2}-\d{2}$/);
(async()=>{
 ctx.state.supabase={from:()=>({select:()=>({eq:()=>({single:async()=>({data:{role:'guru',aktif:true,nama:'Guru Uji'}})})})})};
 assert.equal((await run('verifiedProfile({id:"u1",email:"test@example.com"})')).role,'guru');
 ctx.state.supabase={from:()=>({select:()=>({eq:()=>({single:async()=>({data:{role:'admin',aktif:false}})})})})};
 await assert.rejects(run('verifiedProfile({id:"u1"})'));
 console.log('PASS: 9 assertions — class filters, real class preference, date, role and inactive profile.');
})().catch(e=>{console.error(e);process.exitCode=1;});
