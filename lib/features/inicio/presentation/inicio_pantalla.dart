import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/demo/modo_demo.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/velo_estado.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../ia/presentation/acceso_ia.dart';
import '../../metas/data/metas_provider.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../metas/presentation/premios_widgets.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/domain/venta.dart';
import '../../presupuestos/presentation/tarjeta_cotizacion.dart';
import 'avisos_vidrin_tarjeta.dart';
import 'escena_inicio.dart';
import 'grafica_ventas.dart';
import 'tablero_hoy.dart';

/// Indicadores del periodo (función pura, probada).
class ResumenDashboard {
  const ResumenDashboard({
    required this.total,
    required this.pendientes,
    required this.aceptados,
    required this.rechazados,
    required this.enviadosOMas,
    required this.ventasCentavos,
    required this.ticketPromedioCentavos,
    required this.porVencer,
  });

  final int total;
  final int pendientes;
  final int aceptados;
  final int rechazados;

  /// Presupuestos que llegaron al cliente (enviado, aceptado o rechazado).
  final int enviadosOMas;
  final int ventasCentavos;
  final int ticketPromedioCentavos;
  final List<Presupuesto> porVencer;

  /// Aceptados / enviados.
  double get conversionPct => enviadosOMas == 0 ? 0 : aceptados * 100 / enviadosOMas;

  factory ResumenDashboard.calcular(List<Presupuesto> todos, List<Venta> ventas, DateTime ahora) {
    final inicioMes = DateTime(ahora.year, ahora.month);
    final delMes = todos.where((p) => !p.fecha.isBefore(inicioMes)).toList();
    int cuenta(EstadoPresupuesto e) => delMes.where((p) => p.estadoEfectivo(ahora) == e).length;
    final aceptados = cuenta(EstadoPresupuesto.aceptado);
    final rechazados = cuenta(EstadoPresupuesto.rechazado);
    final enviados = cuenta(EstadoPresupuesto.enviado);
    final vigentes = ventas.where((v) => v.vigente && !v.fecha.isBefore(inicioMes));
    final totalVentas = vigentes.fold<int>(0, (s, v) => s + v.totalCentavos);
    final limite = ahora.add(const Duration(days: 3));
    return ResumenDashboard(
      total: delMes.length,
      pendientes: cuenta(EstadoPresupuesto.pendiente) + enviados,
      aceptados: aceptados,
      rechazados: rechazados,
      enviadosOMas: enviados + aceptados + rechazados,
      ventasCentavos: totalVentas,
      ticketPromedioCentavos: vigentes.isEmpty ? 0 : (totalVentas / vigentes.length).round(),
      porVencer: todos
          .where((p) => p.estadoEfectivo(ahora) == EstadoPresupuesto.enviado && !p.vigenteHasta.isAfter(limite))
          .toList(),
    );
  }
}

/// Ventas vigentes por mes para la gráfica (función pura, probada).
class VentasMensuales {
  VentasMensuales._();

  /// Últimos [meses] meses, del más antiguo al actual (incluye meses en 0).
  static List<({DateTime mes, int centavos})> calcular(List<Venta> ventas, DateTime ahora, {int meses = 6}) {
    final lista = [for (var i = meses - 1; i >= 0; i--) DateTime(ahora.year, ahora.month - i)];
    final totales = {for (final m in lista) m: 0};
    for (final v in ventas.where((v) => v.vigente)) {
      final m = DateTime(v.fecha.year, v.fecha.month);
      if (totales.containsKey(m)) totales[m] = totales[m]! + v.totalCentavos;
    }
    return [for (final m in lista) (mes: m, centavos: totales[m]!)];
  }
}

/// Inicio, ordenado de lo urgente a lo informativo: la escena con lo vendido
/// y el muelle de accesos, lo que está por atender, el día de hoy, tu mes y
/// las últimas cotizaciones.
class InicioPantalla extends ConsumerStatefulWidget {
  const InicioPantalla({super.key});

  @override
  ConsumerState<InicioPantalla> createState() => _InicioState();
}

class _InicioState extends ConsumerState<InicioPantalla> {
  @override
  void initState() {
    super.initState();
    // Si hay cotizaciones guardadas sin conexión, asigna su folio definitivo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(presupuestosRepositorioProvider)
          .asignarFoliosPendientes(ref.read(configuracionActualProvider))
          .catchError((Object _) => 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionActualProvider);
    final presupuestos = ref.watch(presupuestosProvider);
    final ventas = ref.watch(ventasProvider).value ?? const <Venta>[];
    final ahora = DateTime.now();
    final primerNombre = (sesion.nombre ?? '').split(' ').first;
    final hayPagos = (ref.watch(pagosPorRevisarProvider).value ?? const []).isNotEmpty;
    final hayPremio = sesion.esAdmin && ref.watch(resumenPremiosProvider).porAbrir.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: presupuestos.when(
        loading: () => const SafeArea(child: ListaEsqueleto()),
        error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
        data: (todos) {
          final r = ResumenDashboard.calcular(todos, ventas, ahora);
          final serie = VentasMensuales.calcular(ventas, ahora);
          final recientes = todos.take(3).toList();
          Widget margen(Widget w, {double abajo = 30}) =>
              Padding(padding: EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, abajo), child: w);
          return VeloEstado(
            // Al bajar, la hora se queda sobre el color de la página.
            desde: 40,
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(presupuestosProvider),
              child: ListView(
                padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 20)),
                children: [
                  EscenaInicio(
                    nombre: primerNombre,
                    vendidoCentavos: r.ventasCentavos,
                    acciones: [
                      Accion(icono: Iconos.leerHoja, texto: 'Leer hoja', onTap: () => context.push(Rutas.leerHojaIA)),
                      Accion(icono: Iconos.microfono, texto: 'Dictar', onTap: () => context.push(Rutas.cotizarVoz)),
                      Accion(icono: Iconos.agenda, texto: 'Agenda', onTap: () => context.push(Rutas.agenda)),
                      Accion(icono: Iconos.regla, texto: 'Medir', onTap: () => context.push(Rutas.medirFoto)),
                      Accion(
                        key: const Key('inicio_mas'),
                        icono: Iconos.mosaico,
                        texto: 'Más',
                        onTap: () => _masAccesos(context, admin: sesion.esAdmin),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (ref.watch(modoDemoProvider)) margen(const _AvisoDemo(), abajo: 24),
                  // 1. Lo que espera una respuesta tuya (solo si hay algo).
                  if (hayPagos || hayPremio || r.porVencer.isNotEmpty) ...[
                    margen(const TituloSeccion('Por atender'), abajo: 10),
                    margen(const PagosPorRevisar(conTitulo: false), abajo: 0),
                    for (final p in r.porVencer) margen(_PorVencer(p), abajo: AppTheme.hueco),
                    if (hayPremio) margen(const PremioPendienteTarjeta(), abajo: 0),
                    const SizedBox(height: 18),
                  ],
                  margen(const AvisosVidrinTarjeta()),
                  // 2. Hoy: visitas y trabajos del día.
                  margen(const TableroHoy()),
                  // 3. Tu mes: meta, números y ventas, todo junto.
                  margen(const TituloSeccion('Tu mes'), abajo: 10),
                  if (sesion.esAdmin) margen(const MetaTarjeta(), abajo: AppTheme.hueco),
                  margen(_NumerosMes(r), abajo: AppTheme.hueco),
                  margen(
                    Hoja(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                      child: SizedBox(
                        height: 236,
                        child: GraficaVentas(
                          serie: [
                            for (final m in serie)
                              (
                                etiqueta: toBeginningOfSentenceCase(
                                  DateFormat('MMM', 'es_MX').format(m.mes).replaceAll('.', ''),
                                ),
                                centavos: m.centavos,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 4. Lo último que cotizaste.
                  margen(
                    TituloSeccion(
                      'Recientes',
                      accion: TextButton(
                        onPressed: () => context.go(Rutas.presupuestos),
                        child: const Text('Ver todas'),
                      ),
                    ),
                    abajo: 6,
                  ),
                  if (recientes.isEmpty)
                    margen(const Text('Aún no tienes cotizaciones. Toca el botón + para hacer la primera.'))
                  else
                    margen(
                      Column(
                        children: TarjetaCotizacion.lista(
                          recientes,
                          alTocar: (p) => context.push(Rutas.presupuesto(p.id)),
                        ),
                      ),
                    ),
                  margen(const AccesoIA(), abajo: 0),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Lo demás de la app, en una hoja que sube desde abajo.
  Future<void> _masAccesos(BuildContext context, {required bool admin}) {
    final router = GoRouter.of(context);
    return showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        void ir(String ruta, {bool pestana = false}) {
          Navigator.pop(ctx);
          pestana ? router.go(ruta) : router.push(ruta);
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 20),
            child: PanelAcciones(
              columnas: MediaQuery.sizeOf(ctx).width > 600 ? 5 : 3,
              hijos: [
                Accion(icono: Iconos.clientes, texto: 'Clientes', onTap: () => ir(Rutas.clientes, pestana: true)),
                Accion(icono: Iconos.camion, texto: 'Trabajos', onTap: () => ir(Rutas.trabajos)),
                Accion(icono: Iconos.cartera, texto: 'Cobros', onTap: () => ir(Rutas.cobros)),
                Accion(icono: Iconos.ver, texto: 'Simulador', onTap: () => ir(Rutas.simulador)),
                Accion(icono: Iconos.paquete, texto: 'Inventario', onTap: () => ir(Rutas.inventario)),
                Accion(icono: Iconos.galeria, texto: 'Galería', onTap: () => ir(Rutas.galeria)),
                Accion(icono: Iconos.mensajesRapidos, texto: 'Mensajes', onTap: () => ir(Rutas.mensajes)),
                Accion(icono: Iconos.herramienta, texto: 'Herramientas', onTap: () => ir(Rutas.herramientas)),
                if (admin) Accion(icono: Iconos.reportes, texto: 'Reportes', onTap: () => ir(Rutas.reportes)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AvisoDemo extends StatelessWidget {
  const _AvisoDemo();

  @override
  Widget build(BuildContext context) => Nota(
    'Modo demostración: nada se guarda en Firebase y los datos '
    'se borran al cerrar la app. Sal desde Ajustes > Cerrar sesión.',
    tono: Showroom.of(context).advertencia,
    icono: Iconos.prueba,
  );
}

/// Cotización enviada que vence en los próximos 3 días.
class _PorVencer extends StatelessWidget {
  const _PorVencer(this.p);
  final Presupuesto p;

  @override
  Widget build(BuildContext context) => TarjetaPendiente(
    titulo: p.clienteNombre.trim().isEmpty ? p.folio : p.clienteNombre,
    detalle: 'Vence ${Fechas.cercana(p.vigenteHasta).toLowerCase()}, ${Dinero.formatear(p.totalCentavos)}',
    canto: Showroom.of(context).info.canto,
    avance: 0.8,
    onTap: () => context.push(Rutas.presupuesto(p.id)),
    boton: BotonIcono(
      tooltip: 'Recordar por WhatsApp',
      icono: Iconos.mensaje,
      onPressed: () => Avisos.abrir(
        context,
        Contacto.whatsApp(
          p.clienteTelefono,
          mensaje:
              'Hola ${p.clienteNombre}, le recordamos '
              'que la cotización ${p.folio} por '
              '${Dinero.formatear(p.totalCentavos)} vence el '
              '${Fechas.corta(p.vigenteHasta)}.',
        ),
      ),
    ),
  );
}

/// Los números del mes en una hoja: cuántas cotizaciones, cuántas aprobadas y
/// el ticket promedio.
class _NumerosMes extends StatelessWidget {
  const _NumerosMes(this.r);
  final ResumenDashboard r;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    Widget numero({
      required Key llave,
      required int valor,
      required String titulo,
      required String detalle,
      required String ruta,
      String Function(num v)? formato,
    }) => Expanded(
      child: InkWell(
        key: llave,
        onTap: () => context.go(ruta),
        child: _Numero(valor: valor, formato: formato, titulo: titulo, detalle: detalle),
      ),
    );
    return Hoja(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            numero(
              llave: const Key('inicio_cotizaciones_mes'),
              valor: r.total,
              titulo: r.total == 1 ? 'Cotización' : 'Cotizaciones',
              detalle: r.pendientes == 1 ? '1 por responder' : '${r.pendientes} por responder',
              ruta: Rutas.presupuestos,
            ),
            VerticalDivider(width: 1, indent: 18, endIndent: 18, color: k.linea),
            numero(
              llave: const Key('inicio_vendido'),
              valor: r.aceptados,
              titulo: r.aceptados == 1 ? 'Aprobada' : 'Aprobadas',
              detalle: 'Cierre ${r.conversionPct.round()} %',
              ruta: Rutas.presupuestos,
            ),
            VerticalDivider(width: 1, indent: 18, endIndent: 18, color: k.linea),
            numero(
              llave: const Key('inicio_ticket'),
              valor: r.ticketPromedioCentavos,
              formato: (v) => Dinero.formatear(v.round()).replaceFirst(RegExp(r'\.\d\d$'), ''),
              titulo: 'Ticket',
              detalle: 'Promedio',
              ruta: Rutas.reportes,
            ),
          ],
        ),
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({required this.valor, required this.titulo, required this.detalle, this.formato});

  final int valor;

  /// Cómo se escribe el número (por defecto, entero).
  final String Function(num v)? formato;
  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 10, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: NumeroAnimado(valor: valor, formato: formato ?? ((v) => '${v.round()}'), style: t.headlineMedium),
          ),
          const SizedBox(height: 4),
          Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall?.copyWith(fontSize: 13.5)),
          Text(
            detalle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue, fontSize: 12, height: 1.25),
          ),
        ],
      ),
    );
  }
}
