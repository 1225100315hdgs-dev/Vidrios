"""La fuente de íconos de la app a partir de Lucide (licencia ISC), con trazo de 1.8.
uso: npm pack lucide-static, se descomprime y luego
     python iconos.py carpeta/de/lucide-static/icons
     (necesita fonttools y picosvg)

Para agregar un ícono: se pone en N con su nombre en la app y el de Lucide, y se
vuelve a correr. Escribe assets/fuentes/Iconos.ttf y lib/core/theme/iconos.dart."""
import re,os,sys
from picosvg.svg import SVG
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.svgLib.path import parse_path
D=os.path.join(sys.argv[1],''); R=os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),'')
# nombre en la app: icono de Lucide
N=dict(mas='plus',menos='minus',derecha='chevron-right',izquierda='chevron-left',abajo='chevron-down',adelante='arrow-right',atras='arrow-left',arriba='arrow-up',usar='arrow-up-left',cerrar='x',listo='check',todoListo='check-check',
alerta='circle-alert',aviso='triangle-alert',info='info',correcto='circle-check',terminado='circle-check-big',cancelar='circle-x',bloquear='ban',agregar='circle-plus',circulo='circle',
borrar='trash-2',editar='pencil',guardar='save',copiar='copy',compartir='share-2',enviar='send',descargar='download',imprimir='printer',deshacer='undo-2',reintentar='rotate-ccw',sincronizar='refresh-cw',buscar='search',sinResultados='search-x',ajustar='sliders-horizontal',sinFiltro='funnel-x',ordenar='arrow-up-down',masOpciones='ellipsis',
inicio='house',catalogo='layers',cotizacion='file-text',ajustes='settings-2',mosaico='layout-grid',
persona='user',clientes='users',agregarPersona='user-plus',agregarProducto='package-plus',buscarPersona='user-search',sinPersona='user-x',cuenta='circle-user-round',contactos='contact',credencial='id-card',admin='shield-user',
negocio='store',banco='landmark',pagos='banknote',tarjeta='credit-card',cartera='wallet',recibo='receipt-text',porcentaje='percent',precio='tag',ahorro='piggy-bank',cambio='arrow-left-right',bolsa='shopping-bag',
telefono='phone',celular='smartphone',mensaje='message-circle',nuevoChat='message-circle-plus',conversacion='messages-square',mensajesRapidos='message-square-text',correo='mail',correoListo='mail-check',arroba='at-sign',enlace='link',sinEnlace='unlink',web='globe',
camara='camera',foto='image',galeria='images',agregarFoto='image-plus',sinImagen='image-off',leerHoja='scan-text',microfono='mic',detener='square',ia='sparkles',ideas='brain',idea='lightbulb',
ventana='grid-2x2',puerta='door-closed',regadera='shower-head',barandal='fence',hoja='rectangle-vertical',mesa='rectangle-horizontal',repisas='rows-3',marco='square-dashed',capas='layers-2',esmerilado='blend',proporcion='proportions',columnas='columns-3',regla='ruler',
herramienta='wrench',martillo='hammer',taller='drill',obra='hard-hat',corte='scissors',limpieza='spray-can',camion='truck',paquete='package',tabla='table-2',
calendario='calendar',agenda='calendar-days',visitaLista='calendar-check',sinVisitas='calendar-x',fechas='calendar-range',hora='clock',alarma='alarm-clock',espera='hourglass',vencido='timer-off',
campana='bell',campanaActiva='bell-ring',campanaMas='bell-plus',
llave='key-round',candado='lock',escudo='shield',privacidad='shield-check',terminos='scale',salir='log-out',ver='eye',ocultar='eye-off',
trofeo='trophy',medalla='medal',insignia='award',verificado='badge-check',estrella='star',racha='flame',cohete='rocket',rayo='zap',gema='gem',fiesta='party-popper',regalo='gift',meta='flag',favorito='heart',infinito='infinity',objetivo='target',
grafica='chart-column',reportes='chart-line',pastel='chart-pie',medidor='gauge',recorrido='route',lista='list',agregarLista='list-plus',reglas='list-checks',notas='align-left',nota='notebook-pen',documento='file-text',pdf='file-down',folio='hash',
lugar='map-pin',mapa='map',ampliar='maximize-2',acercar='zoom-in',comparar='arrow-left-right',sol='sun',luna='moon',automatico='sun-moon',colores='palette',prueba='flask-conical',sinNube='cloud-off',subir='cloud-upload',archivo='inbox',desarchivar='archive-restore',aprobado='thumbs-up',trato='handshake',firma='signature',ninos='baby',arrastrar='grip-vertical',quitar='eraser',tema='contrast',borrador='file-pen-line')
falta=[v for v in N.values() if not os.path.exists(D+v+'.svg')]; print('no existen',falta)
UPM=960; G=1.8; orden=['.notdef']; gl={}; cmap={}; av={'.notdef':(UPM,0)}
p=TTGlyphPen(None); gl['.notdef']=p.glyph(); cod={}
def glifo(svg):
    s=SVG.fromstring(svg).topicosvg(); p=TTGlyphPen(None); q=Cu2QuPen(p,0.6,reverse_direction=True); t=TransformPen(q,(UPM/24,0,0,-UPM/24,0,UPM))
    for sh in s.shapes(): parse_path(sh.as_path().d,t)
    return p.glyph()
cp=0xE000
def pon(n,svg):
    global cp
    gl[n]=glifo(svg); orden.append(n); cmap[cp]=n; av[n]=(UPM,0); cod[n]=cp; cp+=1
for n,v in sorted(N.items()):
    if v in falta: continue
    s=open(D+v+'.svg').read(); s=re.sub(r'<!--.*?-->','',s,flags=re.S); s=re.sub(r'class="[^"]*"','',s).replace('currentColor','#000'); s=re.sub(r'stroke-width="2"','stroke-width="%s"'%G,s); pon(n,s)
# corazón relleno, para los favoritos
s=open(D+'heart.svg').read(); s=re.sub(r'<!--.*?-->','',s,flags=re.S); s=re.sub(r'class="[^"]*"','',s).replace('fill="none"','fill="#000"').replace('currentColor','#000'); pon('favoritoLleno',s)
s=open(D+'star.svg').read(); s=re.sub(r'<!--.*?-->','',s,flags=re.S); s=re.sub(r'class="[^"]*"','',s).replace('fill="none"','fill="#000"').replace('currentColor','#000'); pon('estrellaLlena',s)
fb=FontBuilder(UPM,isTTF=True); fb.setupGlyphOrder(orden); fb.setupCharacterMap(cmap); fb.setupGlyf(gl); fb.setupHorizontalMetrics({k:(UPM,getattr(gl[k],'xMin',0) or 0) for k in orden}); fb.setupHorizontalHeader(ascent=UPM,descent=0); fb.setupNameTable({'familyName':'Iconos','styleName':'Regular'}); fb.setupOS2(sTypoAscender=UPM,sTypoDescender=0,usWinAscent=UPM,usWinDescent=0); fb.setupPost()
fb.save(R+'assets/fuentes/Iconos.ttf'); print(len(cod),os.path.getsize(R+'assets/fuentes/Iconos.ttf'))
o=["import 'package:material_ui/material_ui.dart';\n\n/// Íconos de línea de la app (Lucide, licencia ISC), con trazo fino. Van en\n/// una fuente propia con solo los que se usan: assets/fuentes/Iconos.ttf.\nclass Iconos {\n  Iconos._();\n\n  static const String _f = 'Iconos';\n"]
for n in sorted(cod): o.append("  static const IconData %s = IconData(0x%04X, fontFamily: _f);"%(n,cod[n]))
o.append('}\n'); open(R+'lib/core/theme/iconos.dart','w').write('\n'.join(o))
