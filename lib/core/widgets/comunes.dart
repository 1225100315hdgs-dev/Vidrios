import 'package:material_ui/material_ui.dart';

import '../../core/widgets/espacios.dart';
import '../theme/app_palette.dart';
import '../theme/fachada_theme.dart';
import 'fachada.dart';
import 'shimmer.dart';

/// Estado vacío: una casa sin ventanas todavía, qué falta y cómo empezar.
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({super.key, required this.icono, required this.titulo, this.mensaje, this.accion, this.pintura});

  final IconData icono;
  final String titulo;
  final String? mensaje;
  final Widget? accion;
  final Pintura? pintura;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final b = Theme.of(context).brightness;
    final p = pintura ?? FachadaTheme.of(context).pintura;
    return Center(
      child: SingleChildScrollView(
        padding: Espacios.lista(context, const EdgeInsets.all(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(34),
              child: SizedBox(
                width: 196,
                height: 164,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ColoredBox(
                        color: p.muro(b),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(44, 26, 44, 20),
                              child: Ventanas(
                                vanos: const [Vano(120, 100)],
                                estado: LuzVentana.trazo,
                                marco: p.tinta(b),
                                grosor: 3.5,
                              ),
                            ),
                            Icon(icono, size: 40, color: p.tinta(b)),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 28, child: ColoredBox(color: p.zoclo(b))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(titulo, textAlign: TextAlign.center, style: t.headlineSmall),
            if (mensaje != null) ...[
              const SizedBox(height: 8),
              Text(
                mensaje!,
                textAlign: TextAlign.center,
                style: t.bodyLarge?.copyWith(color: c.onSurfaceVariant),
              ),
            ],
            if (accion != null) ...[const SizedBox(height: 24), accion!],
          ],
        ),
      ),
    );
  }
}

/// Lista "esqueleto" mientras cargan los datos.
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
          padding: Espacios.lista(context, const EdgeInsets.all(20)),
          itemCount: filas,
          separatorBuilder: (_, _) => const SizedBox(height: 18),
          itemBuilder: (_, _) => const Row(
            children: [
              SkeletonBox(alto: 52, circulo: true),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [SkeletonBox(ancho: 170, alto: 17), SizedBox(height: 9), SkeletonBox(ancho: 110, alto: 12)],
                ),
              ),
              SkeletonBox(ancho: 64, alto: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aviso corto dentro de una pantalla: un bloque del tono con su ícono.
class Nota extends StatelessWidget {
  const Nota(this.texto, {super.key, required this.tono, this.icono = Icons.info_rounded, this.margen, this.accion});

  final String texto;
  final Tono tono;
  final IconData icono;
  final EdgeInsetsGeometry? margen;

  /// Botón debajo del texto.
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      margin: margen,
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
      decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 21, color: tono.contenido),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texto,
                  style: t.bodyMedium?.copyWith(color: tono.contenido, fontWeight: FontWeight.w600),
                ),
                if (accion != null) ...[const SizedBox(height: 6), accion!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sección: título grande y su contenido directo en la página, sin caja. Lo
/// que separa una sección de otra es el tamaño del título y el aire.
class Seccion extends StatelessWidget {
  const Seccion({super.key, required this.titulo, required this.child, this.accion, this.icono});

  final String titulo;
  final Widget child;
  final Widget? accion;

  /// Se conserva para lectores de pantalla y pruebas; ya no se dibuja.
  final IconData? icono;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TituloSeccion(titulo, accion: accion),
      const SizedBox(height: 10),
      child,
    ],
  );
}

/// Título de sección, con una acción a la derecha si hace falta.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.titulo, {super.key, this.accion});

  final String titulo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(header: true, child: Text(titulo, style: Theme.of(context).textTheme.headlineSmall)),
      ),
      ?accion,
    ],
  );
}

/// Fila etiqueta — importe. Con [resaltar] es el total: letra de rótulo.
class FilaImporte extends StatelessWidget {
  const FilaImporte(this.etiqueta, this.valor, {super.key, this.resaltar = false, this.color});

  final String etiqueta;
  final String valor;
  final bool resaltar;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: resaltar ? 6 : 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: resaltar
                  ? t.titleMedium?.copyWith(color: color)
                  : t.bodyMedium?.copyWith(color: color ?? c.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          // Los textos largos bajan de renglón en vez de empujar la etiqueta.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.56),
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: resaltar
                  ? t.headlineMedium?.copyWith(color: color)
                  : t.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: color ?? c.onSurface),
            ),
          ),
        ],
      ),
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
      ..showSnackBar(
        SnackBar(
          content: error ? Text(mensaje, style: TextStyle(color: c.onError)) : Text(mensaje),
          backgroundColor: error ? c.error : null,
        ),
      );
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
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(
              style: destructivo ? FilledButton.styleFrom(backgroundColor: c.error, foregroundColor: c.onError) : null,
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
