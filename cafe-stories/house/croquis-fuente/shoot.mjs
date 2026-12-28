import p from 'puppeteer-core';const a=process.argv.slice(2).map(Number);
const b=await p.launch({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:true,args:['--force-color-profile=srgb','--allow-file-access-from-files']});
const run=async(fs)=>{const g=await b.newPage();await g.setViewport({width:1080,height:1920});await g.goto('file://'+process.cwd()+'/index.html');await g.evaluate(()=>document.fonts.ready);
for(const f of fs){await g.evaluate(f=>seek(f),f);await g.screenshot({path:`frames/${String(f).padStart(4,'0')}.png`})}};
const all=a.length?a:[...Array(160).keys()];const n=a.length?1:4;
await Promise.all([...Array(n).keys()].map(i=>run(all.filter((_,j)=>j%n==i))));await b.close();
