import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import 'azulejos.dart';

/// Ícono dentro de un azulejo chico. Cada ícono tiene siempre la misma
/// pintura, así las listas largas se reconocen por color.
class IconoAzulejo extends StatelessWidget {
  const IconoAzulejo(this.icono, {super.key, this.color, this.pintura, this.tamano = 44});

  final IconData icono;

  /// Color liso propio (por ejemplo, el de un estado). Gana a [pintura].
  final Color? color;
  final Pintura? pintura;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final p = pintura ?? Pintura.para(icono);
    final fondo = color ?? p.muro(b);
    final sombra = color == null ? p.zoclo(b) : AppPalette.tinta;
    return ClipRRect(
      borderRadius: BorderRadius.circular(tamano * 0.30),
      child: SizedBox.square(
        dimension: tamano,
        child: ColoredBox(
          color: fondo,
          child: CustomPaint(
            painter: PintorAzulejo(Color.lerp(fondo, sombra, 0.22)!, radio: 0.27),
            child: Icon(icono, size: tamano * 0.52, color: AppPalette.tintaSobre(fondo)),
          ),
        ),
      ),
    );
  }
}

/// Título grande de las pestañas principales, con una línea de contexto
/// debajo (p. ej. "12 productos").
class TituloPestana extends StatelessWidget {
  const TituloPestana(this.titulo, {super.key, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    // Ya es la letra más grande de la pantalla: crece poco para no salirse de
    // la barra.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(titulo, maxLines: 1, style: t.displaySmall),
          ),
          if (subtitulo != null && subtitulo!.isNotEmpty)
            Text(
              subtitulo!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

/// La casita de una persona: la pared con su pintura, el guardapolvo y sus
/// iniciales. Es la misma casa en toda la app.
class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales(this.nombre, {super.key, this.tamano = 48, this.pintura});

  final String nombre;
  final double tamano;
  final Pintura? pintura;

  static String iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
    return (partes[0].substring(0, 1) + partes[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final p = pintura ?? Pintura.para(nombre);
    final franja = tamano * 0.17;
    return ClipRRect(
      borderRadius: BorderRadius.circular(tamano * 0.28),
      child: SizedBox.square(
        dimension: tamano,
        child: Column(
          children: [
            Expanded(
              child: ColoredBox(
                color: p.muro(b),
                child: Center(
                  child: Text(
                    iniciales(nombre),
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: p.tinta(b), fontSize: tamano * 0.46, fontWeight: FontWeight.w900, height: 1),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: franja,
              width: tamano,
              child: ColoredBox(color: p.zoclo(b)),
            ),
          ],
        ),
      ),
    );
  }
}
