"""Dibuja las piezas de vidrio de la app.
uso: python piezas3d.py dia|noche muestras [filtro]
filtro: inicio de los nombres separados por coma, p. ej. ventana2,espejo"""
import sys, json, math, os
AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,AQUI); SAL=os.path.join(AQUI,'crudo')
from escena import *
R=math.radians
MODO,MU=sys.argv[1],int(sys.argv[2]); FIL=sys.argv[3] if len(sys.argv)>3 else ''
TAM=660
def estudio(rampa,fuerza):
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; t,n,l=nodos(w); o=n.new('ShaderNodeOutputWorld'); b=n.new('ShaderNodeBackground'); g=n.new('ShaderNodeTexCoord'); sx=n.new('ShaderNodeSeparateXYZ'); mr=n.new('ShaderNodeMapRange'); r=n.new('ShaderNodeValToRGB')
    mr.inputs[1].default_value=-1; mr.inputs[2].default_value=1; l.new(g.outputs['Generated'],sx.inputs[0]); l.new(sx.outputs['Z'],mr.inputs[0]); l.new(mr.outputs[0],r.inputs[0]); e=r.color_ramp.elements
    while len(e)>1: e.remove(e[0])
    e[0].position=rampa[0][0]; e[0].color=(*lin(rampa[0][1]),1)
    for p,c in rampa[1:]: k=e.new(p); k.color=(*lin(c),1)
    l.new(r.outputs[0],b.inputs[0]); b.inputs[1].default_value=fuerza; l.new(b.outputs[0],o.inputs[0])
DIA=MODO=='dia'
def montar():
    s=limpia(); s.render.resolution_x=s.render.resolution_y=TAM
    if DIA:
        estudio([(0,'#C9D3CF'),(.46,'#EDF2F0'),(.56,'#F4F8F6'),(.72,'#A9BCB7'),(1,'#6F8580')],.80); caja('piso',40,40,.02,(0,0,-.011),mat=solido('p','#E9EFEC',.7),bisel=0)
        area((-3.4,-3.0,4.4),(0,0,.5),1.8,120,'#FFFFFF'); area((3.4,-.8,2.8),(0,0,.5),1.0,50,'#FFF0DC')
    else:
        estudio([(0,'#05070A'),(.5,'#0B1018'),(.62,'#27384D'),(1,'#0A0E15')],.55); caja('piso',40,40,.02,(0,0,-.011),mat=solido('piso','#0A0E14',.26),bisel=0)
        area((-3.4,-3.0,4.4),(0,0,.5),1.4,26,'#C9DCFF'); area((3.4,-.8,2.8),(0,0,.5),.9,16,'#FFE3C4')
    # Tiras que solo se ven reflejadas en el vidrio, el espejo y el cromo.
    mt=solido('tira','#33424A' if DIA else '#1B2732',.9)
    for x,a,g in ((-1.9,22,.55),(-.55,22,.20),(2.3,22,.75)):
        o=caja('tira',g,.02,7,(x,-6.4,1.2),(0,R(a),0),mt,0)
        for k in ('visible_camera','visible_diffuse','visible_shadow','visible_transmission','visible_volume_scatter'): setattr(o,k,False)
    camara((1.05,-3.5,1.12),(0,0,.44),76); return s
def mats():
    m={}
    if DIA:
        m['marco']=solido('marco','#1A1F21',.42,.6); m['cromo']=solido('cromo','#C4CDD0',.16,1.0); m['alu']=solido('alu','#B9C2C5',.34,.95)
        m['vidrio']=vidrio('vv','#5CCBA0',9,'#D3EAE1',cara=(.90,.97,.945)); m['grueso']=vidrio('vg','#3DBE8E',12,'#C6E4D8',cara=(.90,.97,.945))
    else:
        m['marco']=solido('mb','#11161C',.4,.4); m['cromo']=solido('cr','#77818B',.25,1.0); m['alu']=solido('al','#59636D',.35,.9)
        m['vidrio']=vidrio('vv','#BFE4F5',.6,'#808890',cara=(.90,.95,1)); m['grueso']=vidrio('vg','#BFE4F5',.6,'#808890',cara=(.90,.95,1))
    m['luz']=solido('luz','#FFFFFF',.3,emite=6.0); return m
OBJ=[]
def C(*a,**k): o=caja(*a,**k); OBJ.append(o); return o
def cil(r,h,loc,mat,rot=(0,0,0),v=48):
    bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=h,location=loc,rotation=rot,vertices=v); o=bpy.context.object; o.data.materials.append(mat); 
    try: bpy.ops.object.shade_smooth_by_angle(angle=R(40))
    except Exception: pass
    OBJ.append(o); return o
def marco(w,h,p,f,x,y,z,mat):
    C('i',p,f,h,(x+p/2,y,z+h/2),mat=mat,bisel=.004); C('d',p,f,h,(x+w-p/2,y,z+h/2),mat=mat,bisel=.004); C('a',w-2*p,f,p,(x+w/2,y,z+h-p/2),mat=mat,bisel=.004); C('b',w-2*p,f,p,(x+w/2,y,z+p/2),mat=mat,bisel=.004)
def ribete(w,h,x,z,y,m,g=.010):
    if DIA: return
    for a in ((g,g,h,(x,y,z+h/2)),(g,g,h,(x+w,y,z+h/2)),(w,g,g,(x+w/2,y,z)),(w,g,g,(x+w/2,y,z+h))): C('r',*a,mat=m['luz'],bisel=0)
def lamina(w,h,m,x,z,y,t=.024,mat=None): C('l',w,t,h,(x+w/2,y,z+h/2),mat=mat or m['grueso'],bisel=.003); ribete(w,h,x,z,y-t/2-.002,m)
def ventana(w,h,m,n=2):
    P=.045; marco(w,h,P,.10,0,0,0,m['marco']); iw=(w-2*P)/n; t=.034
    for i in range(n):
        yy=(-.018 if i%2 else .018); sx=P+i*iw-(.012 if i else 0); sw=iw+(.012 if n>1 else 0)
        marco(sw,h-2*P,t,.032,sx,yy,P,m['marco']); C('v',sw-2*t,.010,h-2*P-2*t,(sx+sw/2,yy,h/2),mat=m['vidrio'],bisel=0)
    C('j',.016,.03,.13,((w/2-.02) if n>1 else w-.10,-.05,h/2),mat=m['cromo'],bisel=.004); ribete(w-.10,h-.10,.05,.05,-.056,m)
def puerta(w,h,m,x=0,z=0,y=0,izq=False):
    lamina(w,h,m,x,z,y); bx=x+w-.085 if izq else x+.085; jx=x+.10 if izq else x+w-.10
    for zz in (z+.05,z+h-.05): C('b',.17,.05,.075,(bx,y,zz),mat=m['cromo'],bisel=.006)
    cil(.017,h*.34,(jx,y-.065,z+h*.48),m['cromo'])
    for k in (-1,1): cil(.011,.07,(jx,y-.03,z+h*.48+k*h*.12),m['cromo'],(R(90),0,0),32)
def puerta2(w,h,m): puerta(w/2-.006,h,m); puerta(w/2-.006,h,m,w/2+.006,izq=True)
def cancel(w,h,m):
    a=w*.46; lamina(a,h,m,0,0,.02); puerta(w-a-.012,h,m,a+.012,0,.02); C('riel',w+.05,.05,.045,(w/2,.02,h+.022),mat=m['cromo'],bisel=.008)
def destellos(w,h,x0,z0,y):
    if not DIA: return
    import bmesh
    br=solido('brillo','#FBFDFC',.02,1.0)
    for a,g in ((.16,.20),(.50,.07)):
        k=min(w,h); me=bpy.data.meshes.new('de'); o=bpy.data.objects.new('de',me); bpy.context.collection.objects.link(o); bm=bmesh.new(); q=[(a*w,0),(a*w+g*k,0),(a*w+g*k+.42*w,h),(a*w+.42*w,h)]; q=[(min(max(x,0),w),z) for x,z in q]
        bm.faces.new([bm.verts.new((x0+x,y,z0+z)) for x,z in q]); bm.to_mesh(me); me.materials.append(br); OBJ.append(o)
def espejo(w,h,m):
    marco(w,h,.022,.04,0,0,0,m['marco']); mm=solido('esp','#C3D2D2' if DIA else '#8D99A6',.02,1.0); C('e',w-.04,.01,h-.04,(w/2,-.008,h/2),mat=mm,bisel=0); destellos(w-.044,h-.044,.022,.022,-.0142); ribete(w-.02,h-.02,.01,.01,-.024,m)
def barandal(w,h,m):
    n=max(1,round(w/.95)); a=w/n
    for i in range(n): lamina(a-.09,h*.80,m,i*a+.045,h*.10,0,.020)
    for i in range(n+1): C('p',.045,.045,h,(i*a,0,h/2),mat=m['cromo'],bisel=.006)
    C('m',w+.10,.06,.045,(w/2,0,h+.02),mat=m['cromo'],bisel=.01)
def division(w,h,m):
    P=.05; marco(w,h,P,.07,0,0,0,m['marco']); n=max(2,round(w/.95)); iw=(w-2*P)/n
    for i in range(1,n): C('t',.04,.06,h-2*P,(P+i*iw,0,h/2),mat=m['marco'],bisel=.003)
    C('tr',w-2*P,.06,.04,(w/2,0,h*.80),mat=m['marco'],bisel=.003); C('v',w-2*P,.012,h-2*P,(w/2,0,h/2),mat=m['vidrio'],bisel=0); cil(.014,h*.22,(P+iw*.86,-.07,h*.45),m['cromo']); ribete(w-.11,h-.11,.055,.055,-.046,m)
def domo(w,h,m):
    # domo piramidal sobre su base de aluminio
    d=w*.8; C('base',w,d,.10,(w/2,0,.05),mat=m['marco'],bisel=.006); import bmesh
    p=[(0,-d/2,.10),(w,-d/2,.10),(w,d/2,.10),(0,d/2,.10)]; q=[(w*.5,0,h)]
    me=bpy.data.meshes.new('d'); o=bpy.data.objects.new('d',me); bpy.context.collection.objects.link(o); bm=bmesh.new(); v=[bm.verts.new(x) for x in p+q]
    for i in range(4): bm.faces.new((v[i],v[(i+1)%4],v[4]))
    bm.to_mesh(me); so=o.modifiers.new('s','SOLIDIFY'); so.thickness=.014; me.materials.append(m['vidrio']); OBJ.append(o)
    for i in range(4):
        a,b=Vector(p[i]),Vector(q[0]); c=(a+b)/2; L=(b-a).length; bpy.ops.mesh.primitive_cylinder_add(radius=.016,depth=L,location=c,vertices=20); e=bpy.context.object; e.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler(); e.data.materials.append(m['marco'] if DIA else m['luz']); OBJ.append(e)
def vitrina(w,h,m):
    d=.42; z0=.12; C('zocalo',w,d,z0,(w/2,0,z0/2),mat=m['marco'],bisel=.006); C('tapa',w,d,.03,(w/2,0,h-.015),mat=m['marco'],bisel=.004)
    for x in (.012,w-.012):
        for y in (-d/2+.012,d/2-.012): C('p',.024,.024,h-z0,(x,y,z0+(h-z0)/2),mat=m['marco'],bisel=.003)
    C('f',w-.05,.008,h-z0-.03,(w/2,-d/2+.012,z0+(h-z0)/2),mat=m['vidrio'],bisel=0); C('at',w-.05,.008,h-z0-.03,(w/2,d/2-.012,z0+(h-z0)/2),mat=m['vidrio'],bisel=0); C('l1',.008,d-.05,h-z0-.03,(w-.012,0,z0+(h-z0)/2),mat=m['vidrio'],bisel=0)
    for k in (.36,.66): C('e',w-.06,d-.07,.014,(w/2,0,z0+(h-z0)*k),mat=m['grueso'],bisel=.002)
    ribete(w-.05,h-z0-.05,.025,z0+.01,-d/2-.004,m)
def hoja(w,h,m): lamina(w,h,m,0,0,0,.034)
# ---- muestras del catálogo
def dos(mat,m,t=.05,sello=False,extra=None):
    C('l',.92,t,.92,(.46,0,.46),mat=mat,bisel=.006); ribete(.92,.92,0,0,-t/2-.003,m); C('l2',.62,t,.62,(.80,-.40,.31),mat=mat,bisel=.006); ribete(.62,.62,.49,0,-.40-t/2-.003,m)
    if sello: 
        bpy.ops.mesh.primitive_torus_add(major_radius=.045,minor_radius=.005,location=(.98,-.40-t/2-.001,.12),rotation=(R(90),0,0)); o=bpy.context.object; o.data.materials.append(solido('sello','#FFFFFF' if not DIA else '#5C7A70',.6)); OBJ.append(o); C('s2',.05,.002,.010,(.98,-.40-t/2-.001,.12),mat=o.data.materials[0],bisel=0)
def gl(t,d,sh,cara,rug=0): return vidrio('m'+t,t,d if DIA else d*.12,sh,rug=rug,cara=cara)
def m_claro(m): dos(gl('#5CCBA0',6,'#D9EDE5',(.93,.985,.965)),m)
def m_templado(m): dos(gl('#49BFA8',9,'#CFE8E2',(.90,.975,.96)),m,.07,True)
def m_laminado(m):
    a=gl('#5CCBA0',6,'#CFE6DD',(.92,.98,.96)); lam=vidrio('lam','#E8F2C8',3,'#E4EFD8',rug=.08,cara=(.97,.99,.93))
    for (w,x,y) in ((.92,.46,0),(.62,.80,-.40)):
        C('a',w,.030,w,(x,y-.021,w/2),mat=a,bisel=.004); C('b',w-.02,.010,w-.02,(x,y,w/2),mat=lam,bisel=0); C('c',w,.030,w,(x,y+.021,w/2),mat=a,bisel=.004)
    ribete(.92,.92,0,0,-.039,m); ribete(.62,.62,.49,0,-.439,m)
def m_espejo(m):
    mm=solido('esp','#C3D2D2' if DIA else '#8D99A6',.015,1.0); g=solido('dorso','#7E8C88' if DIA else '#1A2027',.5)
    for (w,x,y) in ((.92,.46,0),(.62,.80,-.40)): C('e',w,.012,w,(x,y-.008,w/2),mat=mm,bisel=.003); C('d',w,.020,w,(x,y+.010,w/2),mat=g,bisel=.002); destellos(w,w,x-w/2,0,y-.0145)
    ribete(.92,.92,0,0,-.016,m); ribete(.62,.62,.49,0,-.416,m)
def m_esmerilado(m): dos(gl('#A9DCC9',4,'#DDEBE6',(.93,.975,.96),.38 if DIA else .45),m)
def m_bronce(m): dos(gl('#8A6A4B',11,'#B8A28A',(.76,.66,.56)),m)
def m_humo(m): dos(gl('#6A7378',12,'#A0A8AC',(.62,.66,.68)),m)
def m_verde(m): dos(gl('#2FA46C',13,'#A5D6BD',(.66,.88,.76)),m)
def m_azul(m): dos(gl('#3F86D6',11,'#AECBEA',(.70,.84,1)),m)
def m_reflectivo(m):
    mm=bpy.data.materials.new('ref'); t,n,l=nodos(mm); o=n.new('ShaderNodeOutputMaterial'); a=n.new('ShaderNodeBsdfGlossy'); a.inputs['Roughness'].default_value=.02; a.inputs['Color'].default_value=(.62,.74,.86,1); b=n.new('ShaderNodeBsdfGlass'); b.inputs['Color'].default_value=(.60,.72,.84,1); x=n.new('ShaderNodeMixShader'); x.inputs[0].default_value=.52; l.new(a.outputs[0],x.inputs[1]); l.new(b.outputs[0],x.inputs[2]); l.new(x.outputs[0],o.inputs[0]); dos(mm,m)
def m_perfil(m):
    al=m['alu']
    for i,(x,h,y) in enumerate(((.05,1.0,.12),(.27,.80,.02),(.50,.92,.10),(.72,.62,-.10))):
        w=.13; C('a',w,.018,h,(x+w/2,y,h/2),mat=al,bisel=.002); C('b',.018,.12,h,(x+.009,y-.06,h/2),mat=al,bisel=.002); C('c',.018,.12,h,(x+w-.009,y-.06,h/2),mat=al,bisel=.002); C('d',.018,.07,h,(x+w/2,y-.035,h/2),mat=al,bisel=.002)
        if not DIA: ribete(w,h,x,0,y-.125,m,.007)
def m_cartucho(m):
    b=solido('blanco','#93A39D' if DIA else '#39424C',.35); e=solido('eti','#0F6B52' if DIA else '#1D3A36',.45); t=solido('tapa','#17201E' if DIA else '#11161C',.45)
    for x,y,k in ((.26,.10,1.0),(.62,-.16,.92)):
        cil(.115*k,.62*k,(x,y,.31*k),b,v=72); cil(.1165*k,.30*k,(x,y,.29*k),e,v=72); cil(.118*k,.03*k,(x,y,.63*k),t,v=72); bpy.ops.mesh.primitive_cone_add(radius1=.042*k,radius2=.012*k,depth=.30*k,location=(x,y,.79*k),vertices=48); o=bpy.context.object; o.data.materials.append(b); OBJ.append(o)
        if not DIA:
            for z in (.02,.60):
                bpy.ops.mesh.primitive_torus_add(major_radius=.119*k,minor_radius=.0045,location=(x,y,z*k),major_segments=96); o=bpy.context.object; o.data.materials.append(m['luz']); OBJ.append(o)
def m_herraje(m):
    cr=m['cromo']; g=m['grueso']; C('v',.92,.03,.92,(.46,.05,.46),mat=g,bisel=.004); ribete(.92,.92,0,0,.032,m)
    cil(.026,.56,(.70,-.09,.46),cr,v=64)
    for z in (.27,.65): cil(.018,.12,(.70,-.03,z),cr,(R(90),0,0),40)
    for z in (.22,.70): C('b',.20,.07,.11,(.10,.03,z),mat=cr,bisel=.010); cil(.018,.14,(.012,-.01,z),cr,v=40)
def medalla(m):
    v=vidrio('med','#5CCBA0',5 if DIA else .8,'#CFE8DE',cara=(.90,.975,.95)); bpy.ops.mesh.primitive_cylinder_add(radius=.50,depth=.15,location=(.5,0,.5),rotation=(R(90),R(30),0),vertices=6); o=bpy.context.object; b=o.modifiers.new('b','BEVEL'); b.width=.035; b.segments=5; b.limit_method='ANGLE'; o.data.materials.append(v); OBJ.append(o)
    bpy.ops.mesh.primitive_cylinder_add(radius=.36,depth=.012,location=(.5,-.082,.5),rotation=(R(90),R(30),0),vertices=6); o=bpy.context.object; o.data.materials.append(vidrio('med2','#8FE0C2',2,'#E3F3EC',rug=.22,cara=(.97,.995,.985))); OBJ.append(o)
    if not DIA:
        for rr,y in ((.485,-.078),(.37,-.092)):
            for i in range(6):
                a0,a1=R(60*i),R(60*(i+1)); p=Vector((.5+rr*math.cos(a0),y,.5+rr*math.sin(a0))); q=Vector((.5+rr*math.cos(a1),y,.5+rr*math.sin(a1))); bpy.ops.mesh.primitive_cylinder_add(radius=.0055,depth=(q-p).length,location=(p+q)/2,vertices=12); e=bpy.context.object; e.rotation_euler=(q-p).to_track_quat('Z','Y').to_euler(); e.data.materials.append(m['luz']); OBJ.append(e)
#CORTE
# nombre: (funcion, ancho m, alto m, extra)
P={}
for r,w,h in ((60,.60,1.0),(85,.80,.95)): P['ventana1_%d'%r]=(lambda w,h,m:ventana(w,h,m,1),w,h)
for r,w,h in ((85,1.0,1.18),(110,1.2,1.09),(140,1.5,1.07),(190,1.9,1.0)): P['ventana2_%d'%r]=(ventana,w,h)
for r,w,h in ((180,2.4,1.33),(250,2.9,1.16)): P['ventana3_%d'%r]=(lambda w,h,m:ventana(w,h,m,3),w,h)
for r,w,h in ((250,3.4,1.36),(340,4.0,1.18)): P['ventana4_%d'%r]=(lambda w,h,m:ventana(w,h,m,4),w,h)
P.update({'puerta1_38':(puerta,.80,2.1),'puerta1_48':(puerta,1.0,2.1),'puerta2_75':(puerta2,1.55,2.1),'puerta2_95':(puerta2,2.0,2.1),'cancel_60':(cancel,1.15,1.9),'cancel_80':(cancel,1.5,1.9),'cancel_105':(cancel,2.0,1.9),
 'espejo_50':(espejo,.6,1.2),'espejo_75':(espejo,.9,1.2),'espejo_100':(espejo,1.0,1.0),'espejo_145':(espejo,1.45,1.0),'espejo_200':(espejo,1.9,.95),
 'barandal_110':(barandal,1.05,.95),'barandal_200':(barandal,1.9,.95),'barandal_300':(barandal,2.85,.95),'division_110':(division,2.6,2.4),'division_160':(division,3.8,2.4),
 'domo_150':(domo,1.5,.72),'vitrina_55':(vitrina,1.0,1.85),'vitrina_90':(vitrina,1.6,1.75),
 'hoja_50':(hoja,.6,1.2),'hoja_75':(hoja,.9,1.2),'hoja_100':(hoja,1.0,1.0),'hoja_145':(hoja,1.45,1.0),'hoja_210':(hoja,2.1,1.0)})
for n,f in (('claro',m_claro),('templado',m_templado),('laminado',m_laminado),('espejo',m_espejo),('esmerilado',m_esmerilado),('bronce',m_bronce),('humo',m_humo),('verde',m_verde),('azul',m_azul),('reflectivo',m_reflectivo),('perfil',m_perfil),('cartucho',m_cartucho),('herraje',m_herraje)):
    P['muestra_'+n]=((lambda f:(lambda w,h,m:f(m)))(f),1.11,1.0)
P['medalla']=(lambda w,h,m:medalla(m),1.0,1.0)
os.makedirs(SAL,exist_ok=True); datos={}
from bpy_extras.object_utils import world_to_camera_view as wc
def disparo(nombre): render('%s/%s_%s.png'%(SAL,nombre,MODO),TAM,TAM,MU)
if not FIL or 'vacio' in FIL: montar(); disparo('vacio')
for n,(f,w,h) in P.items():
    if FIL and not any(n.startswith(x) for x in FIL.split(',')): continue
    s=montar(); OBJ.clear(); m=mats(); f(w,h,m); L=max(w,h); e=bpy.data.objects.new('g',None); bpy.context.collection.objects.link(e); e.location=(w/2,0,0); bpy.context.view_layer.update()
    for o in OBJ: o.parent=e; o.matrix_parent_inverse=e.matrix_world.inverted()
    e.location=(0,0,0); e.scale=(1/L,)*3; e.rotation_euler=(0,0,R(-8 if n=='medalla' else -24)); bpy.context.view_layer.update(); cam=s.camera
    pts=[wc(s,cam,e.matrix_world@Vector((x,0,z))) for x in (-w/2,w/2) for z in (0,h)]
    todos=[wc(s,cam,o.matrix_world@Vector(c)) for o in OBJ for c in o.bound_box]
    datos[n]=dict(w=w,h=h,frente=[min(p.x for p in pts),1-max(p.y for p in pts),max(p.x for p in pts),1-min(p.y for p in pts)],todo=[min(p.x for p in todos),1-max(p.y for p in todos),max(p.x for p in todos),1-min(p.y for p in todos)],izq=[1-pts[1].y,1-pts[0].y],der=[1-pts[3].y,1-pts[2].y])
    disparo(n)
if DIA:
    q='%s/datos.json'%SAL; v=json.load(open(q)) if os.path.exists(q) else {}; v.update(datos); json.dump(v,open(q,'w'))
print('FIN')
