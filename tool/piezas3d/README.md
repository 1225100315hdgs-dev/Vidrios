# Las piezas en 3D

Con estos programas se hicieron las imágenes de `assets/piezas/` y
`public/piezas/`, el ícono de la app y la fuente de íconos. Solo hacen falta
para agregar o cambiar una pieza; para compilar la app no se necesitan.

## Qué hace cada uno

| Programa | Qué hace |
|---|---|
| `escena.py` | Materiales, luces y cámara que comparten todos |
| `piezas3d.py` | Dibuja las piezas (ventanas, canceles, puertas, espejos…) de día o de noche |
| `inicio3d.py` | La sala de Inicio con cuatro piezas |
| `logo3d.py` | La V del logotipo |
| `recorta.py` | De los dibujos a las imágenes de la app y de la web, con su tabla |
| `icono.py` | Las capas del ícono y la imagen de arranque de noche |
| `iconos.py` | La fuente de íconos de línea, a partir de Lucide |

## Cómo se usan

Hace falta Python 3.11 o más nuevo con `bpy` (Blender como módulo), `numpy`,
`Pillow`, `cairocffi`, `fonttools` y `picosvg`, todos gratis con `pip`. Sin
tarjeta de video cada pieza tarda unos 20 segundos.

```
python piezas3d.py dia 40
python piezas3d.py noche 40
python inicio3d.py dia 64
python inicio3d.py noche 64
python recorta.py
```

Los dibujos sin recortar quedan en `crudo/`, que no se sube al repositorio. Para
repetir solo algunas piezas se agrega su nombre: `python piezas3d.py dia 40 espejo`.

## Agregar una pieza

1. En `piezas3d.py`, agrega su función y su renglón en `P` (nombre, ancho y alto
   en metros). El nombre es `familia_proporción`, por ejemplo `ventana2_140`.
2. Dibújala de día y de noche y corre `recorta.py`: escribe la imagen y la tabla
   `lib/core/widgets/piezas_tabla.dart`.
3. Si es una familia nueva, agrégala a `TipoVano` y a `Piezas3D.familia` en
   `lib/core/widgets/pieza.dart`.
4. Corre `flutter test test/features/piezas_imagenes_test.dart`.
