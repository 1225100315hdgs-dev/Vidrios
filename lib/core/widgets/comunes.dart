import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/iconos.dart';
import '../theme/showroom.dart';
import 'espacios.dart';
import 'hoja.dart';
import 'pieza.dart';
import 'shimmer.dart';

/// Estado vacío: una hoja de vidrio con el ícono esmerilado, qué falta y cómo
/// empezar.
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({super.key, required this.icono, required this.titulo, this.mensaje, this.accion});

  final IconData icono;
  final String titulo;
  final String? mensaje;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: Espacios.lista(context, const EdgeInsets.fromLTRB(32, 12, 32, 28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VidrioGrabado(icono: icono, tam: 190),
            const SizedBox(height: 4),
            Text(titulo, textAlign: TextAlign.center, style: t.headlineSmall),
            if (mensaje != null) ...[
              const SizedBox(height: 7),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  mensaje!,
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: k.tenue),
                ),
              ),
            ],
            if (accion != null) ...[const SizedBox(height: 22), accion!],
          ],
        ),
      ),
    );
  }
}

/// Una hoja de vidrio parada con un ícono grabado, en la misma perspectiva.
class VidrioGrabado extends StatelessWidget {
  const VidrioGrabado({super.key, required this.icono, this.tam = 190, this.luz});

  final IconData icono;
  final double tam;
  final Color? luz;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    return SizedBox.square(
      dimension: tam,
      child: PiezaCentrada(
        'hoja_100',
        parte: 0.62,
        luz: luz ?? k.vidrio,
        grabado: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0016)
            ..rotateY(0.42),
          child: Icon(
            icono,
            size: tam * 0.25,
            color: k.tinta.withValues(alpha: k.noche ? 1 : 0.78),
          ),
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
          padding: Espacios.lista(context, const EdgeInsets.all(AppTheme.margen)),
          itemCount: filas,
          separatorBuilder: (_, _) => const SizedBox(height: AppTheme.hueco),
          itemBuilder: (_, _) => const Hoja(
            child: Row(
              children: [
                SkeletonBox(ancho: 64, alto: 64, radio: 14),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(ancho: 150, alto: 15),
                      SizedBox(height: 9),
                      SkeletonBox(ancho: 100, alto: 11),
                      SizedBox(height: 12),
                      SkeletonBox(ancho: 84, alto: 17),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso corto dentro de una pantalla: su tono suave, el ícono y el texto.
class Nota extends StatelessWidget {
  const Nota(this.texto, {super.key, required this.tono, this.icono = Iconos.info, this.margen, this.accion});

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
      padding: const EdgeInsets.fromLTRB(14, 13, 16, 13),
      decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(AppTheme.radio)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: tono.contenido),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texto,
                  style: t.bodyMedium?.copyWith(color: tono.contenido, fontWeight: FontWeight.w500),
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

/// Sección: su título y su contenido. Con [enHoja] el contenido va dentro de
/// una hoja.
class Seccion extends StatelessWidget {
  const Seccion({
    super.key,
    required this.titulo,
    required this.child,
    this.accion,
    this.enHoja = false,
    this.padding = const EdgeInsets.all(16),
  });

  final String titulo;
  final Widget child;
  final Widget? accion;
  final bool enHoja;

  /// Relleno de la hoja (solo con [enHoja]).
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TituloSeccion(titulo, accion: accion),
      const SizedBox(height: 10),
      if (enHoja) Hoja(padding: padding, child: child) else child,
    ],
  );
}

/// Título de sección, con una acción a la derecha si hace falta. Va un poco
/// más adentro que las hojas, alineado con su texto.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.titulo, {super.key, this.accion});

  final String titulo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 30),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(titulo, style: Theme.of(context).textTheme.headlineSmall)),
          ),
          ?accion,
        ],
      ),
    ),
  );
}

/// Fila etiqueta — importe. Con [resaltar] es el total.
class FilaImporte extends StatelessWidget {
  const FilaImporte(this.etiqueta, this.valor, {super.key, this.resaltar = false, this.color});

  final String etiqueta;
  final String valor;
  final bool resaltar;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: resaltar ? 6 : 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: resaltar ? t.titleMedium?.copyWith(color: color) : t.bodyMedium?.copyWith(color: color ?? k.tenue),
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
                  : t.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: color ?? k.tinta),
            ),
          ),
        ],
      ),
    );
  }
}

/// Guarda los controladores de una hoja o un diálogo y los libera cuando de
/// verdad desaparece. Liberarlos justo después de `await showDialog` falla:
/// mientras se anima la salida, el campo de texto todavía los usa.
class ConCampos extends StatefulWidget {
  const ConCampos({super.key, required this.campos, required this.child});

  final List<ChangeNotifier> campos;
  final Widget child;

  @override
  State<ConCampos> createState() => _ConCamposState();
}

class _ConCamposState extends State<ConCampos> {
  @override
  void dispose() {
    for (final c in widget.campos) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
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

  /// Abre otra app (WhatsApp, teléfono, mapas) y avisa si no se pudo: un
  /// botón que no hace nada parece descompuesto.
  static Future<void> abrir(BuildContext context, Future<bool> accion) async {
    if (await accion || !context.mounted) return;
    snack(context, 'Este teléfono no tiene una app para abrirlo.', error: true);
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
