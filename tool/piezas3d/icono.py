"""El ícono de la app y el de arranque de noche, a partir de crudo/logo.png.
uso: python icono.py   (necesita numpy, Pillow y cairocffi)"""
import io, math, os
import numpy as np, cairocffi as cairo
from PIL import Image, ImageFilter
AQUI=os.path.dirname(os.path.abspath(__file__)); RAIZ=os.path.dirname(os.path.dirname(AQUI))
V=os.path.join(AQUI,'crudo',''); D=os.path.join(RAIZ,'assets','icon',''); N=1024
def lee(n): return np.asarray(Image.open(V+n).convert('RGB')).astype(np.float32)/255
v,l=lee('logo_vacio.png'),lee('logo.png')
r=np.clip(l/np.maximum(v,.05),0,1); a=np.clip((1-r.min(-1)-.03)/.97,0,1)
c=np.where(a[...,None]>1e-3,(r-(1-a[...,None]))/np.maximum(a[...,None],1e-3),0)
# Un poco más vivo: el verde del canto del cristal.
g=c@np.array([.299,.587,.114],np.float32); c=np.clip(g[...,None]+(c-g[...,None])*1.42,0,1)*np.array([.98,1.03,1.0],np.float32)
capa=Image.fromarray((np.dstack([np.clip(c,0,1),a])*255+.5).astype(np.uint8),'RGBA')
# La V ocupa de 262 a 778 px de ancho y de 262 a 762 de alto en el render.
CX,CY=520,512
def poner(escala,cx,cy,n=N):
    t=round(N*escala); im=capa.resize((t,t),Image.LANCZOS); o=Image.new('RGBA',(n,n),(0,0,0,0)); x,y=round(cx-CX*escala),round(cy-CY*escala)
    base=Image.new('RGBA',(n,n),(0,0,0,0)); base.paste(im,(x,y)); return base
def fondo(n,c0='#F1F9F5',c1='#C1E0D3'):
    y=np.linspace(0,1,n)[:,None,None]; a0,a1=[np.array([int(h[i:i+2],16) for i in (1,3,5)],np.float32) for h in (c0,c1)]; return Image.fromarray(np.broadcast_to(a0+(a1-a0)*y,(n,n,3)).astype(np.uint8),'RGB').convert('RGBA')
fondo(N).convert('RGB').save(D+'icon_background.png'); fg=poner(.86,512,508); fg.save(D+'icon_foreground.png')
ic=fondo(N); ic.alpha_composite(poner(1.27,512,500)); ic=ic.convert('RGB'); ic.save(D+'icon.png')
# Siluetas planas (la misma forma del logotipo de la app): ícono temático y versión de noche.
ATRAS=[(92,10),(67,10),(37,90),(62,90)]; FRENTE=[(8,10),(33,10),(63,90),(38,90)]
def camino(x,p,e,ox,oy,rad=4.5):
    n=len(p); x.new_path()
    for i in range(n):
        A,B,C=p[i-1],p[i],p[(i+1)%n]; u=lambda P,Q:(lambda d:((P[0]-Q[0])/d,(P[1]-Q[1])/d))(math.dist(P,Q)); ab,cb=u(A,B),u(C,B)
        P0=(ox+(B[0]+ab[0]*rad)*e,oy+(B[1]+ab[1]*rad)*e); P1=(ox+(B[0]+cb[0]*rad)*e,oy+(B[1]+cb[1]*rad)*e); Q=(ox+B[0]*e,oy+B[1]*e)
        (x.move_to if i==0 else x.line_to)(*P0); x.curve_to(P0[0]+(Q[0]-P0[0])*2/3,P0[1]+(Q[1]-P0[1])*2/3,P1[0]+(Q[0]-P1[0])*2/3,P1[1]+(Q[1]-P1[1])*2/3,*P1)
    x.close_path()
def lienzo(): s=cairo.ImageSurface(cairo.FORMAT_ARGB32,N,N); return s,cairo.Context(s)
def imagen(s): b=io.BytesIO(); s.write_to_png(b); return Image.open(b).convert('RGBA')
E=N*.43/84; OX,OY=N/2-50*E,N/2-50*E
s,x=lienzo(); camino(x,ATRAS,E,OX,OY); x.set_source_rgba(1,1,1,.55); x.fill(); camino(x,FRENTE,E,OX,OY); x.set_operator(cairo.OPERATOR_SOURCE); x.set_source_rgba(1,1,1,1); x.fill(); s.write_to_png(D+'icon_monochrome.png')
# De noche se enciende la orilla.
s,x=lienzo(); x.set_line_join(cairo.LINE_JOIN_ROUND)
for p in (ATRAS,FRENTE): camino(x,p,E,OX,OY); x.set_source_rgba(.24,.94,.67,1); x.set_line_width(13); x.stroke()
o=imagen(s); g1=o.filter(ImageFilter.GaussianBlur(26)); g2=o.filter(ImageFilter.GaussianBlur(9))
s,x=lienzo()
for p,al in ((ATRAS,.12),(FRENTE,.20)): camino(x,p,E,OX,OY); x.set_source_rgba(.24,.94,.67,al); x.fill()
b=imagen(s)
for k in (g1,g2,o): b.alpha_composite(k)
b.save(D+'splash_noche.png')
ic.resize((216,216),Image.LANCZOS).save(os.path.join(RAIZ,'docs','appgallery','icono_appgallery_216.png'))
