// Печёт листы кадров мобов и боссов из ригов mobs.js, mobs2.js, bosses.js в art/mobs/<id>.png.
// Размеры берутся из scripts/mob_art.gd. Запуск: node tools/mob_art/make.js [id ...] (нужен playwright с chromium).
const {chromium}=require('playwright');const path=require('path');const fs=require('fs');
const gd=fs.readFileSync(path.join(__dirname,'..','..','scripts','mob_art.gd'),'utf8');
const num=k=>+gd.match(new RegExp('const '+k+' := ([0-9.]+)'))[1];
const mobs={};for(const m of gd.match(/const MOBS := \{([\s\S]*?)\}/)[1].matchAll(/"(\w+)": (\d+)/g))mobs[m[1]]=+m[2];
const bosses=[...gd.match(/const BOSSES := \[([^\]]*)\]/)[1].matchAll(/"(\w+)"/g)].map(m=>m[1]);
(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files']});
 const out=path.join(__dirname,'..','..','art','mobs');fs.mkdirSync(out,{recursive:true});
 const want=process.argv.slice(2);const ok=id=>!want.length||want.includes(id);
 for(const [id,U] of Object.entries(mobs)){if(!ok(id))continue;
  const p=await b.newPage({deviceScaleFactor:num('PX')});p.on('pageerror',e=>console.log('ERR',id,e.message));
  await p.goto('file://'+path.join(__dirname,'bake.html'));
  const [w,h]=await p.evaluate(a=>mobSheet(...a),[id,U,num('COLS'),num('WALK'),num('ATK'),num('FPS')]);
  await p.setViewportSize({width:w,height:h});
  await (await p.$('#o svg')).screenshot({path:path.join(out,id+'.png'),omitBackground:true});await p.close();console.log(id,w*num('PX'),h*num('PX'));}
 for(const k of bosses){const id='boss_'+k;if(!ok(id))continue;
  const p=await b.newPage({deviceScaleFactor:num('BOSS_PX')});p.on('pageerror',e=>console.log('ERR',id,e.message));
  await p.goto('file://'+path.join(__dirname,'bake.html'));
  const [w,h]=await p.evaluate(a=>bossSheet(...a),[k,num('BOSS_U'),num('BOSS_COLS'),num('BOSS_WALK'),num('BOSS_BAR'),num('BOSS_SLAM')]);
  await p.setViewportSize({width:w,height:h});
  await (await p.$('#o svg')).screenshot({path:path.join(out,id+'.png'),omitBackground:true});await p.close();console.log(id,w*num('BOSS_PX'),h*num('BOSS_PX'));}
 await b.close();})();
