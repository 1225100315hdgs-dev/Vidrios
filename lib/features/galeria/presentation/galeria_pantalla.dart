import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/shimmer.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/galeria_repositorio.dart';
import '../domain/trabajo.dart';

/// Galería de trabajos realizados: cuadrícula con la miniatura de "después"
/// y una esquina con la de "antes".
class GaleriaPantalla extends ConsumerWidget {
  const GaleriaPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trabajos realizados')),
      // Sin trabajos, el botón de en medio ya invita a subir el primero.
      floatingActionButton: (ref.watch(trabajosProvider).value ?? const []).isEmpty
          ? null
          : BotonFlotante(
              heroTag: 'fab_galeria',
              onPressed: () => context.push(Rutas.galeriaNuevo),
              icono: Icons.add_a_photo_rounded,
              texto: 'Nuevo trabajo',
            ),
      body: FondoApp(
        child: SafeArea(
          child: ref
              .watch(trabajosProvider)
              .when(
                loading: () => const GridEsqueleto(),
                error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
                data: (lista) => lista.isEmpty
                    ? EstadoVacio(
                        icono: Icons.photo_library_rounded,
                        titulo: 'Presume tu trabajo',
                        mensaje: 'Sube fotos de antes y después para mostrarlas a tus clientes.',
                        accion: PrimaryButton(
                          expandido: false,
                          onPressed: () => context.push(Rutas.galeriaNuevo),
                          icono: Icons.add_a_photo_rounded,
                          texto: 'Agregar el primero',
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, caja) {
                          final columnas = (caja.maxWidth / 200).floor().clamp(2, 5);
                          return CustomScrollView(
                            slivers: [
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(20, 6, 20, Espacios.finalDeLista(context, extra: 96)),
                                sliver: SliverGrid(
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columnas,
                                    mainAxisSpacing: 22,
                                    crossAxisSpacing: 14,
                                    childAspectRatio: 0.70,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, i) => EntradaEscalonada(
                                      indice: i,
                                      child: _TarjetaTrabajo(trabajo: lista[i]),
                                    ),
                                    childCount: lista.length,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
        ),
      ),
    );
  }
}

class _TarjetaTrabajo extends StatelessWidget {
  const _TarjetaTrabajo({required this.trabajo});
  final Trabajo trabajo;

  @override
  Widget build(BuildContext context) {
    final t = trabajo;
    final c = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    void abrir() => context.push(Rutas.trabajo(t.id));
    return Semantics(
      button: true,
      child: PressableScale(
        onTap: abrir,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: abrir,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Hero(
                        tag: 'trabajo_${t.id}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: Image.memory(base64Decode(t.miniDespues), fit: BoxFit.cover, gaplessPlayback: true),
                        ),
                      ),
                    ),
                    // Cómo estaba antes, en su ventanita.
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: c.surface, width: 4),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.memory(base64Decode(t.miniAntes), fit: BoxFit.cover),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(t.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: texto.titleMedium),
              Text(Fechas.corta(t.fecha), style: texto.bodySmall?.copyWith(color: c.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
