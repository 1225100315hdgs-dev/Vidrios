import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/showroom.dart';

/// Ícono dentro de un círculo suave, para filas y avisos.
class IconoSuave extends StatelessWidget {
  const IconoSuave(this.icono, {super.key, this.tono, this.tamano = 42});

  final IconData icono;

  /// Con un estado, toma sus colores.
  final Tono? tono;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: tono?.fondo ?? k.relleno, shape: BoxShape.circle),
      child: Icon(icono, size: tamano * 0.47, color: tono?.contenido ?? k.tinta),
    );
  }
}

/// Título de las pestañas principales, con una línea de contexto debajo (p.
/// ej. "12 productos").
class TituloPestana extends StatelessWidget {
  const TituloPestana(this.titulo, {super.key, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Ya es la letra más grande de la pantalla: crece poco para no salirse de
    // la barra.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(titulo, maxLines: 1, style: t.headlineLarge),
          ),
          if (subtitulo != null && subtitulo!.isNotEmpty)
            Text(
              subtitulo!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue),
            ),
        ],
      ),
    );
  }
}

/// Las iniciales de una persona o un negocio, en un círculo del color del
/// vidrio.
class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales(this.nombre, {super.key, this.tamano = 46});

  final String nombre;
  final double tamano;

  static String iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
    return (partes[0].substring(0, 1) + partes[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final fondo = Color.lerp(k.noche ? k.suave : k.hoja, k.vidrio, k.noche ? 0.16 : 0.20)!;
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, shape: BoxShape.circle),
      child: MediaQuery.withNoTextScaling(
        child: Text(
          iniciales(nombre),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppPalette.contraste(k.tinta, fondo) >= 4.5 ? k.tinta : AppPalette.tintaSobre(fondo),
            fontSize: tamano * 0.36,
            height: 1,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}
