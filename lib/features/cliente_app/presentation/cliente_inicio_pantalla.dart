import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/barra_inferior.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/moderno.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/estado_chip.dart';
import '../../puntos/domain/puntos.dart';
import '../../trabajo/presentation/linea_trabajo.dart';
import '../data/cliente_app_repositorio.dart';
import 'cliente_catalogo.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';
import '../../pagos/presentation/cobro_widgets.dart';

/// App del cliente: sus cotizaciones, el avance de sus trabajos y sus puntos.
class ClienteInicioPantalla extends ConsumerStatefulWidget {
  const ClienteInicioPantalla({super.key});

  @override
  ConsumerState<ClienteInicioPantalla> createState() => _ClienteInicioState();
}

class _ClienteInicioState extends ConsumerState<ClienteInicioPantalla> {
  int _pestana = 0;

  @override
  Widget build(BuildContext context) {
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final nombre = ref.watch(sesionActualProvider).nombre ?? '';
    final cotizaciones = ref.watch(misCotizacionesProvider);

    return Scaffold(
      key: const Key('cliente_inicio'),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(negocio.isEmpty ? 'Mi vidriería' : negocio),
        actions: [
          IconButton(
            key: const Key('cliente_cuenta'),
            tooltip: 'Mi cuenta',
            onPressed: () => context.push(Rutas.clienteCuenta),
            icon: const Icon(Icons.account_circle_rounded),
          ),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: BarraInferior(
        indice: _pestana,
        alElegir: (i) => setState(() => _pestana = i),
        destinos: const [
          DestinoBarra(Icons.request_quote_outlined, Icons.request_quote_rounded, 'Cotizaciones'),
          DestinoBarra(Icons.construction_outlined, Icons.construction_rounded, 'Mis trabajos'),
          DestinoBarra(Icons.storefront_outlined, Icons.storefront_rounded, 'Catálogo'),
          DestinoBarra(Icons.stars_outlined, Icons.stars_rounded, 'Puntos'),
        ],
      ),
      body: FondoCristal(
        child: SafeArea(
          child: cotizaciones.when(
            loading: () => const ListaEsqueleto(),
            error: (e, _) => EstadoVacio(
                icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
            // En tableta o computadora el contenido no se estira de orilla a orilla.
            data: (lista) => Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: IndexedStack(
              index: _pestana,
              children: [
                _Cotizaciones(lista: lista, nombre: nombre),
                _Trabajos(lista: ClienteAppRepositorio.trabajos(lista)),
                const ClienteCatalogo(),
                const _Puntos(),
              ],
            ),
            )),
          ),
        ),
      ),
    );
  }
}

class _Cotizaciones extends StatelessWidget {
  const _Cotizaciones({required this.lista, required this.nombre});
  final List<Presupuesto> lista;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    if (lista.isEmpty) {
      return const EstadoVacio(
        icono: Icons.request_quote_outlined,
        titulo: 'Aún no tienes cotizaciones',
        mensaje: 'Cuando la vidriería te prepare una, aparecerá aquí para que la '
            'revises y la aceptes.',
      );
    }
    final porResponder = lista.where(ClienteAppRepositorio.esperaRespuesta).length;
    return ListView(
      padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
      children: [
        EncabezadoHero(
          icono: Icons.waving_hand_rounded,
          titulo: nombre.isEmpty ? 'Hola' : 'Hola, ${nombre.split(' ').first}',
          subtitulo: porResponder == 0
              ? 'No tienes cotizaciones por responder.'
              : porResponder == 1
                  ? 'Tienes 1 cotización esperando tu respuesta.'
                  : 'Tienes $porResponder cotizaciones esperando tu respuesta.',
          datos: [
            DatoHero('${lista.length}', 'Cotizaciones', icono: Icons.request_quote_rounded),
            DatoHero('$porResponder', 'Por responder', icono: Icons.mark_email_unread_rounded),
            DatoHero('${lista.where((p) => p.estado == EstadoPresupuesto.aceptado).length}', 'Aceptadas',
                icono: Icons.task_alt_rounded),
          ],
        ),
        const SizedBox(height: 16),
        for (final (i, p) in lista.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              key: Key('cliente_cotizacion_$i'),
              onTap: () => context.push(Rutas.clienteCotizacion(p.id)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.folio, style: t.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      p.descripcion.isNotEmpty
                          ? p.descripcion
                          : '${p.elementos.length} '
                              '${p.elementos.length == 1 ? 'pieza' : 'piezas'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 2),
                    Text(Fechas.corta(p.fecha),
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(Dinero.formatear(p.totalCentavos), style: t.titleMedium),
                  const SizedBox(height: 6),
                  EstadoChip(p.estadoEfectivo()),
                  // El pago se refleja aquí en cuanto la vidriería lo confirma.
                  if (p.estado == EstadoPresupuesto.aceptado) _PagoDe(p.id),
                ]),
              ]),
            ),
          ),
      ],
    );
  }
}

class _PagoDe extends ConsumerWidget {
  const _PagoDe(this.id);
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aviso = ref.watch(misPagosProvider).value?.where((a) => a.presupuestoId == id).firstOrNull;
    final s = SituacionPago.de(aviso);
    if (s == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 6), child: EtiquetaPago(s));
  }
}

class _Trabajos extends StatelessWidget {
  const _Trabajos({required this.lista});
  final List<Presupuesto> lista;

  @override
  Widget build(BuildContext context) {
    if (lista.isEmpty) {
      return const EstadoVacio(
        icono: Icons.construction_rounded,
        titulo: 'Sin trabajos todavía',
        mensaje: 'Cuando aceptes una cotización verás aquí cómo va: corte, '
            'instalación y entrega.',
      );
    }
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
      children: [
        for (final p in lista) ...[
          InkWell(
            onTap: () => context.push(Rutas.clienteCotizacion(p.id)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('${p.folio} · ${Dinero.formatear(p.totalCentavos)}',
                  style: t.titleSmall),
            ),
          ),
          SeguimientoTrabajo(presupuesto: p, soloLectura: true),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _Puntos extends ConsumerWidget {
  const _Puntos();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return ref.watch(misPuntosProvider).when(
          loading: () => const ListaEsqueleto(),
          error: (e, _) =>
              EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
          data: (movs) {
            final saldo = ProgramaPuntos.saldo(movs);
            return ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
              children: [
                GlassCard(
                  key: const Key('cliente_saldo_puntos'),
                  child: Column(children: [
                    Text('Tus puntos', style: t.titleMedium),
                    const SizedBox(height: 6),
                    Text('$saldo', style: t.displaySmall),
                    Text(
                      'Valen ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} '
                      'en tu próxima compra',
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ganas 1 punto por cada '
                      '${Dinero.formatear(ProgramaPuntos.centavosPorPunto)} de compra y '
                      '${ProgramaPuntos.puntosRecomendacion} por cada persona que recomiendes. '
                      'Canjéalos desde ${ProgramaPuntos.minimoCanje} puntos.',
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                NivelClienteTarjeta(
                    ganados: movs.where((m) => m.puntos > 0).fold(0, (a, m) => a + m.puntos)),
                const SizedBox(height: 16),
                if (movs.isEmpty)
                  Text('Todavía no tienes movimientos.',
                      textAlign: TextAlign.center,
                      style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant))
                else
                  for (final m in movs)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(m.puntos >= 0
                          ? Icons.add_circle_outline_rounded
                          : Icons.remove_circle_outline_rounded),
                      title: Text(m.descripcion.isEmpty ? m.tipo.etiqueta : m.descripcion),
                      subtitle: Text(Fechas.corta(m.fecha)),
                      trailing: Text(m.puntos >= 0 ? '+${m.puntos}' : '${m.puntos}',
                          style: t.titleMedium),
                    ),
              ],
            );
          },
        );
  }
}
