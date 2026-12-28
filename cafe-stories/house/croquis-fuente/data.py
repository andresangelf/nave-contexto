# Extrae de OpenStreetMap las calles y hitos del croquis (metros respecto a Nave Café)
import json,math
d=json.load(open('../map/osm.json'))['elements'];O=(13.7031576,-89.2352226)
P=lambda g:[[round((p['lon']-O[1])*108150,1),round((p['lat']-O[0])*110600,1)] for p in g if p]
W={'primary':3,'secondary':2,'trunk':2}
roads=[];b={}
for e in d:
    t=e.get('tags',{})
    if t.get('highway') in('primary','secondary','tertiary','residential','trunk'):
        g=P(e['geometry'])
        if any(-200<x<460 and -330<y<300 for x,y in g): roads.append({'w':W.get(t['highway'],1),'p':g,'id':e['id']})
    if e['id']==14753784: b['paseo']=[P(m['geometry']) for m in e['members'] if m['role']=='outer'][0]
    if e['id']==378173458: b['galaxy']=P(e['geometry'])
    if e['id']==378173447: b['fuente']=P(e['geometry'])
json.dump({'roads':roads,'b':b},open('data.json','w'));print(len(roads),b.keys())
