const {chromium}=require('playwright'),{spawn}=require('child_process');const [,,a,b,o]=process.argv;
(async()=>{const br=await chromium.launch({args:['--font-render-hinting=none']});const p=await br.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>console.log('ERR',e.message));await p.goto('http://localhost:8099/story.html');await p.evaluate(()=>window.go);const c=await p.context().newCDPSession(p);
const f=spawn('ffmpeg',['-v','error','-y','-f','image2pipe','-c:v','png','-framerate','60','-i','-','-c:v','libx264','-preset','ultrafast','-crf','8','-pix_fmt','yuv444p',o]);f.stderr.pipe(process.stderr);
for(let i=+a;i<+b;i++){await p.evaluate(t=>{seek(t);return new Promise(r=>requestAnimationFrame(()=>r()))},i/60);const s=await c.send('Page.captureScreenshot',{format:'png',optimizeForSpeed:true});if(!f.stdin.write(Buffer.from(s.data,'base64')))await new Promise(r=>f.stdin.once('drain',r))}
f.stdin.end();await new Promise(r=>f.on('close',r));await br.close()})()
