"""De los renders de crudo/ a las imágenes de la app y de la web, con su tabla.
uso: python recorta.py   (necesita numpy y Pillow)

Escribe assets/piezas/*.webp, public/piezas/*.webp, lib/core/widgets/piezas_tabla.dart
y public/piezas.js. Cada pieza se recorta con transparencia y se anota en qué parte
de la imagen queda su frente, para ponerla a escala y con cotas."""
import json, os, shutil
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))
D = os.path.join(AQUI, 'crudo', '')
S = os.path.join(RAIZ, 'assets', 'piezas', '')
WEB = os.path.join(RAIZ, 'public', 'piezas', '')
MAX = 480


def lee(p):
    return np.asarray(Image.open(p).convert('RGB')).astype(np.float32) / 255


def dia(con, vacio, base=.018):
    """Lo que la pieza oscurece del fondo, como color y transparencia."""
    r = np.clip(con / np.maximum(vacio, .05), 0, 1)
    a = np.clip((1 - r.min(-1) - base) / (1 - base), 0, 1)
    return np.where(a[..., None] > 1e-3, (r - (1 - a[..., None])) / np.maximum(a[..., None], 1e-3), 0), a


def noche(r, base=.02):
    """Lo que la pieza ilumina, como color y transparencia."""
    m = r.max(-1)
    return np.where(m[..., None] > 1e-3, r / np.maximum(m[..., None], 1e-3), 0), np.clip((m - base) / (1 - base), 0, 1)


def orillas(a, izq, der, abajo):
    """Se desvanece en las orillas para que no se note el recorte."""
    h, w = a.shape
    x, y = np.ones(w, np.float32), np.ones(h, np.float32)
    for v, n, i, d in ((x, w, izq, der), (y, h, 0, abajo)):
        k = int(n * i)
        if k: v[:k] = np.linspace(0, 1, k)
        k = int(n * d)
        if k: v[-k:] = np.minimum(v[-k:], np.linspace(1, 0, k))
    return a * x[None, :] * y[:, None]


def guarda(rgb, a, nombre, mayor, calidad=82):
    im = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), np.clip(a, 0, 1)]) * 255 + .5).astype(np.uint8), 'RGBA')
    e = min(1, mayor / max(im.size))
    if e < 1: im = im.resize((round(im.width * e), round(im.height * e)), Image.LANCZOS)
    im.save(S + nombre + '.webp', quality=calidad, alpha_quality=88, method=6)
    return im.size


def piezas():
    datos, tabla = json.load(open(D + 'datos.json')), {}
    vd, vn = lee(D + 'vacio_dia.png'), lee(D + 'vacio_noche.png')
    for n, d in datos.items():
        x0, y0, x1, y1 = d['todo']
        alto, ancho = vd.shape[:2]
        medalla = n.startswith('medalla')
        # Margen para el grosor y la sombra.
        m = [max(0, x0 - .05 - (0 if medalla else .10)), max(0, y0 - .035), min(1, x1 + (.06 if medalla else .22)), min(1, y1 + .10)]
        c = [round(m[0] * ancho), round(m[1] * alto), round(m[2] * ancho), round(m[3] * alto)]
        corte = lambda v: v[c[1]:c[3], c[0]:c[2]]
        con = lee(D + n + '_dia.png')
        rgb, a = dia(con, vd)
        px = guarda(corte(rgb), orillas(corte(a), .05, .12, .07), n, MAX)
        r = np.clip(lee(D + n + '_noche.png') - vn, 0, 1)
        # De noche el aluminio negro y los cuerpos opacos casi no se ven: se
        # insinúan con un gris tenue para que se lea la división de las hojas.
        muestra = n.startswith('muestra')
        if n.startswith(('ventana', 'division', 'vitrina', 'domo')) or n in ('muestra_cartucho', 'muestra_perfil', 'muestra_herraje'):
            lum = con.max(-1)
            opaco = np.clip((.62 - lum) / .22, 0, 1) if muestra else np.clip((.42 - lum) / .16, 0, 1)
            zona = np.zeros_like(lum)
            zona[max(0, int(y0 * alto) - 2):int(y1 * alto) + 2, max(0, int(x0 * ancho) - 2):int(x1 * ancho) + 2] = 1
            opaco *= np.clip((1 - (con / np.maximum(vd, .05)).min(-1) - .05) / .06, 0, 1)
            gris = opaco * zona * np.clip(.10 + lum * 1.1, 0, .42 if muestra else .30) * (1 if muestra else .86)
            r = np.maximum(r, np.stack([gris * .86, gris * .94, gris], -1))
        rgb, a = noche(r)
        guarda(corte(rgb), orillas(corte(a), .05, .12, .07), n + '_noche', MAX)
        lx, ly = m[2] - m[0], m[3] - m[1]
        # Lo que no es una hoja plana se acomoda por todo lo que se ve de ella.
        f = d['todo'] if n.split('_')[0] in ('muestra', 'domo', 'vitrina') else d['frente']
        if medalla: f = [m[0] + .147 * lx, m[1] + .165 * ly, m[0] + .823 * lx, m[1] + .745 * ly]
        fx, fy = (lambda x: round((x - m[0]) / lx, 4)), (lambda y: round((y - m[1]) / ly, 4))
        tabla[n] = dict(razon=round(d['w'] / d['h'], 3), px=px, frente=[fx(f[0]), fy(f[1]), fx(f[2]), fy(f[3])],
                        izq=[fy(y) for y in d['izq']], der=[fy(y) for y in d['der']])
    return tabla


def espejos(tabla):
    """De noche los espejos llevan su reflejo en diagonal, para no confundirlos con un vidrio claro."""
    entre = lambda p, q, t: (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t)
    for n, t in tabla.items():
        if not (n.startswith('espejo_') or n == 'muestra_espejo'): continue
        im = Image.open(S + n + '_noche.webp').convert('RGBA')
        w, h = im.size
        if n == 'muestra_espejo':
            # Un reflejo suelto del render se borra.
            a = im.getchannel('A')
            ImageDraw.Draw(a).rectangle([int(w * .60), int(h * .235), int(w * .669), int(h * .268)], fill=0)
            im.putalpha(a)
            frente = [(.250, .318), (.600, .372), (.600, .865), (.252, .768)]
            hojas = [frente, [(.205, .055), (.675, .088), (.672, .30), (.612, .36), (.250, .305), (.207, .30)]]
            cuadros = [frente, [(.205, .055), (.675, .088), (.672, .750), (.212, .640)]]
        else:
            f = t['frente']
            hojas = cuadros = [[(f[0], t['izq'][0]), (f[2], t['der'][0]), (f[2], t['der'][1]), (f[0], t['izq'][1])]]
        k = 4
        luz = Image.new('L', (w * k, h * k), 0)
        for hoja, (tl, tr, br, bl) in zip(hojas, cuadros):
            mascara, bandas = Image.new('L', luz.size, 0), Image.new('L', luz.size, 0)
            ImageDraw.Draw(mascara).polygon([(x * w * k, y * h * k) for x, y in hoja], fill=255)
            for desde, hasta, v in ((.52, .74, 40), (.84, .90, 30)):
                q = (entre(tl, tr, desde), entre(tl, tr, hasta), entre(bl, br, hasta - .36), entre(bl, br, desde - .36))
                ImageDraw.Draw(bandas).polygon([(x * w * k, y * h * k) for x, y in q], fill=v)
            luz = ImageChops.lighter(luz, ImageChops.multiply(bandas, mascara))
        brillo = Image.new('RGBA', (w, h), (225, 238, 246, 0))
        brillo.putalpha(luz.resize((w, h), Image.LANCZOS))
        Image.alpha_composite(brillo, im).save(S + n + '_noche.webp', quality=82, alpha_quality=88, method=6)


def sala():
    rgb, a = dia(lee(D + 'inicio_dia.png'), lee(D + 'inicio_vacio_dia.png'), .02)
    guarda(rgb, orillas(a, .04, .02, .16), 'inicio', 1240, 84)
    rgb, a = noche(np.clip(lee(D + 'inicio_noche.png') - lee(D + 'inicio_vacio_noche.png'), 0, 1))
    guarda(rgb, orillas(a, .04, .02, .16), 'inicio_noche', 1240, 84)


def tablas(tabla):
    dart, js = [], []
    for n in sorted(tabla):
        t = tabla[n]
        f = ', '.join('%.4f' % v for v in t['frente'])
        dart.append("  '%s': FichaPieza(%s, %d, %d, Rect.fromLTRB(%s))," % (n, t['razon'], *t['px'], f))
        if not n.startswith('muestra_'): js.append('  %s: [%s, %d, %d, %s],' % (n, t['razon'], *t['px'], f))
    with open(os.path.join(RAIZ, 'lib', 'core', 'widgets', 'piezas_tabla.dart'), 'w', encoding='utf-8', newline='\n') as o:
        o.write("import 'package:material_ui/material_ui.dart' show Rect;\n\nimport 'pieza.dart';\n\n"
                '/// Dónde está cada pieza dentro de su imagen. La escribe tool/piezas3d/recorta.py\n'
                '/// al preparar las imágenes de assets/piezas/; no se edita a mano.\n'
                'const Map<String, FichaPieza> tablaPiezas = {\n' + '\n'.join(dart) + '\n};\n')
    with open(os.path.join(RAIZ, 'public', 'piezas.js'), 'w', encoding='utf-8', newline='\n') as o:
        o.write('// Las piezas en 3D de piezas/: proporción real, tamaño de la imagen y lugar de\n'
                '// su frente (izquierda, arriba, derecha, abajo, de 0 a 1). Es la misma tabla que\n'
                '// usa la app; la escribe tool/piezas3d/recorta.py.\nwindow.PIEZAS = {\n' + '\n'.join(js) + '\n};\n')


if __name__ == '__main__':
    os.makedirs(S, exist_ok=True)
    os.makedirs(WEB, exist_ok=True)
    tabla = piezas()
    espejos(tabla)
    sala()
    tablas(tabla)
    for f in os.listdir(S):
        if not f.startswith('muestra_'): shutil.copy(S + f, WEB + f)
    print(len(tabla), 'piezas,', sum(os.path.getsize(S + f) for f in os.listdir(S)) // 1024, 'KB')
