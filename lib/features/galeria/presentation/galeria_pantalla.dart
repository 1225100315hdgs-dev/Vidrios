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
import '../../../core/widgets/moderno.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Trabajos realizados')),
      floatingActionButton: BotonFlotante(
          heroTag: 'fab_galeria',
          onPressed: () => context.push(Rutas.galeriaNuevo),
          icono: Icons.add_a_photo_rounded,
          texto: 'Nuevo trabajo',
        ),
      body: FondoCristal(
        child: SafeArea(
          child: ref.watch(trabajosProvider).when(
                loading: () => const GridEsqueleto(),
                error: (e, _) =>
                    EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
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
                    : LayoutBuilder(builder: (context, caja) {
                        final columnas = (caja.maxWidth / 200).floor().clamp(2, 5);
                        return CustomScrollView(slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            sliver: SliverToBoxAdapter(
                              child: EncabezadoHero(
                                icono: Icons.photo_library_rounded,
                                titulo: 'Galería',
                                subtitulo: 'Tus trabajos de antes y después para presumir',
                                datos: [DatoHero('${lista.length}', 'Trabajos', icono: Icons.collections_rounded)],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(16, 12, 16, Espacios.finalDeLista(context, extra: 96)),
                            sliver: SliverGrid(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columnas,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.8,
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
                        ]);
                      }),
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
    return GlassCard(
      padding: const EdgeInsets.all(8),
      onTap: () => context.push(Rutas.trabajo(t.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(
                child: Hero(
                  tag: 'trabajo_${t.id}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(base64Decode(t.miniDespues),
                        fit: BoxFit.cover, gaplessPlayback: true),
                  ),
                ),
              ),
              Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.surface, width: 2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.memory(base64Decode(t.miniAntes), fit: BoxFit.cover),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Text(t.titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall),
          Text(Fechas.corta(t.fecha),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: c.onSurfaceVariant)),
        ],
      ),
    );
  }
}
