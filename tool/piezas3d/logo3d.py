"""El logotipo: una V con dos hojas de vidrio grueso.
uso: python logo3d.py muestras   y   python logo3d.py muestras vacio"""
import os, sys
MU_=int(sys.argv[1]); QUE=sys.argv[2] if len(sys.argv)>2 else 'v'
sys.argv=['x','dia',str(MU_),'ninguna']
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'piezas3d.py')).read().split("os.makedirs(SAL")[0]
exec(compile(src,'p','exec'))
import bmesh
def hoja_v(puntos,y,t,mat):
    me=bpy.data.meshes.new('h'); o=bpy.data.objects.new('h',me); bpy.context.collection.objects.link(o); bm=bmesh.new(); q=[((x-50)/100,(90-yy)/100) for x,yy in puntos]
    v0=[bm.verts.new((x,y-t/2,z)) for x,z in q]; v1=[bm.verts.new((x,y+t/2,z)) for x,z in q]; bm.faces.new(v0); bm.faces.new(v1[::-1]); n=len(q)
    for i in range(n): bm.faces.new([v0[i],v1[i],v1[(i+1)%n],v0[(i+1)%n]])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); me.materials.append(mat); b=o.modifiers.new('b','BEVEL'); b.width=.018; b.segments=5; b.limit_method='ANGLE'; b.angle_limit=R(20); return o
s=montar(); camara((.62,-3.9,.95),(0.0,0,.40),84)
if QUE!='vacio':
    A=vidrio('a','#1C9A6C',9,'#AFDCCB',cara=(.80,.95,.90)); B=vidrio('b','#2FB282',8.5,'#BBE2D4',cara=(.84,.96,.92))
    e=bpy.data.objects.new('g',None); bpy.context.collection.objects.link(e)
    for o in (hoja_v([(92,10),(67,10),(37,90),(62,90)],.075,.10,B),hoja_v([(8,10),(33,10),(63,90),(38,90)],-.045,.10,A)): o.parent=e
    e.rotation_euler=(0,0,R(-13)); e.scale=(1.02,)*3
render('%s/%s.png'%(SAL,'logo_vacio' if QUE=='vacio' else 'logo'),1024,1024,MU_); print('FIN')
