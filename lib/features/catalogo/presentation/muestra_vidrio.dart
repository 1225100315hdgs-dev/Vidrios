import 'package:material_ui/material_ui.dart';

import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/pieza.dart';
import '../domain/catalogo.dart';
import '../domain/tipo_vidrio.dart';

/// Muestra de un producto del catálogo en 3D: dos hojas de ese vidrio (el
/// claro deja ver, el esmerilado difumina, el espejo refleja, el bronce
/// oscurece) o, si no es vidrio, el perfil, el herraje o el cartucho.
class MuestraVidrio extends StatelessWidget {
  const MuestraVidrio({super.key, required this.material, this.hero = true, this.parte = 0.78});

  final MaterialCatalogo material;
  final bool hero;

  /// Qué tanto de su caja ocupa.
  final double parte;

  static String heroTag(String id) => 'muestra_$id';

  /// Nombre de la imagen que le toca a [m].
  static String imagen(MaterialCatalogo m) => switch (TipoVisual.de(m)) {
    TipoVisual.claro => 'muestra_claro',
    TipoVisual.templado => 'muestra_templado',
    TipoVisual.laminado => 'muestra_laminado',
    TipoVisual.espejo => 'muestra_espejo',
    TipoVisual.esmerilado => 'muestra_esmerilado',
    TipoVisual.reflectivo => 'muestra_reflectivo',
    TipoVisual.tintado => switch (TipoVisual.tono(m)) {
      'bronce' => 'muestra_bronce',
      'verde' => 'muestra_verde',
      'azul' => 'muestra_azul',
      _ => 'muestra_humo',
    },
    TipoVisual.otro => deNombre('${m.nombre} ${m.tipoVidrio} ${m.categoria} ${m.unidad.etiqueta}'),
  };

  /// Imagen de lo que no es vidrio, según su nombre.
  static String deNombre(String nombre) {
    final n = Validadores.normalizar(nombre);
    bool tiene(List<String> p) => p.any(n.contains);
    if (tiene(['silic', 'sella', 'pega', 'cartucho', 'adhesi', 'espuma', 'limpia'])) return 'muestra_cartucho';
    if (tiene(['perfil', 'riel', 'canal', 'jamba', 'cabezal', 'zoclo', 'tubo', 'tramo', 'vinil', 'aluminio'])) {
      return 'muestra_perfil';
    }
    return 'muestra_herraje';
  }

  /// De noche, la luz de su orilla: la del color del vidrio.
  static Color luz(String imagen, Showroom k) => switch (imagen) {
    'muestra_bronce' => const Color(0xFFFFC27A),
    'muestra_verde' => const Color(0xFF63F0AE),
    'muestra_azul' => const Color(0xFF73B4FF),
    'muestra_reflectivo' => const Color(0xFFA9CCFF),
    'muestra_humo' => const Color(0xFFB9C4CE),
    _ => k.tinta,
  };

  /// Los vidrios de color se ven con su color real; los demás toman el color
  /// elegido en Apariencia.
  static bool tenir(String imagen) => !const {
    'muestra_bronce',
    'muestra_humo',
    'muestra_verde',
    'muestra_azul',
    'muestra_reflectivo',
    'muestra_perfil',
    'muestra_herraje',
    'muestra_cartucho',
  }.contains(imagen);

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final nombre = imagen(material);
    final dibujo = PiezaCentrada(nombre, parte: parte, luz: luz(nombre, k), tenir: tenir(nombre));
    return hero ? Hero(tag: heroTag(material.id), child: dibujo) : dibujo;
  }
}

/// Muestra chica de un accesorio, para las listas.
class MuestraAccesorio extends StatelessWidget {
  const MuestraAccesorio(this.a, {super.key, this.tam = 58});

  final Accesorio a;
  final double tam;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: tam,
    child: PiezaCentrada(
      MuestraVidrio.deNombre('${a.nombre} ${a.categoria}'),
      parte: 0.86,
      luz: Showroom.of(context).tinta,
      tenir: false,
    ),
  );
}

/// Un producto en una hoja: su muestra arriba, su nombre y su precio. La usan
/// el catálogo del negocio y el del cliente.
class HojaProducto extends StatelessWidget {
  const HojaProducto({
    super.key,
    required this.material,
    required this.nombre,
    required this.detalle,
    required this.precio,
    required this.unidad,
    this.esquina,
    this.hero = true,
  });

  final MaterialCatalogo material;
  final String nombre;
  final String detalle;
  final String precio;
  final String unidad;

  /// Arriba a la derecha (el corazón de favorito).
  final Widget? esquina;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              // La pared de la sala, que se desvanece hacia la hoja.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [k.fondoAlto, k.fondoAlto.withValues(alpha: 0.75), k.fondoAlto.withValues(alpha: 0)],
                      stops: const [0, 0.5, 1],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                  child: MuestraVidrio(material: material, hero: hero),
                ),
              ),
              if (esquina != null) Positioned(top: 2, right: 2, child: esquina!),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall?.copyWith(fontSize: 15)),
              Text(
                detalle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.bodySmall?.copyWith(color: k.tenue, fontSize: 12.5),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: precio,
                        style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w500),
                      ),
                      TextSpan(
                        text: ' /$unidad',
                        style: t.bodySmall?.copyWith(color: k.tenue),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
