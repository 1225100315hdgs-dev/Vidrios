import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../catalogo/presentation/muestra_vidrio.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../data/cliente_app_repositorio.dart';

/// Catálogo que ve el cliente: vidrios y accesorios activos con su precio de
/// referencia (con cargo e IVA). Desde aquí pide una cotización por WhatsApp.
class ClienteCatalogo extends ConsumerStatefulWidget {
  const ClienteCatalogo({super.key});

  @override
  ConsumerState<ClienteCatalogo> createState() => _ClienteCatalogoState();
}

class _ClienteCatalogoState extends ConsumerState<ClienteCatalogo> {
  String _buscar = '';

  bool _coincide(String texto) =>
      _buscar.isEmpty || Validadores.normalizar(texto).contains(Validadores.normalizar(_buscar));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final config = ref.watch(configuracionActualProvider);
    final materiales = ref.watch(materialesActivosProvider);
    final accesorios = ref.watch(accesoriosActivosProvider).value ?? const <Accesorio>[];

    void pedir(String producto) =>
        Contacto.whatsApp(config.telefono, mensaje: 'Hola, me interesa $producto. Mis medidas son: ');

    String publico(int precio) => Dinero.formatear(ClienteAppRepositorio.precioPublico(precio, config));

    return materiales.when(
      loading: () => const ListaEsqueleto(),
      error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
      data: (lista) {
        final vidrios = [
          for (final m in lista)
            if (_coincide('${m.etiqueta} ${m.categoria} ${m.tipoVidrio}')) m,
        ];
        final extras = [
          for (final a in accesorios)
            if (_coincide('${a.nombre} ${a.categoria}')) a,
        ];
        if (lista.isEmpty && accesorios.isEmpty) {
          return const EstadoVacio(
            icono: Icons.storefront_rounded,
            titulo: 'El catálogo aún está vacío',
            mensaje: 'La vidriería todavía no publica sus productos.',
          );
        }
        final ancho = MediaQuery.sizeOf(context).width;
        return CustomScrollView(
          key: const Key('cliente_catalogo'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              sliver: SliverList.list(
                children: [
                  BarraBusqueda(
                    pista: 'Buscar vidrio o accesorio',
                    onChanged: (v) => setState(() => _buscar = v.trim()),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Precios de referencia${config.aplicaIva ? ' con IVA' : ''}. Tu cotización final '
                    'depende de las medidas, la mano de obra y los accesorios.'
                    '${config.telefono.isEmpty ? '' : ' Toca un producto para pedir cotización.'}',
                    style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                  ),
                  if (vidrios.isEmpty && extras.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Text('Nada coincide con "$_buscar".', style: t.titleMedium),
                    ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: ancho >= 700 ? 3 : 2,
                  mainAxisSpacing: 22,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.72,
                ),
                itemCount: vidrios.length,
                itemBuilder: (context, i) {
                  final m = vidrios[i];
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: config.telefono.isEmpty ? null : () => pedir(m.etiqueta),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SizedBox.expand(child: MuestraVidrio(material: m, hero: false)),
                        ),
                        const SizedBox(height: 10),
                        Text(m.etiqueta, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(publico(m.precioCentavos), style: t.headlineSmall),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text('por ${m.unidad.etiqueta}', style: t.bodySmall),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (extras.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 34, 20, 0),
                sliver: SliverList.list(
                  children: [
                    const TituloSeccion('Accesorios'),
                    const SizedBox(height: 6),
                    for (final a in extras)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        onTap: config.telefono.isEmpty ? null : () => pedir(a.nombre),
                        leading: IconoAzulejo(Icons.hardware_rounded, pintura: Pintura.para(a.nombre), tamano: 48),
                        title: Text(a.nombre),
                        subtitle: Text(a.categoria),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(publico(a.precioCentavos), style: t.titleLarge),
                            Text('por ${a.unidad.etiqueta}', style: t.bodySmall),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: Espacios.finalDeLista(context, extra: 24))),
          ],
        );
      },
    );
  }
}
