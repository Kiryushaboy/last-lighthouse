const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();
for (const [n,w,h,s] of [['face',300,290,1],['top',192,192,1]]){const p=await b.newPage({viewport:{width:w,height:h},deviceScaleFactor:s});await p.goto('file://'+__dirname+'/'+n+'.html');await p.waitForTimeout(300);await p.screenshot({path:__dirname+'/anya_'+n+'.png',omitBackground:true});}
await b.close();})();
