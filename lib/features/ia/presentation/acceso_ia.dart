import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/hoja.dart';
import 'burbuja_vidrin.dart';
import 'vidrin_avatar.dart';

/// Vidrín al final de Inicio: preguntarle algo o leer una hoja de medidas.
class AccesoIA extends StatelessWidget {
  const AccesoIA({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Hoja(
      key: const Key('inicio_ia'),
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pregúntale a Vidrín', style: t.titleLarge),
                    Text(
                      'Qué vidrio conviene, cuánto saldría, cómo se instala',
                      style: t.bodySmall?.copyWith(color: k.tenue),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const VidrinAvatar(tamano: 58),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Campo que abre el chat (se escribe ahí).
              Expanded(
                child: Material(
                  color: k.suave,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => abrirVentanaVidrin(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Text(
                        'Escribe tu pregunta',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(color: k.tenue),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              BotonIcono(
                key: const Key('inicio_ia_hoja'),
                icono: Iconos.leerHoja,
                tooltip: 'Leer hoja de medidas',
                destacado: true,
                onPressed: () => context.push(Rutas.leerHojaIA),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
