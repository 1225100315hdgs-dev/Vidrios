import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

    void pedir(String producto) => Contacto.whatsApp(config.telefono,
        mensaje: 'Hola, me interesa $producto. Mis medidas son: ');

    Widget fila(String nombre, String detalle, int precio, String unidad) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(nombre),
          subtitle: detalle.isEmpty ? null : Text(detalle, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Dinero.formatear(ClienteAppRepositorio.precioPublico(precio, config)),
                  style: t.titleSmall),
              Text('por $unidad', style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
            ],
          ),
          onTap: config.telefono.isEmpty ? null : () => pedir(nombre),
        );

    return materiales.when(
      loading: () => const ListaEsqueleto(),
      error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
      data: (lista) {
        final vidrios = [
          for (final m in lista)
            if (_coincide('${m.etiqueta} ${m.categoria} ${m.tipoVidrio}')) m
        ];
        final extras = [
          for (final a in accesorios)
            if (_coincide('${a.nombre} ${a.categoria}')) a
        ];
        if (lista.isEmpty && accesorios.isEmpty) {
          return const EstadoVacio(
            icono: Icons.storefront_rounded,
            titulo: 'El catálogo aún está vacío',
            mensaje: 'La vidriería todavía no publica sus productos.',
          );
        }
        return ListView(
          key: const Key('cliente_catalogo'),
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
          children: [
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Buscar vidrio o accesorio',
              ),
              onChanged: (v) => setState(() => _buscar = v.trim()),
            ),
            const SizedBox(height: 8),
            Text(
              'Precios de referencia${config.aplicaIva ? ' con IVA' : ''}. Tu cotización final '
              'depende de las medidas, la mano de obra y los accesorios.'
              '${config.telefono.isEmpty ? '' : ' Toca un producto para pedir cotización.'}',
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
            if (vidrios.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Vidrios y materiales', style: t.titleMedium),
              for (final m in vidrios)
                fila(m.etiqueta, m.descripcion.isNotEmpty ? m.descripcion : m.categoria,
                    m.precioCentavos, m.unidad.etiqueta),
            ],
            if (extras.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Accesorios', style: t.titleMedium),
              for (final a in extras) fila(a.nombre, a.categoria, a.precioCentavos, a.unidad.etiqueta),
            ],
            if (vidrios.isEmpty && extras.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text('Nada coincide con "$_buscar".', textAlign: TextAlign.center),
              ),
          ],
        );
      },
    );
  }
}
