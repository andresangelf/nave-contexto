const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1080,height:1920}});
fs.mkdirSync('/tmp/ov/png',{recursive:true});
for(const f of fs.readdirSync('/tmp/ov').filter(x=>x.endsWith('.html')).sort()){await p.goto('file:///tmp/ov/'+f);await p.waitForTimeout(300);await p.screenshot({path:'/tmp/ov/png/Recap2026_Story_'+f.replace('.html','.png'),omitBackground:true});}
await b.close();})();
