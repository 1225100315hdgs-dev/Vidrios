import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/primary_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../domain/guia_cuidados.dart';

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
    final t = Theme.of(context).textTheme;
    final k = FachadaTheme.of(context);

    void compartir(String texto, String asunto) => SharePlus.instance.share(ShareParams(text: texto, subject: asunto));

    return Scaffold(
      appBar: AppBar(),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 0, 20, 24)),
              children: [
                Text('Guía de cuidados', style: t.displaySmall),
                const SizedBox(height: 8),
                Text(
                  'Mándala al cliente cuando entregues el trabajo: el vidrio dura '
                  'más y te recomienda por el buen servicio.',
                  style: t.bodyLarge,
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                  key: const Key('cuidados_enviar_todo'),
                  texto: 'Enviar la guía completa',
                  icono: Icons.send_rounded,
                  onPressed: () => compartir(GuiaCuidados.textoCompleto(negocio: negocio), 'Guía de cuidados'),
                ),
                const SizedBox(height: 22),
                for (final tema in GuiaCuidados.temas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Bloque(
                      padding: EdgeInsets.zero,
                      child: ExpansionTile(
                        key: PageStorageKey('cuidado_${tema.id}'),
                        shape: const Border(),
                        collapsedShape: const Border(),
                        leading: IconoAzulejo(_icono(tema.id), tamano: 48),
                        title: Text(tema.titulo, style: t.titleMedium),
                        subtitle: Text(tema.resumen),
                        tilePadding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                        childrenPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Lista('Recomendado', tema.hacer, Icons.check_circle_rounded, k.exito.contenido),
                          const SizedBox(height: 12),
                          _Lista('Evita', tema.evitar, Icons.cancel_rounded, k.peligro.contenido),
                          const SizedBox(height: 8),
                          SecondaryButton(
                            onPressed: () =>
                                compartir(tema.textoParaCliente(negocio: negocio), 'Cuidados: ${tema.titulo}'),
                            icono: Icons.share_rounded,
                            texto: 'Enviar este tema',
                          ),
                        ],
                      ),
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
        Text(titulo, style: t.titleLarge),
        const SizedBox(height: 8),
        for (final p in puntos)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icono, size: 18, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(p)),
              ],
            ),
          ),
      ],
    );
  }
}
