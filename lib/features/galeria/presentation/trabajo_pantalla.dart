import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/prisma.dart';
import '../data/galeria_repositorio.dart';
import '../domain/trabajo.dart';

final _fotosProvider = FutureProvider.autoDispose.family<(String?, String?), String>(
    (ref, id) => ref.watch(galeriaRepositorioProvider).fotos(id));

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
    final ok = await Avisos.confirmar(context,
        titulo: 'Eliminar trabajo',
        mensaje: 'Se borrarán "${t.titulo}" y sus fotos.',
        aceptar: 'Eliminar',
        destructivo: true);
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
        body: const EstadoVacio(
            icono: Icons.photo_rounded, titulo: 'Este trabajo ya no existe'),
      );
    }
    final puedeBorrar = s.esAdmin || t.creadoPor == s.uid;
    final antes = fotos.value?.$1 ?? t.miniAntes;
    final despues = fotos.value?.$2 ?? t.miniDespues;
    return FondoCristal(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(t.titulo),
        actions: [
          if (puedeBorrar)
            IconButton(
              tooltip: 'Eliminar',
              onPressed: () => _eliminar(t),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: Espacios.lista(context, const EdgeInsets.all(16)),
        children: [
          AspectRatio(
            aspectRatio: 3 / 4,
            child: LayoutBuilder(builder: (context, caja) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(fit: StackFit.expand, children: [
                  Hero(
                    tag: 'trabajo_${t.id}',
                    child: Image.memory(base64Decode(despues),
                        fit: BoxFit.cover, gaplessPlayback: true),
                  ),
                  ClipRect(
                    clipper: _Corte(_corte),
                    child: Image.memory(base64Decode(antes),
                        fit: BoxFit.cover, gaplessPlayback: true),
                  ),
                  // Línea de corte con la luz del prisma y una perilla al centro.
                  Positioned(
                    left: caja.maxWidth * _corte - 1.5,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      decoration: BoxDecoration(
                        gradient: degradadoPrisma(inicio: Alignment.topCenter, fin: Alignment.bottomCenter),
                      ),
                    ),
                  ),
                  Positioned(
                    left: caja.maxWidth * _corte - 20,
                    top: caja.maxHeight / 2 - 20,
                    child: IgnorePointer(
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: degradadoPrisma(inicio: Alignment.topLeft, fin: Alignment.bottomRight),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 10)],
                        ),
                        child: const Icon(Icons.compare_arrows_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                  Positioned(left: 10, top: 10, child: Chip(label: const Text('Antes'))),
                  Positioned(right: 10, top: 10, child: Chip(label: const Text('Después'))),
                  if (fotos.isLoading)
                    const Positioned(
                        right: 12, bottom: 12, child: CircularProgressIndicator()),
                ]),
              );
            }),
          ),
          Slider(
            value: _corte,
            onChanged: (v) => setState(() => _corte = v),
            semanticFormatterCallback: (v) => 'Antes ${(v * 100).round()}%',
          ),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.titulo, style: texto.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const LineaPrisma(ancho: 30),
              const SizedBox(height: 8),
              Row(children: [
                Icon(Icons.event_rounded, size: 16, color: c.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text([
                    Fechas.larga(t.fecha),
                    if (t.clienteNombre.isNotEmpty) t.clienteNombre,
                  ].join(' · '), style: texto.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
                ),
              ]),
              if (t.descripcion.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(t.descripcion, style: texto.bodyLarge),
              ],
            ]),
          ),
          if (fotos.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('No se pudieron cargar las fotos completas: '
                  '${Fallo.mensajeDe(fotos.error!)}'),
            ),
        ],
      ),
      ),
    );
  }
}

class _Corte extends CustomClipper<Rect> {
  _Corte(this.fraccion);
  final double fraccion;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraccion, size.height);

  @override
  bool shouldReclip(_Corte old) => old.fraccion != fraccion;
}
