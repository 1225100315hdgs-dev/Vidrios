import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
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
              icono: Iconos.camara,
              texto: 'Nuevo trabajo',
            ),
      body: FondoApp(
        child: SafeArea(
          child: ref
              .watch(trabajosProvider)
              .when(
                loading: () => const GridEsqueleto(),
                error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
                data: (lista) => lista.isEmpty
                    ? EstadoVacio(
                        icono: Iconos.galeria,
                        titulo: 'Presume tu trabajo',
                        mensaje: 'Sube fotos de antes y después para mostrarlas a tus clientes.',
                        accion: PrimaryButton(
                          expandido: false,
                          onPressed: () => context.push(Rutas.galeriaNuevo),
                          icono: Iconos.camara,
                          texto: 'Agregar el primero',
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, caja) {
                          final columnas = (caja.maxWidth / 200).floor().clamp(2, 5);
                          return CustomScrollView(
                            slivers: [
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(16, 6, 16, Espacios.finalDeLista(context, extra: 96)),
                                sliver: SliverGrid(
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columnas,
                                    mainAxisSpacing: 20,
                                    crossAxisSpacing: 12,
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
    final k = Showroom.of(context);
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
                          borderRadius: BorderRadius.circular(AppTheme.radioGrande),
                          child: Image.memory(base64Decode(t.miniDespues), fit: BoxFit.cover, gaplessPlayback: true),
                        ),
                      ),
                    ),
                    // Cómo estaba antes, en chico.
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: k.hoja,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: k.hoja, width: 2.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.memory(base64Decode(t.miniAntes), fit: BoxFit.cover),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: texto.titleSmall),
                    Text(Fechas.corta(t.fecha), style: texto.bodySmall?.copyWith(color: k.tenue)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
