import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/hoja.dart';
import '../../catalogo/domain/tipo_vidrio.dart';
import '../../catalogo/presentation/muestra_vidrio.dart';
import '../../../core/widgets/encabezado.dart';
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
    final k = Showroom.of(context);
    final config = ref.watch(configuracionActualProvider);
    final materiales = ref.watch(materialesActivosProvider);
    final accesorios = ref.watch(accesoriosActivosProvider).value ?? const <Accesorio>[];

    void pedir(String producto) {
      if (config.telefono.isEmpty) {
        Avisos.snack(context, 'La vidriería todavía no pone su WhatsApp. Pregúntale en persona.', error: true);
        return;
      }
      Avisos.abrir(
        context,
        Contacto.whatsApp(config.telefono, mensaje: 'Hola, me interesa $producto. Mis medidas son: '),
      );
    }

    String publico(int precio) => Dinero.formatear(ClienteAppRepositorio.precioPublico(precio, config));

    return materiales.when(
      loading: () => const ListaEsqueleto(),
      error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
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
            icono: Iconos.negocio,
            titulo: 'El catálogo aún está vacío',
            mensaje: 'La vidriería todavía no publica sus productos.',
          );
        }
        final ancho = MediaQuery.sizeOf(context).width;
        return CustomScrollView(
          key: const Key('cliente_catalogo'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppTheme.margen, 4, AppTheme.margen, 16),
              sliver: SliverList.list(
                children: [
                  BarraBusqueda(
                    pista: 'Buscar vidrio o accesorio',
                    onChanged: (v) => setState(() => _buscar = v.trim()),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'Precios de referencia${config.aplicaIva ? ' con IVA' : ''}. Tu cotización final '
                      'depende de las medidas, la mano de obra y los accesorios.'
                      '${config.telefono.isEmpty ? '' : ' Toca un producto para pedir cotización.'}',
                      style: t.bodySmall?.copyWith(color: k.tenue),
                    ),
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
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.margen),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: ancho >= 700 ? 3 : 2,
                  mainAxisSpacing: AppTheme.hueco,
                  crossAxisSpacing: AppTheme.hueco,
                  childAspectRatio: 0.74 / (1 + (Espacios.escala(context) - 1) * 0.5),
                ),
                itemCount: vidrios.length,
                itemBuilder: (context, i) {
                  final m = vidrios[i];
                  return Hoja(
                    padding: EdgeInsets.zero,
                    onTap: config.telefono.isEmpty ? null : () => pedir(m.etiqueta),
                    child: HojaProducto(
                      material: m,
                      nombre: m.etiqueta,
                      detalle: TipoVisual.de(m).etiqueta,
                      precio: publico(m.precioCentavos),
                      unidad: m.unidad.etiqueta,
                      hero: false,
                    ),
                  );
                },
              ),
            ),
            if (extras.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppTheme.margen, 28, AppTheme.margen, 0),
                sliver: SliverList.list(
                  children: [
                    const TituloSeccion('Accesorios'),
                    const SizedBox(height: 10),
                    HojaFilas(
                      sangria: 84,
                      hijos: [
                        for (final a in extras)
                          ListTile(
                            contentPadding: const EdgeInsets.fromLTRB(12, 2, 16, 2),
                            horizontalTitleGap: 12,
                            onTap: config.telefono.isEmpty ? null : () => pedir(a.nombre),
                            leading: MuestraAccesorio(a),
                            title: Text(a.nombre),
                            subtitle: Text(a.categoria),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(publico(a.precioCentavos), style: t.titleMedium),
                                Text('por ${a.unidad.etiqueta}', style: t.bodySmall?.copyWith(color: k.tenue)),
                              ],
                            ),
                          ),
                      ],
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
