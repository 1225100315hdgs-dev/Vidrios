import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../domain/guia_cuidados.dart';
import '../../../core/widgets/moderno.dart';

/// Guía de cuidados: un tema por tipo de vidrio o aluminio. Cada tema se
/// puede mandar al cliente, o la guía completa al entregar el trabajo.
class GuiaCuidadosPantalla extends ConsumerWidget {
  const GuiaCuidadosPantalla({super.key});

  static IconData _icono(String id) => switch (id) {
        'claro' => Icons.window_rounded,
        'bano' => Icons.shower_rounded,
        'esmerilado' => Icons.blur_on_rounded,
        'espejo' => Icons.crop_portrait_rounded,
        'pelicula' => Icons.wb_sunny_rounded,
        'aluminio' => Icons.border_outer_rounded,
        _ => Icons.settings_rounded,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);

    void compartir(String texto, String asunto) =>
        SharePlus.instance.share(ShareParams(text: texto, subject: asunto));

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Guía de cuidados')),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
                children: [
                  const EncabezadoHero(
                    icono: Icons.cleaning_services_rounded,
                    titulo: 'Guía de cuidados',
                    subtitulo: 'Mándala al cliente cuando entregues el trabajo: el vidrio dura '
                        'más y te recomienda por el buen servicio.',
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < GuiaCuidados.temas.length; i++)
                    EntradaEscalonada(
                      indice: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          padding: EdgeInsets.zero,
                          child: Theme(
                            // Sin las líneas que ExpansionTile dibuja al abrirse.
                            data: Theme.of(context)
                                .copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              key: PageStorageKey('cuidado_${GuiaCuidados.temas[i].id}'),
                              leading: Icon(_icono(GuiaCuidados.temas[i].id),
                                  color: c.primary),
                              title: Text(GuiaCuidados.temas[i].titulo),
                              subtitle: Text(GuiaCuidados.temas[i].resumen),
                              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              expandedCrossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _Lista('Recomendado', GuiaCuidados.temas[i].hacer,
                                    Icons.check_circle_rounded, k.exito.contenido),
                                const SizedBox(height: 8),
                                _Lista('Evita', GuiaCuidados.temas[i].evitar,
                                    Icons.cancel_rounded, k.peligro.contenido),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () => compartir(
                                      GuiaCuidados.temas[i].textoParaCliente(negocio: negocio),
                                      'Cuidados: ${GuiaCuidados.temas[i].titulo}',
                                    ),
                                    icon: const Icon(Icons.share_rounded),
                                    label: const Text('Enviar este tema'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    key: const Key('cuidados_enviar_todo'),
                    texto: 'Enviar la guía completa',
                    icono: Icons.send_rounded,
                    onPressed: () => compartir(
                      GuiaCuidados.textoCompleto(negocio: negocio),
                      'Guía de cuidados',
                    ),
                  ),
                ],
              ),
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
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(titulo, style: t.titleSmall),
      const SizedBox(height: 6),
      for (final p in puntos)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(p)),
          ]),
        ),
    ]);
  }
}
