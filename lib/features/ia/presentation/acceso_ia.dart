import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/glass_card.dart';
import 'burbuja_vidrin.dart';
import 'vidrin_avatar.dart';

/// Tarjeta de Vidrín en Inicio: abrir su ventana o leer una hoja de medidas.
class AccesoIA extends StatelessWidget {
  const AccesoIA({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    return GlassCard(
      key: const Key('inicio_ia'),
      degradado: k.encabezado,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const VidrinAvatar(tamano: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Vidrín', style: t.titleMedium?.copyWith(color: sobre, fontWeight: FontWeight.w800)),
              Text('Tu ayudante con inteligencia artificial',
                  style: t.bodySmall?.copyWith(color: sobre.withValues(alpha: 0.9))),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        // Campo que abre el chat (se escribe ahí).
        Material(
          color: Colors.white.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => abrirVentanaVidrin(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Expanded(
                  child: Text('Pregúntale a Vidrín qué vidrio conviene o cuánto saldría…',
                      style: t.bodyMedium?.copyWith(color: sobre.withValues(alpha: 0.9))),
                ),
                Icon(Icons.send_rounded, color: sobre, size: 20),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('inicio_ia_hoja'),
            style: FilledButton.styleFrom(
              backgroundColor: k.accion.first,
              foregroundColor: k.sobreAccion,
            ),
            onPressed: () => context.push(Rutas.leerHojaIA),
            icon: const Icon(Icons.document_scanner_rounded),
            label: const Text('Leer hoja de medidas'),
          ),
        ),
      ]),
    );
  }
}
