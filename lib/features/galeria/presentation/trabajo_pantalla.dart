import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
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
    if (!ok || !mounted) return;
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
    final k = Showroom.of(context);
    final texto = Theme.of(context).textTheme;
    if (t == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EstadoVacio(icono: Iconos.foto, titulo: 'Este trabajo ya no existe'),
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
              IconButton(tooltip: 'Eliminar', onPressed: () => _eliminar(t), icon: const Icon(Iconos.borrar)),
          ],
        ),
        body: ListView(
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: LayoutBuilder(
                builder: (context, caja) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radioGrande),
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
                        // El canto que se recorre: de un lado antes, del otro después.
                        Positioned(
                          left: caja.maxWidth * _corte - 1.5,
                          top: 0,
                          bottom: 0,
                          child: const SizedBox(width: 3, child: ColoredBox(color: AppPalette.blanco)),
                        ),
                        Positioned(
                          left: caja.maxWidth * _corte - 22,
                          top: caja.maxHeight / 2 - 22,
                          child: IgnorePointer(
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: AppPalette.blanco,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 4))],
                              ),
                              child: const Icon(Iconos.comparar, size: 22, color: AppPalette.accionDia),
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
            const SizedBox(height: 8),
            Text(
              [Fechas.larga(t.fecha), if (t.clienteNombre.isNotEmpty) t.clienteNombre].join(', '),
              style: texto.bodyMedium?.copyWith(color: k.tenue),
            ),
            if (t.descripcion.isNotEmpty) ...[const SizedBox(height: 10), Text(t.descripcion, style: texto.bodyLarge)],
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
    padding: const EdgeInsets.fromLTRB(12, 5, 12, 6),
    decoration: const ShapeDecoration(color: Color(0xCC0B1411), shape: StadiumBorder()),
    child: Text(texto, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppPalette.blanco)),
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
