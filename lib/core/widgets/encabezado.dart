import 'package:material_ui/material_ui.dart';

import '../theme/iconos.dart';
import '../theme/showroom.dart';
import 'espacios.dart';
import 'hoja.dart';
import 'pieza.dart';

/// Una cifra con su nombre, por ejemplo «12» y «Clientes».
class Dato {
  const Dato(this.valor, this.etiqueta, {this.color});
  final String valor;
  final String etiqueta;

  /// Punto de color junto al nombre, si la cifra es de un estado.
  final Color? color;
}

/// Cómo empieza una sección: su nombre, una línea de contexto y, a la
/// derecha, una pieza de vidrio. Las cifras van juntas en una hoja.
class Encabezado extends StatelessWidget {
  const Encabezado({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.datos = const [],
    this.pieza,
    this.luz,
    this.accion,
  });

  final String titulo;
  final String? subtitulo;
  final List<Dato> datos;

  /// Nombre de una de las piezas en 3D (ver [Piezas3D]).
  final String? pieza;

  /// Color de su orilla de noche; si no se da, el del vidrio.
  final Color? luz;

  /// En lugar de la pieza (por ejemplo, un avatar o un botón).
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final angosto = MediaQuery.sizeOf(context).width < 350 || Espacios.escala(context) > 1.25;
    final derecha =
        accion ??
        (pieza == null || angosto
            ? null
            : SizedBox(width: 104, height: 96, child: PiezaCentrada(pieza!, parte: 0.92, luz: luz ?? k.vidrio)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // Alineado con los títulos de las secciones.
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(titulo, maxLines: 3, overflow: TextOverflow.ellipsis, style: t.headlineLarge),
                  ),
                  if (subtitulo != null && subtitulo!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitulo!,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(color: k.tenue),
                    ),
                  ],
                ],
              ),
            ),
            if (derecha != null) ...[const SizedBox(width: 12), derecha],
          ],
        ),
        if (datos.isNotEmpty) ...[const SizedBox(height: 18), HojaDatos(datos)],
      ],
    );
  }
}

/// Varias cifras en una hoja, separadas por una línea fina.
class HojaDatos extends StatelessWidget {
  const HojaDatos(this.datos, {super.key, this.canto, this.avance = 1});
  final List<Dato> datos;
  final Color? canto;
  final double avance;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Hoja(
      canto: canto,
      avance: avance,
      padding: EdgeInsets.fromLTRB(4, 14, 4, canto == null ? 14 : 18),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, d) in datos.indexed) ...[
              if (i > 0) VerticalDivider(width: 1, thickness: 1, indent: 4, endIndent: 4, color: k.linea),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(d.valor, maxLines: 1, style: t.headlineMedium),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (d.color != null) ...[
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(color: d.color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            // Una sola palabra se achica en vez de partirse.
                            child: d.etiqueta.contains(' ')
                                ? Text(
                                    d.etiqueta,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.labelMedium?.copyWith(color: k.tenue, height: 1.2),
                                  )
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      d.etiqueta,
                                      maxLines: 1,
                                      style: t.labelMedium?.copyWith(color: k.tenue, height: 1.2),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Búsqueda: campo en píldora, alto para el pulgar.
class BarraBusqueda extends StatelessWidget {
  const BarraBusqueda({
    super.key,
    required this.onChanged,
    this.pista = 'Buscar',
    this.controller,
    this.autofocus = false,
  });
  final ValueChanged<String> onChanged;
  final String pista;
  final TextEditingController? controller;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final borde = OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none);
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: pista,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 18, right: 11),
          child: Icon(Iconos.buscar, size: 20, color: k.tinta),
        ),
        prefixIconConstraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        border: borde,
        enabledBorder: borde,
        focusedBorder: borde.copyWith(borderSide: BorderSide(color: k.vidrio, width: 1.8)),
      ),
    );
  }
}

/// Transición compartida entre una lista y su detalle: lo de la fila «vuela»
/// a la siguiente pantalla. Usa la misma [etiqueta] en los dos lados (por
/// ejemplo `'cliente_<id>'`).
class HeroSuave extends StatelessWidget {
  const HeroSuave({super.key, required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: etiqueta,
      // Durante el vuelo se escala dentro de su caja y conserva el estilo de
      // texto (sin el subrayado amarillo de Flutter).
      flightShuttleBuilder: (context, animacion, direccion, desde, hacia) {
        final destino = (direccion == HeroFlightDirection.push ? hacia : desde).widget as Hero;
        return Material(
          type: MaterialType.transparency,
          child: FittedBox(child: destino.child),
        );
      },
      child: child,
    );
  }
}
