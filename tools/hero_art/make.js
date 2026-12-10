// Печёт листы кадров героинь (вид сверху) из ригов *_top.js в art/heroes/*.png.
// Запуск: node tools/hero_art/make.js  (нужен playwright с chromium).
const {chromium}=require('playwright');const path=require('path');
(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files']});
 const p=await b.newPage({viewport:{width:1300,height:1300}});p.on('pageerror',e=>console.log('ERR',e.message));
 await p.goto('file://'+path.join(__dirname,'bake.html'));
 const out=path.join(__dirname,'..','..','art','heroes');
 for(const h of (process.argv.length>2?process.argv.slice(2):['witch','siren','twin_a','twin_b','keeper','mechanic','lamp'])){await p.evaluate(n=>sheet(n),h);await (await p.$('#o svg')).screenshot({path:path.join(out,h+'_top.png'),omitBackground:true});}
 if(process.argv.length>2){await b.close();return;}
 await p.evaluate(()=>fx());await (await p.$('#o svg')).screenshot({path:path.join(out,'top_fx.png'),omitBackground:true});
 await b.close();})();
