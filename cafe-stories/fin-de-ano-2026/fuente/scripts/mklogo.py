import re
s=open('dl/logo/logo.svg',encoding='utf8').read()
g=re.findall(r'<g transform="translate\((\d+),(\d+)\)">|<path[^>]*? d="([^"]+)"[^>]*?>',s)
out=[];tx=ty=0;grp=0;res={0:[],1:[],2:[]}
for x,y,d in g:
    if x: tx,ty=int(x),int(y);grp+=1
    else: res[grp].append(d)
assert [len(res[i]) for i in range(3)]==[1,4,3],[len(res[i]) for i in range(3)]
P=lambda ds,c:''.join(f'<path fill="{c}" d="{d}"/>' for d in ds)
def logo(sym,word,cafe): return P(res[0],sym)+f'<g transform="translate(134,0)">{P(res[1],word)}</g><g transform="translate(626,14)">{P(res[2],cafe)}</g>'
js='const LOGO=(s="#E55C41",w="#FFF5EE",c="#EFA441",W=340,x=96,y=252)=>`<svg class="logo" style="position:absolute;left:${x}px;top:${y}px" width="${W}" height="${W*120/870}" viewBox="0 0 870 120">'+logo('${s}','${w}','${c}')+'</svg>`;\nconst SYM=(c="#E55C41",W=100)=>`<svg width="${W}" height="${W}" viewBox="0 0 116 116">'+P(res[0],'${c}')+'</svg>`;\n'
open('st/logo.js','w').write(js);print(len(js))
