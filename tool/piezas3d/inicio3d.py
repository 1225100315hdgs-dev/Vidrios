"""La sala de Inicio, con cuatro piezas. uso: python inicio3d.py dia|noche muestras"""
import os, sys
MODO_,MU_=sys.argv[1],int(sys.argv[2]); W_,H_=1300,1000
sys.argv=['x',MODO_,str(MU_)]
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'piezas3d.py')).read().split('#CORTE')[0])
def pon(fn,w,h,x,y,rot,luz=None):
    m=mats()
    if luz: m['luz']=solido('luz'+luz,luz,.3,emite=6.5)
    a=set(bpy.data.objects); OBJ.clear(); fn(w,h,m); e=bpy.data.objects.new('g',None); bpy.context.collection.objects.link(e); e.location=(w/2,0,0); bpy.context.view_layer.update()
    for o in OBJ: o.parent=e; o.matrix_parent_inverse=e.matrix_world.inverted()
    e.location=(x,y,0); e.rotation_euler=(0,0,R(rot))
for vacia in (True,False):
    s=montar()
    for o in list(bpy.data.objects):
        if o.name.startswith('tira'): o.location.y=-9; o.scale=(2.2,1,2.2)
    for l in [o for o in bpy.data.objects if o.type=='LIGHT']: l.location*=1.55; l.data.energy*=2.6; l.data.size*=1.5; l.data.size_y*=1.5
    if not vacia:
        pon(cancel,1.25,1.95,-.78,.72,-20,'#58A6FF'); pon(espejo,.82,1.36,.72,.62,-20,'#EEF4FF'); pon(ventana,1.42,1.07,-.30,-.42,-20,'#FFA544'); pon(barandal,1.30,.74,1.34,-.50,-20,'#3DF0AA')
    camara((2.25,-7.0,2.10),(.20,0,.83),66); render('%s/inicio%s_%s.png'%(SAL,'_vacio' if vacia else '',MODO_),W_,H_,MU_)
