import re,json
from fontTools.svgLib.path import parse_path
from fontTools.pens.recordingPen import RecordingPen
s=open('/home/user/w/fonts/logo.js').read()
d=re.search(r'const SYM.*?d="([^"]+)"',s,re.S).group(1)
def flat(d,n=16):
    p=RecordingPen(); parse_path(d,p); out=[];cur=[]
    for op,a in p.value:
        if op=='moveTo': cur=[a[0]]
        elif op=='lineTo': cur.append(a[0])
        elif op=='curveTo':
            p0=cur[-1]
            for i in range(1,n+1):
                t=i/n;u=1-t; cur.append(tuple(u**3*p0[k]+3*u*u*t*a[0][k]+3*u*t*t*a[1][k]+t**3*a[2][k] for k in (0,1)))
        elif op=='qCurveTo': raise SystemExit('q')
        elif op in('closePath','endPath'): out.append(cur); cur=[]
    return out
c=flat(d); print(len(c),[len(x) for x in c]); json.dump(c,open('sym.json','w'))
xs=[p[0] for q in c for p in q]; ys=[p[1] for q in c for p in q]; print(min(xs),max(xs),min(ys),max(ys))
