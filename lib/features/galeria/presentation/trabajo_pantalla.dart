import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/fachada.dart';
import '../data/galeria_repositorio.dart';
import '../domain/trabajo.dart';

final _fotosProvider = FutureProvider.autoDispose.family<(String?, String?), String>(
  (ref, id) => ref.watch(galeriaRepositorioProvider).fotos(id),
);

/// Detalle de un trabajo: comparador antes/después con un deslizador.
class TrabajoPantalla extends ConsumerStatefulWidget {
  const TrabajoPantalla({super.key, required this.trabajoId});
  final String trabajoId;

  @override
  ConsumerState<TrabajoPantalla> createState() => _TrabajoPantallaState();
}

class _TrabajoPantallaState extends ConsumerState<TrabajoPantalla> {
  double _corte = 0.5;

  Future<void> _eliminar(Trabajo t) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Eliminar trabajo',
      mensaje: 'Se borrarán "${t.titulo}" y sus fotos.',
      aceptar: 'Eliminar',
      destructivo: true,
    );
    if (!ok) return;
    try {
      await ref.read(galeriaRepositorioProvider).eliminar(t);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sesionActualProvider);
    final t = (ref.watch(trabajosProvider).value ?? const <Trabajo>[])
        .where((x) => x.id == widget.trabajoId)
        .firstOrNull;
    final fotos = ref.watch(_fotosProvider(widget.trabajoId));
    final c = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    if (t == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EstadoVacio(icono: Icons.photo_rounded, titulo: 'Este trabajo ya no existe'),
      );
    }
    final puedeBorrar = s.esAdmin || t.creadoPor == s.uid;
    final antes = fotos.value?.$1 ?? t.miniAntes;
    final despues = fotos.value?.$2 ?? t.miniDespues;
    return FondoApp(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(t.titulo),
          actions: [
            if (puedeBorrar)
              IconButton(tooltip: 'Eliminar', onPressed: () => _eliminar(t), icon: const Icon(Icons.delete_rounded)),
          ],
        ),
        body: ListView(
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 4, 20, 24)),
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: LayoutBuilder(
                builder: (context, caja) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(34),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: 'trabajo_${t.id}',
                          child: Image.memory(base64Decode(despues), fit: BoxFit.cover, gaplessPlayback: true),
                        ),
                        ClipRect(
                          clipper: _Corte(_corte),
                          child: Image.memory(base64Decode(antes), fit: BoxFit.cover, gaplessPlayback: true),
                        ),
                        // El marco que se recorre: de un lado antes, del otro después.
                        Positioned(
                          left: caja.maxWidth * _corte - 3,
                          top: 0,
                          bottom: 0,
                          child: const SizedBox(width: 6, child: ColoredBox(color: AppPalette.tinta)),
                        ),
                        Positioned(
                          left: caja.maxWidth * _corte - 26,
                          top: caja.maxHeight / 2 - 26,
                          child: const IgnorePointer(
                            child: VentanaMarca(
                              tam: 52,
                              marco: AppPalette.tinta,
                              child: Icon(Icons.compare_arrows_rounded, size: 27),
                            ),
                          ),
                        ),
                        const Positioned(left: 14, top: 14, child: _Letrero('Antes')),
                        const Positioned(right: 14, top: 14, child: _Letrero('Después')),
                        if (fotos.isLoading)
                          const Positioned(right: 12, bottom: 12, child: CircularProgressIndicator()),
                      ],
                    ),
                  );
                },
              ),
            ),
            Slider(
              value: _corte,
              onChanged: (v) => setState(() => _corte = v),
              semanticFormatterCallback: (v) => 'Antes ${(v * 100).round()}%',
            ),
            const SizedBox(height: 10),
            Text(t.titulo, style: texto.displaySmall),
            const SizedBox(height: 6),
            Text(
              [Fechas.larga(t.fecha), if (t.clienteNombre.isNotEmpty) t.clienteNombre].join(', '),
              style: texto.titleSmall?.copyWith(color: c.onSurfaceVariant),
            ),
            if (t.descripcion.isNotEmpty) ...[const SizedBox(height: 14), Text(t.descripcion, style: texto.bodyLarge)],
            if (fotos.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'No se pudieron cargar las fotos completas: '
                  '${Fallo.mensajeDe(fotos.error!)}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Letrero sobre la foto.
class _Letrero extends StatelessWidget {
  const _Letrero(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 7, 14, 8),
    decoration: const ShapeDecoration(color: AppPalette.tinta, shape: StadiumBorder()),
    child: Text(texto, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppPalette.cal)),
  );
}

class _Corte extends CustomClipper<Rect> {
  _Corte(this.fraccion);
  final double fraccion;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraccion, size.height);

  @override
  bool shouldReclip(_Corte old) => old.fraccion != fraccion;
}
