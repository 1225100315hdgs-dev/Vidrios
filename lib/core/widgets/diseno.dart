import 'package:material_ui/material_ui.dart';

import 'moderno.dart';

/// Ícono dentro de un cuadrito redondeado con fondo de color suave: le da a
/// las listas (Ajustes, menús, detalles) un aire más moderno que el ícono
/// suelto.
class IconoTintado extends StatelessWidget {
  const IconoTintado(this.icono, {super.key, this.color, this.tamano = 40});

  final IconData icono;
  final Color? color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    // Sin color propio, cada ícono toma uno vivo y fijo de la paleta: las
    // listas se ven de colores, como en los ajustes de un teléfono moderno.
    final base = color ?? colorVivo(context, icono);
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tamano * 0.32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base.withValues(alpha: 0.24), base.withValues(alpha: 0.10)],
        ),
        border: Border.all(color: base.withValues(alpha: 0.18)),
      ),
      child: Icon(icono, size: tamano * 0.52, color: base),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(titulo, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        if (subtitulo != null && subtitulo!.isNotEmpty)
          Text(
            subtitulo!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
          ),
      ],
    );
  }
}

/// Círculo con las iniciales (cliente, usuario) sobre el degradado de la app.
class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales(this.nombre, {super.key, this.tamano = 44, this.colores});

  final String nombre;
  final double tamano;

  /// Degradado propio (por ejemplo, el color del estado de la cotización).
  final List<Color>? colores;

  static String iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
    return (partes[0].substring(0, 1) + partes[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    // Cada persona tiene su color (siempre el mismo para el mismo nombre).
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colores ?? coloresPara(nombre),
        ),
      ),
      child: Text(
        iniciales(nombre),
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: tamano * 0.38),
      ),
    );
  }
}
