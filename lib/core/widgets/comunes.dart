import 'package:material_ui/material_ui.dart';

import '../../core/widgets/espacios.dart';
import '../theme/cristal_theme.dart';
import 'animaciones.dart';
import 'glass_card.dart';
import 'prisma.dart';
import 'moderno.dart';
import 'shimmer.dart';

/// Estado vacío con ilustración (paneles de vidrio dibujados con los
/// colores del tema), mensaje amable y una acción.
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.mensaje,
    this.accion,
  });

  final IconData icono;
  final String titulo;
  final String? mensaje;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: Espacios.lista(context, const EdgeInsets.all(32)),
        child: EntradaEscalonada(
          indice: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 168,
                height: 132,
                child: CustomPaint(
                  painter: _IlustracionVidrio(c, CristalTheme.of(context)),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Icon(icono, size: 44, color: c.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(titulo,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              if (mensaje != null) ...[
                const SizedBox(height: 6),
                Text(mensaje!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.onSurfaceVariant)),
              ],
              if (accion != null) ...[const SizedBox(height: 20), accion!],
            ],
          ),
        ),
      ),
    );
  }
}

class _IlustracionVidrio extends CustomPainter {
  _IlustracionVidrio(this.c, this.k);
  final ColorScheme c;
  final CristalTheme k;

  @override
  void paint(Canvas canvas, Size s) {
    final sombra = Paint()..color = c.primary.withValues(alpha: 0.10);
    canvas.drawOval(Rect.fromLTWH(s.width * 0.12, s.height * 0.86, s.width * 0.76, 14), sombra);
    void panel(Rect r, double giro, Color color) {
      canvas.save();
      canvas.translate(r.center.dx, r.center.dy);
      canvas.rotate(giro);
      final rr = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height),
          const Radius.circular(14));
      canvas.drawRRect(rr, Paint()..color = color);
      canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = k.bordeVidrio);
      final brillo = Paint()
        ..color = k.brillo
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(-r.width * 0.25, r.height * 0.05),
          Offset(-r.width * 0.02, -r.height * 0.28), brillo);
      canvas.restore();
    }

    panel(Rect.fromLTWH(s.width * 0.08, s.height * 0.12, s.width * 0.46, s.height * 0.66),
        -0.16, k.manchas[0]);
    panel(Rect.fromLTWH(s.width * 0.44, s.height * 0.10, s.width * 0.46, s.height * 0.66),
        0.14, k.manchas[1]);
    panel(Rect.fromLTWH(s.width * 0.26, s.height * 0.04, s.width * 0.48, s.height * 0.76),
        0, k.vidrio);
  }

  @override
  bool shouldRepaint(_IlustracionVidrio old) => old.c != c || old.k != k;
}

/// Lista "esqueleto" con brillo mientras cargan los datos.
class ListaEsqueleto extends StatelessWidget {
  const ListaEsqueleto({super.key, this.filas = 6});
  final int filas;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando',
      child: Shimmer(
        child: ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: Espacios.lista(context, const EdgeInsets.all(16)),
          itemCount: filas,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, _) => const Row(
            children: [
              SkeletonBox(alto: 48, circulo: true),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(ancho: 180, alto: 14),
                    SizedBox(height: 8),
                    SkeletonBox(ancho: 110, alto: 12),
                  ],
                ),
              ),
              SkeletonBox(ancho: 64, alto: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sección con título dentro de una tarjeta de vidrio.
class Seccion extends StatelessWidget {
  const Seccion({super.key, required this.titulo, required this.child, this.accion, this.icono});

  final String titulo;
  final Widget child;
  final Widget? accion;

  /// Ícono de color junto al título (opcional).
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    // Etiqueta pequeña en mayúsculas arriba de la tarjeta (estilo moderno de
    // ajustes); la tarjeta lleva solo el contenido.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 4, 8),
          child: Row(children: [
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: LineaPrisma(key: Key('seccion_prisma'), ancho: 3, alto: 14, vertical: true),
            ),
            if (icono != null) ...[
              Icon(icono, size: 16, color: colorVivo(context, icono!)),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                titulo.toUpperCase(),
                style: t.labelMedium?.copyWith(
                  color: c.onSurfaceVariant,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ?accion,
          ]),
        ),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: child,
        ),
      ],
    );
  }
}

/// Fila etiqueta — importe.
class FilaImporte extends StatelessWidget {
  const FilaImporte(this.etiqueta, this.valor,
      {super.key, this.resaltar = false, this.color});

  final String etiqueta;
  final String valor;
  final bool resaltar;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final estilo = TextStyle(
      fontSize: resaltar ? 18 : 14,
      fontWeight: resaltar ? FontWeight.bold : FontWeight.normal,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(child: Text(etiqueta, style: estilo)),
        Text(valor, style: estilo),
      ]),
    );
  }
}

/// Diálogos y avisos.
class Avisos {
  Avisos._();

  static void snack(BuildContext context, String mensaje, {bool error = false}) {
    final c = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(mensaje),
        backgroundColor: error ? c.error : null,
      ));
  }

  static Future<bool> confirmar(
    BuildContext context, {
    required String titulo,
    required String mensaje,
    String aceptar = 'Confirmar',
    bool destructivo = false,
  }) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final c = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Text(titulo),
          content: Text(mensaje),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar')),
            FilledButton(
              style: destructivo
                  ? FilledButton.styleFrom(
                      backgroundColor: c.error, foregroundColor: c.onError)
                  : null,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(aceptar),
            ),
          ],
        );
      },
    );
    return r ?? false;
  }
}
