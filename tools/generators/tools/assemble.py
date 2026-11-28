import sys, io
sys.path.insert(0,'/home/claude/kokoro/src')
import kde_plasmatheme as P, resvg_py
from PIL import Image
def render(svg, scale=1):
    return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg, zoom=scale)))).convert('RGBA')
def mock(svg, sh, name, W, H, pad_bg, S=0, scale=1):
    sheet = render(svg, scale)
    L = sh.layout[(False,name)]; R,E,x0,y0 = L['R'],L['E'],L['x0'],L['y0']
    crop = lambda x,y,w,h: sheet.crop((int(x*scale),int(y*scale),int((x+w)*scale),int((y+h)*scale)))
    out = Image.new('RGBA',(int(W*scale),int(H*scale)),(0,0,0,0))
    def put(im,x,y,w=None,h=None):
        if w and h: im = im.resize((max(1,int(w*scale)),max(1,int(h*scale))))
        out.alpha_composite(im,(int(x*scale),int(y*scale)))
    X={'l':x0,'m':x0+R,'r':x0+R+E}; Y={'l':y0,'m':y0+R,'r':y0+R+E}
    # corners
    put(crop(x0,y0,R,R),0,0); put(crop(x0+R+E,y0,R,R),W-R,0); put(crop(x0,y0+R+E,R,R),0,H-R); put(crop(x0+R+E,y0+R+E,R,R),W-R,H-R)
    put(crop(x0+R,y0,E,R),R,0,W-2*R,R); put(crop(x0+R,y0+R+E,E,R),R,H-R,W-2*R,R)
    put(crop(x0,y0+R,R,E),0,R,R,H-2*R); put(crop(x0+R+E,y0+R,R,E),W-R,R,R,H-2*R)
    put(crop(x0+R,y0+R,E,E),R,R,W-2*R,H-2*R)
    return out
def with_shadow(svg, sh, name, W, H, S, scale=1):
    # shadow pieces are in the same sheet: find via layout of sheet is complex -> render shadow ids by drawing shadow-only svg
    return None
if __name__=='__main__':
    import kde_colors as KC
    out=[]
    for label,(svgf,kw) in {'dialog':(P.dialog_svg,{}),'panel-floating':(P.panel_svg,{})}.items():
        svg,sh=svgf(1.0)
        name='floating-' if label=='panel-floating' else ''
        W,H=(520,76) if label=='panel-floating' else (440,300)
        m=mock(svg,sh,name,W,H,None,0,2)
        bg=Image.new('RGBA',(m.width+120,m.height+120),(214,222,238,255))
        bg.alpha_composite(m,(60,60)); out.append(bg)
    sheet=Image.new('RGB',(max(i.width for i in out),sum(i.height for i in out)),(214,222,238))
    y=0
    for i in out: sheet.paste(i,(0,y)); y+=i.height
    sheet.save('/tmp/mock_theme.png'); print(sheet.size)
