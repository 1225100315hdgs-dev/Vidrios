import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../presupuestos/presentation/casa_cotizacion.dart';
import '../../../core/widgets/fachada.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/cerro.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/barra_inferior.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/velo_estado.dart';
import '../../../core/widgets/bloque.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../presupuestos/domain/presupuesto.dart';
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
      // En Cotizaciones el cielo llega hasta arriba; en las demás pestañas va
      // el nombre de la vidriería.
      appBar: _pestana == 0
          ? null
          : AppBar(
              title: Text(negocio.isEmpty ? 'Mi vidriería' : negocio),
              actions: const [_MiCuenta(), SizedBox(width: 8)],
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
      body: FondoApp(
        child: cotizaciones.when(
          loading: () => const SafeArea(child: ListaEsqueleto()),
          error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
          // En tableta o computadora el contenido no se estira de orilla a orilla.
          data: (lista) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: IndexedStack(
                index: _pestana,
                children: [
                  _Cotizaciones(lista: lista, nombre: nombre, negocio: negocio),
                  _Trabajos(lista: ClienteAppRepositorio.trabajos(lista)),
                  const ClienteCatalogo(),
                  const _Puntos(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiCuenta extends StatelessWidget {
  const _MiCuenta();

  @override
  Widget build(BuildContext context) => IconButton(
    key: const Key('cliente_cuenta'),
    tooltip: 'Mi cuenta',
    onPressed: () => context.push(Rutas.clienteCuenta),
    icon: const Icon(Icons.account_circle_rounded, size: 28),
  );
}

/// Sus cotizaciones como las casas de una calle, bajo el cerro. Cada una que
/// acepta le prende la luz a más ventanas.
class _Cotizaciones extends ConsumerWidget {
  const _Cotizaciones({required this.lista, required this.nombre, required this.negocio});
  final List<Presupuesto> lista;
  final String nombre;
  final String negocio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final k = FachadaTheme.of(context);
    final b = Theme.of(context).brightness;
    final porResponder = lista.where(ClienteAppRepositorio.esperaRespuesta).length;
    final aceptadas = lista.where((p) => p.estado == EstadoPresupuesto.aceptado).length;
    // El pago se refleja aquí en cuanto la vidriería lo confirma.
    final pagos = ref.watch(misPagosProvider).value ?? const <AvisoPago>[];
    final arriba = MediaQuery.paddingOf(context).top;
    return VeloEstado(
      desde: 300,
      child: ListView(
        padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 24)),
        children: [
          ColoredBox(
            color: k.cielo,
            child: SizedBox(
              height: arriba + 330,
              // El cerro sigue por detrás de las esquinas de la primera casa.
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: lista.isEmpty ? 0 : -CasaEnCalle.radio,
                    child: Cerro(
                      progreso: lista.isEmpty ? 0.25 : 0.25 + 0.75 * aceptadas / lista.length,
                      semilla: nombre.codeUnits.fold(7, (a, c) => (a * 31 + c) & 0xFFFF),
                      alto: 188,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, arriba + 8, 8, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                negocio.isEmpty ? 'Mi vidriería' : negocio,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleSmall?.copyWith(color: k.sobreCielo),
                              ),
                            ),
                            const _MiCuenta(),
                          ],
                        ),
                        Text(
                          nombre.isEmpty ? 'Hola' : 'Hola, ${nombre.split(' ').first}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.displayMedium?.copyWith(color: k.sobreCielo),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(right: 20),
                          child: Text(
                            lista.isEmpty
                                ? 'Aquí van a aparecer tus cotizaciones.'
                                : porResponder == 0
                                ? 'No tienes cotizaciones por responder.'
                                : porResponder == 1
                                ? 'Tienes 1 cotización esperando tu respuesta.'
                                : 'Tienes $porResponder cotizaciones esperando tu respuesta.',
                            style: t.titleMedium?.copyWith(color: k.sobreCielo, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (lista.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: EstadoVacio(
                icono: Icons.request_quote_rounded,
                titulo: 'Aún no tienes cotizaciones',
                mensaje:
                    'Cuando la vidriería te prepare una, aparecerá aquí para que la '
                    'revises y la aceptes.',
              ),
            ),
          for (final (i, p) in lista.indexed)
            CasaEnCalle(
              p,
              key: Key('cliente_cotizacion_$i'),
              // Todas son de la misma persona: cada trabajo lleva su pintura.
              pintura: CasaCotizacion.deFolio(p),
              soloTitulo: true,
              titulo: Dinero.formatear(p.totalCentavos),
              detras: i == 0 ? null : CasaCotizacion.deFolio(lista[i - 1]).zoclo(b),
              ultima: i == lista.length - 1,
              nota: switch (p.estado == EstadoPresupuesto.aceptado
                  ? SituacionPago.de(pagos.where((a) => a.presupuestoId == p.id).firstOrNull)
                  : null) {
                final SituacionPago s => EtiquetaPago(s),
                null => null,
              },
              onTap: () => context.push(Rutas.clienteCotizacion(p.id)),
            ),
        ],
      ),
    );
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
        mensaje:
            'Cuando aceptes una cotización verás aquí cómo va: corte, '
            'instalación y entrega.',
      );
    }
    return ListView(
      padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 24)),
      children: [
        for (final p in lista) ...[
          CasaEnCalle(
            p,
            pintura: CasaCotizacion.deFolio(p),
            soloTitulo: true,
            titulo: Dinero.formatear(p.totalCentavos),
            ultima: true,
            onTap: () => context.push(Rutas.clienteCotizacion(p.id)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            child: SeguimientoTrabajo(presupuesto: p, soloLectura: true),
          ),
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
    final b = Theme.of(context).brightness;
    const pintura = Pintura.cempasuchil;
    return ref
        .watch(misPuntosProvider)
        .when(
          loading: () => const ListaEsqueleto(),
          error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
          data: (movs) {
            final saldo = ProgramaPuntos.saldo(movs);
            return ListView(
              padding: EdgeInsets.fromLTRB(20, 4, 20, Espacios.finalDeLista(context, extra: 24)),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(34),
                  child: Column(
                    key: const Key('cliente_saldo_puntos'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        color: pintura.muro(b),
                        padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tus puntos', style: t.titleMedium?.copyWith(color: pintura.tinta(b))),
                            Text('$saldo', style: AppTheme.rotulo(92).copyWith(color: pintura.tinta(b))),
                            Text(
                              'Valen ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} en tu próxima compra',
                              style: t.titleSmall?.copyWith(color: pintura.tinta(b)),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        color: pintura.zoclo(b),
                        padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                        child: SobreMuro(
                          fondo: pintura.zoclo(b),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              HileraVentanas(valor: saldo / ProgramaPuntos.minimoCanje, alto: 22, ventanas: 10),
                              const SizedBox(height: 8),
                              Text(
                                saldo >= ProgramaPuntos.minimoCanje
                                    ? 'Ya los puedes canjear'
                                    : 'Te faltan ${ProgramaPuntos.minimoCanje - saldo} para canjear',
                                style: t.labelLarge?.copyWith(color: pintura.tintaZoclo(b)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Ganas 1 punto por cada '
                  '${Dinero.formatear(ProgramaPuntos.centavosPorPunto)} de compra y '
                  '${ProgramaPuntos.puntosRecomendacion} por cada persona que recomiendes. '
                  'Canjéalos desde ${ProgramaPuntos.minimoCanje} puntos.',
                  style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                NivelClienteTarjeta(ganados: movs.where((m) => m.puntos > 0).fold(0, (a, m) => a + m.puntos)),
                const SizedBox(height: 30),
                Seccion(
                  titulo: 'Movimientos',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (movs.isEmpty) const Text('Todavía no tienes movimientos.'),
                      for (final m in movs)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: IconoAzulejo(
                            m.puntos >= 0 ? Icons.add_rounded : Icons.redeem_rounded,
                            pintura: pintura,
                          ),
                          title: Text(m.descripcion.isEmpty ? m.tipo.etiqueta : m.descripcion),
                          subtitle: Text(Fechas.corta(m.fecha)),
                          trailing: Text(m.puntos >= 0 ? '+${m.puntos}' : '${m.puntos}', style: t.headlineSmall),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
  }
}
