import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/barra_inferior.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/sala.dart';
import '../../../core/widgets/velo_estado.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';
import '../../pagos/presentation/cobro_widgets.dart';
import '../../pagos/presentation/escucha_pagos.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/tarjeta_cotizacion.dart';
import '../../puntos/domain/puntos.dart';
import '../../trabajo/presentation/linea_trabajo.dart';
import '../data/cliente_app_repositorio.dart';
import 'cliente_catalogo.dart';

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

    return PopScope(
      // «Atrás» en otra pestaña regresa a Cotizaciones; ahí, sale de la app.
      canPop: _pestana == 0,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) setState(() => _pestana = 0);
      },
      child: EscuchaPagos(child: _contenido(negocio, nombre, cotizaciones)),
    );
  }

  Widget _contenido(String negocio, String nombre, AsyncValue<List<Presupuesto>> cotizaciones) {
    return Scaffold(
      key: const Key('cliente_inicio'),
      // En Cotizaciones la sala llega hasta arriba; en las demás pestañas va el
      // nombre de la vidriería.
      appBar: _pestana == 0
          ? null
          : AppBar(
              titleSpacing: 24,
              title: Text(negocio.isEmpty ? 'Mi vidriería' : negocio),
              actions: const [_MiCuenta(), SizedBox(width: 12)],
            ),
      extendBody: true,
      bottomNavigationBar: BarraInferior(
        indice: _pestana,
        alElegir: (i) => setState(() => _pestana = i),
        destinos: const [
          DestinoBarra(Iconos.cotizacion, 'Cotizaciones'),
          DestinoBarra(Iconos.obra, 'Mis trabajos'),
          DestinoBarra(Iconos.negocio, 'Catálogo'),
          DestinoBarra(Iconos.estrella, 'Puntos'),
        ],
      ),
      body: FondoApp(
        child: cotizaciones.when(
          loading: () => const SafeArea(child: ListaEsqueleto()),
          error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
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
  Widget build(BuildContext context) => BotonIcono(
    key: const Key('cliente_cuenta'),
    icono: Iconos.cuenta,
    tooltip: 'Mi cuenta',
    onPressed: () => context.push(Rutas.clienteCuenta),
  );
}

/// Sus cotizaciones. Arriba, la sala con piezas de vidrio; las que esperan su
/// respuesta van primero.
class _Cotizaciones extends ConsumerWidget {
  const _Cotizaciones({required this.lista, required this.nombre, required this.negocio});
  final List<Presupuesto> lista;
  final String nombre;
  final String negocio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final porResponder = lista.where(ClienteAppRepositorio.esperaRespuesta).toList();
    final otras = lista.where((p) => !ClienteAppRepositorio.esperaRespuesta(p)).toList();
    // El pago se refleja aquí en cuanto la vidriería lo confirma.
    final pagos = ref.watch(misPagosProvider).value ?? const <AvisoPago>[];

    Widget tarjeta(Presupuesto p) => Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.hueco),
      child: TarjetaCotizacion(
        p,
        key: Key('cliente_cotizacion_${lista.indexOf(p)}'),
        volar: true,
        titulo: PiezasCotizacion.resumen(p),
        detalle: '${p.folio}, ${Fechas.cercana(p.fecha).toLowerCase()}',
        nota: switch (p.estado == EstadoPresupuesto.aceptado
            ? SituacionPago.de(pagos.where((a) => a.presupuestoId == p.id).firstOrNull)
            : null) {
          final SituacionPago s => EtiquetaPago(s),
          null => null,
        },
        onTap: () => context.push(Rutas.clienteCotizacion(p.id)),
      ),
    );

    return VeloEstado(
      desde: 200,
      child: ListView(
        padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 24)),
        children: [
          _Saludo(
            nombre: nombre,
            negocio: negocio,
            mensaje: lista.isEmpty
                ? 'Aquí van a aparecer tus cotizaciones.'
                : porResponder.isEmpty
                ? 'No tienes cotizaciones por responder.'
                : porResponder.length == 1
                ? 'Tienes 1 cotización esperando tu respuesta.'
                : 'Tienes ${porResponder.length} cotizaciones esperando tu respuesta.',
          ),
          if (lista.isEmpty)
            const EstadoVacio(
              icono: Iconos.cotizacion,
              titulo: 'Aún no tienes cotizaciones',
              mensaje:
                  'Cuando la vidriería te prepare una, aparecerá aquí para que la '
                  'revises y la aceptes.',
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.margen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (porResponder.isNotEmpty) ...[
                    const TituloSeccion('Por responder'),
                    const SizedBox(height: 10),
                    for (final p in porResponder) tarjeta(p),
                    const SizedBox(height: 14),
                  ],
                  if (otras.isNotEmpty) ...[
                    TituloSeccion(porResponder.isEmpty ? 'Tus cotizaciones' : 'Las demás'),
                    const SizedBox(height: 10),
                    for (final p in otras) tarjeta(p),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Lo de arriba: el saludo, si algo espera su respuesta y la sala de la
/// vidriería.
class _Saludo extends StatelessWidget {
  const _Saludo({required this.nombre, required this.negocio, required this.mensaje});
  final String nombre;
  final String negocio;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return SalaVidrio(
      arriba: MediaQuery.paddingOf(context).top + 8,
      espacio: 92,
      encima: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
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
                    style: t.bodyMedium?.copyWith(color: k.tenue),
                  ),
                ),
                const _MiCuenta(),
              ],
            ),
            Text(
              nombre.isEmpty ? 'Hola' : 'Hola, ${nombre.split(' ').first}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.headlineLarge,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12, top: 2),
              child: Text(mensaje, style: t.bodyMedium?.copyWith(color: k.tenue)),
            ),
          ],
        ),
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
        icono: Iconos.obra,
        titulo: 'Sin trabajos todavía',
        mensaje:
            'Cuando aceptes una cotización verás aquí cómo va: corte, '
            'instalación y entrega.',
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(AppTheme.margen, 4, AppTheme.margen, Espacios.finalDeLista(context, extra: 24)),
      children: [
        for (final p in lista) ...[
          TarjetaCotizacion(
            p,
            titulo: PiezasCotizacion.resumen(p),
            detalle: '${p.folio}, ${Fechas.cercana(p.fecha).toLowerCase()}',
            onTap: () => context.push(Rutas.clienteCotizacion(p.id)),
          ),
          const SizedBox(height: 18),
          SeguimientoTrabajo(presupuesto: p, soloLectura: true),
          const SizedBox(height: 32),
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
    final k = Showroom.of(context);
    return ref
        .watch(misPuntosProvider)
        .when(
          loading: () => const ListaEsqueleto(),
          error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
          data: (movs) {
            final saldo = ProgramaPuntos.saldo(movs);
            return ListView(
              padding: EdgeInsets.fromLTRB(
                AppTheme.margen,
                4,
                AppTheme.margen,
                Espacios.finalDeLista(context, extra: 24),
              ),
              children: [
                Padding(
                  key: const Key('cliente_saldo_puntos'),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Tus puntos', style: t.bodyMedium?.copyWith(color: k.tenue)),
                      Text('$saldo', style: t.displayLarge),
                      Text(
                        'Valen ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} en tu próxima compra',
                        style: t.titleSmall,
                      ),
                      const SizedBox(height: 14),
                      Avance(valor: saldo / ProgramaPuntos.minimoCanje, alto: 6),
                      const SizedBox(height: 9),
                      Text(
                        saldo >= ProgramaPuntos.minimoCanje
                            ? 'Ya los puedes canjear'
                            : 'Te faltan ${ProgramaPuntos.minimoCanje - saldo} para canjear',
                        style: t.bodyMedium?.copyWith(color: k.tenue),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                NivelClienteTarjeta(ganados: movs.where((m) => m.puntos > 0).fold(0, (a, m) => a + m.puntos)),
                const SizedBox(height: 28),
                Seccion(
                  titulo: 'Movimientos',
                  child: HojaFilas(
                    hijos: [
                      if (movs.isEmpty) const ListTile(title: Text('Todavía no tienes movimientos.')),
                      for (final m in movs)
                        ListTile(
                          leading: Icon(m.puntos >= 0 ? Iconos.mas : Iconos.regalo),
                          title: Text(m.descripcion.isEmpty ? m.tipo.etiqueta : m.descripcion),
                          subtitle: Text(Fechas.corta(m.fecha)),
                          trailing: Text(m.puntos >= 0 ? '+${m.puntos}' : '${m.puntos}', style: t.titleMedium),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Ganas 1 punto por cada '
                    '${Dinero.formatear(ProgramaPuntos.centavosPorPunto)} de compra y '
                    '${ProgramaPuntos.puntosRecomendacion} por cada persona que recomiendes. '
                    'Canjéalos desde ${ProgramaPuntos.minimoCanje} puntos.',
                    style: t.bodySmall?.copyWith(color: k.tenue),
                  ),
                ),
              ],
            );
          },
        );
  }
}
