import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../domain/guia_cuidados.dart';

/// Guía de cuidados: un tema por tipo de vidrio o aluminio. Cada tema se
/// puede mandar al cliente, o la guía completa al entregar el trabajo.
class GuiaCuidadosPantalla extends ConsumerWidget {
  const GuiaCuidadosPantalla({super.key});

  static IconData _icono(String id) => switch (id) {
    'claro' => Iconos.ventana,
    'bano' => Iconos.regadera,
    'esmerilado' => Iconos.esmerilado,
    'espejo' => Iconos.hoja,
    'pelicula' => Iconos.sol,
    'aluminio' => Iconos.marco,
    _ => Iconos.ajustes,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);

    void compartir(String texto, String asunto) => SharePlus.instance.share(ShareParams(text: texto, subject: asunto));

    return Scaffold(
      appBar: AppBar(title: const Text('Guía de cuidados')),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 0, 16, 24)),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Mándala al cliente cuando entregues el trabajo: el vidrio dura '
                    'más y te recomienda por el buen servicio.',
                    style: t.bodyMedium?.copyWith(color: k.tenue),
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  key: const Key('cuidados_enviar_todo'),
                  texto: 'Enviar la guía completa',
                  icono: Iconos.enviar,
                  onPressed: () => compartir(GuiaCuidados.textoCompleto(negocio: negocio), 'Guía de cuidados'),
                ),
                const SizedBox(height: 22),
                HojaFilas(
                  hijos: [
                    for (final tema in GuiaCuidados.temas)
                      ExpansionTile(
                        key: PageStorageKey('cuidado_${tema.id}'),
                        shape: const Border(),
                        collapsedShape: const Border(),
                        leading: Icon(_icono(tema.id)),
                        title: Text(tema.titulo),
                        subtitle: Text(tema.resumen, style: t.bodySmall?.copyWith(color: k.tenue)),
                        childrenPadding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Lista('Recomendado', tema.hacer, Iconos.correcto, k.exito.contenido),
                          const SizedBox(height: 12),
                          _Lista('Evita', tema.evitar, Iconos.cancelar, k.peligro.contenido),
                          const SizedBox(height: 8),
                          SecondaryButton(
                            onPressed: () =>
                                compartir(tema.textoParaCliente(negocio: negocio), 'Cuidados: ${tema.titulo}'),
                            icono: Iconos.compartir,
                            texto: 'Enviar este tema',
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista(this.titulo, this.puntos, this.icono, this.color);
  final String titulo;
  final List<String> puntos;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: t.titleSmall),
        const SizedBox(height: 7),
        for (final p in puntos)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icono, size: 18, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(p, style: t.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}
