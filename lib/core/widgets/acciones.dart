import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/iconos.dart';
import '../theme/showroom.dart';
import 'animaciones.dart';
import 'espacios.dart';
import 'hoja.dart';
import 'pieza.dart';

/// Acción chica: el ícono y una o dos palabras debajo. Van varias juntas en un
/// [PanelAcciones] o en el [Muelle].
class Accion extends StatelessWidget {
  const Accion({super.key, required this.icono, required this.texto, required this.onTap});

  final IconData icono;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: texto,
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        escala: 0.92,
        child: InkResponse(
          onTap: onTap,
          radius: 46,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icono, color: k.tinta, size: 24),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(texto, maxLines: 1, style: t.labelMedium?.copyWith(height: 1.15)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Varias acciones en una sola hoja, en filas de [columnas].
class PanelAcciones extends StatelessWidget {
  const PanelAcciones({super.key, required this.hijos, this.columnas = 3});

  final List<Widget> hijos;
  final int columnas;

  @override
  Widget build(BuildContext context) => Hoja(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: FilasDe(columnas: columnas, hijos: hijos),
  );
}

/// Reparte [hijos] en filas de [columnas] del mismo ancho.
class FilasDe extends StatelessWidget {
  const FilasDe({super.key, required this.hijos, required this.columnas, this.hueco = 0});

  final List<Widget> hijos;
  final int columnas;
  final double hueco;

  @override
  Widget build(BuildContext context) {
    final filas = (hijos.length / columnas).ceil();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var f = 0; f < filas; f++) ...[
          if (f > 0) SizedBox(height: hueco),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = f * columnas; i < (f + 1) * columnas; i++) ...[
                  if (i > f * columnas) SizedBox(width: hueco),
                  Expanded(child: i < hijos.length ? hijos[i] : const SizedBox.shrink()),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Acción grande: una hoja con su nombre, para qué sirve y una pieza en 3D o
/// un ícono.
class HojaAccion extends StatelessWidget {
  const HojaAccion({
    super.key,
    required this.icono,
    required this.texto,
    required this.onTap,
    this.detalle,
    this.pieza,
    this.luz,
    this.alto = 132,
  });

  final IconData icono;
  final String texto;
  final String? detalle;
  final VoidCallback onTap;

  /// Nombre de una pieza en 3D; asoma en la esquina de arriba a la derecha.
  final String? pieza;
  final Color? luz;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final escala = Espacios.escala(context);
    return Semantics(
      button: true,
      label: detalle == null ? texto : '$texto. $detalle',
      excludeSemantics: true,
      child: Hoja(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: alto * (1 + (escala - 1) * 0.6)),
          child: Stack(
            children: [
              if (pieza != null)
                Positioned(right: 6, top: 6, width: 92, height: 78, child: PiezaCentrada(pieza!, luz: luz ?? k.vidrio)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 14, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icono, color: k.tinta, size: 23),
                    SizedBox(height: alto * 0.30),
                    Text(texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                    if (detalle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          detalle!,
                          maxLines: escala > 1.15 ? 3 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: k.tenue, height: 1.3),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila que lleva a otra pantalla: ícono, nombre, detalle y flecha. Van varias
/// dentro de una hoja.
class FilaMenu extends StatelessWidget {
  const FilaMenu({
    super.key,
    required this.icono,
    required this.titulo,
    this.detalle,
    this.onTap,
    this.derecha,
    this.peligro = false,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final VoidCallback? onTap;

  /// En lugar de la flecha.
  final Widget? derecha;
  final bool peligro;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final color = peligro ? k.peligro.contenido : k.tinta;
    return ListTile(
      leading: Icon(icono, color: color, size: 22),
      title: Text(titulo, style: peligro ? TextStyle(color: color) : null),
      subtitle: detalle == null ? null : Text(detalle!),
      trailing: derecha ?? (onTap == null ? null : Icon(Iconos.derecha, size: 18, color: k.tenue)),
      onTap: onTap,
    );
  }
}

/// Filas juntas en una hoja, separadas por una línea fina que empieza donde
/// empieza el texto.
class HojaFilas extends StatelessWidget {
  const HojaFilas({super.key, required this.hijos, this.sangria = 54, this.canto});

  final List<Widget> hijos;

  /// Dónde empieza la línea; 0 para que cruce toda la hoja.
  final double sangria;
  final Color? canto;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    return Hoja(
      canto: canto,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, h) in hijos.indexed) ...[
            if (i > 0) Divider(height: 1, indent: sangria, endIndent: sangria == 0 ? 0 : 16, color: k.linea),
            h,
          ],
        ],
      ),
    );
  }
}

/// Muelle: hoja de vidrio que flota sobre la escena de Inicio con lo que más
/// se usa.
class Muelle extends StatelessWidget {
  const Muelle({super.key, required this.hijos});
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    const radio = BorderRadius.all(Radius.circular(AppTheme.radioGrande + 2));
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radio, boxShadow: k.sombraFlotante),
      child: ClipRRect(
        borderRadius: radio,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(
            color: k.hoja.withValues(alpha: k.noche ? 0.80 : 0.84),
            shape: RoundedRectangleBorder(
              borderRadius: radio,
              side: BorderSide(color: k.noche ? k.linea : k.hoja.withValues(alpha: 0.9)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: FilasDe(columnas: hijos.length, hijos: hijos),
            ),
          ),
        ),
      ),
    );
  }
}

/// Algo que espera una respuesta: qué es, un detalle y su botón. El canto dice
/// qué tan urgente es.
class TarjetaPendiente extends StatelessWidget {
  const TarjetaPendiente({
    super.key,
    required this.titulo,
    required this.detalle,
    this.boton,
    this.canto,
    this.avance = 0.45,
    this.onTap,
    this.inicio,
  });

  final String titulo;
  final String detalle;

  /// Normalmente un FilledButton corto.
  final Widget? boton;
  final Color? canto;
  final double avance;
  final VoidCallback? onTap;

  /// Antes del texto (un avatar o un ícono).
  final Widget? inicio;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Hoja(
      canto: canto ?? k.advertencia.canto,
      avance: avance,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 15, 14, 19),
      child: Row(
        children: [
          if (inicio != null) ...[inicio!, const SizedBox(width: 13)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                Text(
                  detalle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(color: k.tenue),
                ),
              ],
            ),
          ),
          if (boton != null) ...[const SizedBox(width: 12), boton!],
        ],
      ),
    );
  }
}
