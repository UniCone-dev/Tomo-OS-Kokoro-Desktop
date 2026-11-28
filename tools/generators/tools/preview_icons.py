import sys, io
sys.path.insert(0,'/home/claude/kokoro/src'); sys.argv=['x','/tmp/ic']
import build_icons as B, resvg_py
from PIL import Image
want = sys.stdin.read().split()
found={}
uid=0
for cat,names,kind,col,glyph,flat in B.REG:
    uid+=1
    for n in names: found[n]=(uid,cat,kind,col,glyph,flat)
def sheet(T,bg,path,sz=104,cols=10):
    rows=(len(want)+cols-1)//cols
    im=Image.new('RGB',(cols*sz+20,rows*sz+20),bg)
    for i,n in enumerate(want):
        if n not in found: print('missing',n); continue
        uid,cat,kind,col,glyph,flat=found[n]; c=col or B.J['asagi']
        s=B.svg_tile(T,kind,c,glyph(T,c),uid,flat)
        t=Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=s,width=sz,height=sz)))).convert('RGBA')
        im.paste(t,(10+(i%cols)*sz,10+(i//cols)*sz),t)
    im.save(path)
sheet(B.LIGHT,'#E6EBF4','/tmp/kde_icons_light.png'); sheet(B.DARK,'#232836','/tmp/kde_icons_dark.png')
