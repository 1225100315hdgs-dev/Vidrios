import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/primary_button.dart';
import 'burbuja_vidrin.dart';
import 'vidrin_avatar.dart';

/// Vidrín al final de Inicio: preguntarle algo o leer una hoja de medidas.
class AccesoIA extends StatelessWidget {
  const AccesoIA({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Bloque(
      key: const Key('inicio_ia'),
      pintura: Pintura.jacaranda,
      radio: 32,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      child: Builder(
        builder: (context) {
          final c = Theme.of(context).colorScheme;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Pregúntale a Vidrín', style: t.headlineMedium?.copyWith(color: c.onSurface)),
                  ),
                  VidrinAvatar(tamano: 58, marco: c.onSurface),
                ],
              ),
              const SizedBox(height: 14),
              // Campo que abre el chat (se escribe ahí).
              Material(
                color: c.surfaceContainerHigh,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => abrirVentanaVidrin(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
                    child: Text(
                      'Qué vidrio conviene, cuánto saldría…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyLarge?.copyWith(color: c.onSurface),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                key: const Key('inicio_ia_hoja'),
                texto: 'Leer hoja de medidas',
                icono: Icons.document_scanner_rounded,
                onPressed: () => context.push(Rutas.leerHojaIA),
              ),
            ],
          );
        },
      ),
    );
  }
}
