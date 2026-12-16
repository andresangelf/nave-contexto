import base64,sys
t=open('/tmp/build/template.html').read()
b64=lambda p:base64.b64encode(open(p,'rb').read()).decode()
rep={
 '{{FONT_INTER_LATIN}}':b64('/tmp/fonts/NGSwv5HMAFg6IuGlBNMjxLsH8ahuQ2e8.woff2'),
 '{{FONT_INTER_EXT}}':b64('/tmp/fonts/NGSwv5HMAFg6IuGlBNMjxLsJ8ahuQ2e8Smg.woff2'),
 '{{FONT_MONO}}':b64('/tmp/fonts/tDbv2o-flEEny0FZhsfKu5WU4zr3E_BX0PnT8RD8yKwBNntkaToggR7BYRbKPxDcwgknk-4.woff2'),
 '{{IMG_CECY}}':'data:image/webp;base64,'+b64('/tmp/build/assets/cecy.webp'),
 '{{IMG_DORITA}}':'data:image/webp;base64,'+b64('/tmp/build/assets/dorita.webp'),
 '{{IMG_MIRIAN}}':'data:image/webp;base64,'+b64('/tmp/build/assets/mirian.webp'),
 '{{LOGO}}':open('/tmp/build/assets/logo.svg').read(),
 '{{PROGRAM}}':'Gracias por hacer tu Recap con nosotras.',
 '{{QR}}':'',
}
for k,v in rep.items(): t=t.replace(k,v)
assert '{{' not in t
open(sys.argv[1],'w').write(t)
print(len(t)//1024,'KB')
