"""Lo que comparten las escenas: materiales, luces, cámara y render (Blender 5, Cycles)."""
import bpy, math, sys, time
from mathutils import Vector
def limpia():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; c=s.cycles; c.device='CPU'
    c.use_denoising=True; c.max_bounces=14; c.transmission_bounces=14; c.transparent_max_bounces=16; c.glossy_bounces=6; c.diffuse_bounces=3
    c.caustics_reflective=False; c.caustics_refractive=False; c.use_adaptive_sampling=True; c.adaptive_threshold=.02
    s.render.threads_mode='AUTO'; s.view_settings.view_transform='Standard'
    return s
def lin(h): 
    h=h.lstrip('#'); return tuple(((x/255)/12.92 if x/255<=.04045 else ((x/255+.055)/1.055)**2.4) for x in (int(h[i:i+2],16) for i in (0,2,4)))
def nodos(m):
    m.use_nodes=True; t=m.node_tree; t.nodes.clear(); return t,t.nodes,t.links
def vidrio(nombre,tinte='#9FE3C6',densidad=9,sombra='#E8F6F0',rug=0.0,ior=1.45,cara=(1,1,1)):
    m=bpy.data.materials.new(nombre); t,n,l=nodos(m); o=n.new('ShaderNodeOutputMaterial'); g=n.new('ShaderNodeBsdfGlass'); g.inputs['IOR'].default_value=ior; g.inputs['Roughness'].default_value=rug; g.inputs['Color'].default_value=(*cara,1)
    tr=n.new('ShaderNodeBsdfTransparent'); tr.inputs['Color'].default_value=(*lin(sombra),1); mx=n.new('ShaderNodeMixShader'); lp=n.new('ShaderNodeLightPath'); 
    l.new(lp.outputs['Is Shadow Ray'],mx.inputs[0]); l.new(g.outputs[0],mx.inputs[1]); l.new(tr.outputs[0],mx.inputs[2]); l.new(mx.outputs[0],o.inputs['Surface'])
    if densidad>0:
        v=n.new('ShaderNodeVolumeAbsorption'); v.inputs['Color'].default_value=(*lin(tinte),1); v.inputs['Density'].default_value=densidad; l.new(v.outputs[0],o.inputs['Volume'])
    return m
def solido(nombre,color,rug=.4,metal=0.0,emite=0.0,esp=.5):
    m=bpy.data.materials.new(nombre); t,n,l=nodos(m); o=n.new('ShaderNodeOutputMaterial'); b=n.new('ShaderNodeBsdfPrincipled'); b.inputs['Base Color'].default_value=(*lin(color),1); b.inputs['Roughness'].default_value=rug; b.inputs['Metallic'].default_value=metal
    if emite: b.inputs['Emission Color'].default_value=(*lin(color),1); b.inputs['Emission Strength'].default_value=emite
    l.new(b.outputs[0],o.inputs['Surface']); return m
def caja(nombre,w,d,h,loc=(0,0,0),rot=(0,0,0),mat=None,bisel=.004,seg=3):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc,rotation=rot); o=bpy.context.object; o.name=nombre; o.scale=(w,d,h); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bisel: b=o.modifiers.new('b','BEVEL'); b.width=bisel; b.segments=seg; b.limit_method='ANGLE'
    for p in o.data.polygons: p.use_smooth=False
    if mat: o.data.materials.append(mat)
    return o
def area(loc,mira,tam,fuerza,color='#FFFFFF',tamy=None,visible=True):
    d=bpy.data.lights.new('a','AREA'); d.energy=fuerza; d.color=lin(color); d.shape='RECTANGLE'; d.size=tam; d.size_y=tamy or tam; o=bpy.data.objects.new('a',d); bpy.context.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(mira)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def mundo(color='#FFFFFF',fuerza=1.0,camara=None):
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; t,n,l=nodos(w); o=n.new('ShaderNodeOutputWorld'); b=n.new('ShaderNodeBackground'); b.inputs[0].default_value=(*lin(color),1); b.inputs[1].default_value=fuerza
    if camara:
        c=n.new('ShaderNodeBackground'); c.inputs[0].default_value=(*lin(camara),1); mx=n.new('ShaderNodeMixShader'); lp=n.new('ShaderNodeLightPath'); l.new(lp.outputs['Is Camera Ray'],mx.inputs[0]); l.new(b.outputs[0],mx.inputs[1]); l.new(c.outputs[0],mx.inputs[2]); l.new(mx.outputs[0],o.inputs[0])
    else: l.new(b.outputs[0],o.inputs[0])
def camara(loc,mira,lente=60):
    d=bpy.data.cameras.new('c'); d.lens=lente; o=bpy.data.objects.new('c',d); bpy.context.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(mira)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o; return o
def render(sal,w,h,muestras=64,transparente=False):
    s=bpy.context.scene; s.render.resolution_x=w; s.render.resolution_y=h; s.cycles.samples=muestras; s.render.film_transparent=transparente; s.cycles.film_transparent_glass=transparente; s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA' if transparente else 'RGB'; s.render.filepath=sal; t=time.time(); bpy.ops.render.render(write_still=True); print('LISTO',sal,round(time.time()-t,1),'s')
