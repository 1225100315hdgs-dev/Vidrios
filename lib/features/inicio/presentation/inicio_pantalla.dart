import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/demo/modo_demo.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/azulejos.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/velo_estado.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../ia/presentation/acceso_ia.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../metas/presentation/premios_widgets.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/domain/venta.dart';
import '../../presupuestos/presentation/casa_cotizacion.dart';
import 'avisos_vidrin_tarjeta.dart';
import 'buscador_universal.dart';
import 'cerro_inicio.dart';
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

/// Inicio, ordenado de lo urgente a lo informativo: el cerro con lo vendido
/// y la búsqueda, lo que necesita atención, los accesos (azulejos), el día de
/// hoy, tu mes y las últimas casas de tu calle.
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
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final presupuestos = ref.watch(presupuestosProvider);
    final ventas = ref.watch(ventasProvider).value ?? const <Venta>[];
    final ahora = DateTime.now();
    final primerNombre = (sesion.nombre ?? '').split(' ').first;
    final ancho = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: presupuestos.when(
        loading: () => const SafeArea(child: ListaEsqueleto()),
        error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
        data: (todos) {
          final r = ResumenDashboard.calcular(todos, ventas, ahora);
          final serie = VentasMensuales.calcular(ventas, ahora);
          final recientes = todos.take(3).toList();
          // Todo lleva margen de 20, menos lo que va de lado a lado (el
          // cerro, los azulejos y la calle).
          Widget margen(Widget w, {double abajo = 30}) =>
              Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, abajo), child: w);
          return VeloEstado(
            // Cuando el cerro ya se fue, la página toma el lugar del cielo.
            desde: CerroInicio.alto - 34,
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(presupuestosProvider),
              child: ListView(
                padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 20)),
                children: [
                  CerroInicio(
                    nombre: primerNombre,
                    negocio: negocio,
                    vendidoCentavos: r.ventasCentavos,
                    avanceSinMeta: r.total == 0 ? 0 : r.aceptados / r.total,
                  ),
                  // Una sola caja para encontrar o pedir cualquier cosa.
                  margen(const BarraBuscar(), abajo: 26),
                  if (ref.watch(modoDemoProvider)) margen(const _AvisoDemo(), abajo: 26),
                  // 1. Lo que necesita tu atención (solo aparece si hay algo).
                  margen(const PagosPorRevisar(), abajo: 0),
                  if (r.porVencer.isNotEmpty) margen(_PorVencer(r.porVencer)),
                  if (sesion.esAdmin) margen(const PremioPendienteTarjeta(), abajo: 0),
                  margen(const AvisosVidrinTarjeta()),
                  // 2. Accesos: el panel de azulejos, de lado a lado.
                  PanelAzulejos(
                    columnas: ancho > 700 ? 8 : 4,
                    hijos: [
                      Azulejo(
                        icono: Icons.document_scanner_rounded,
                        texto: 'Leer hoja',
                        pintura: Pintura.cempasuchil,
                        onTap: () => context.push(Rutas.leerHojaIA),
                      ),
                      Azulejo(
                        icono: Icons.mic_rounded,
                        texto: 'Dictar',
                        pintura: Pintura.bugambilia,
                        onTap: () => context.push(Rutas.cotizarVoz),
                      ),
                      Azulejo(
                        icono: Icons.people_alt_rounded,
                        texto: 'Clientes',
                        pintura: Pintura.cielo,
                        onTap: () => context.go(Rutas.clientes),
                      ),
                      Azulejo(
                        icono: Icons.event_rounded,
                        texto: 'Agenda',
                        pintura: Pintura.nopal,
                        onTap: () => context.push(Rutas.agenda),
                      ),
                      Azulejo(
                        icono: Icons.local_shipping_rounded,
                        texto: 'Trabajos',
                        pintura: Pintura.jacaranda,
                        onTap: () => context.push(Rutas.trabajos),
                      ),
                      Azulejo(
                        icono: Icons.straighten_rounded,
                        texto: 'Medir',
                        pintura: Pintura.agua,
                        onTap: () => context.push(Rutas.medirFoto),
                      ),
                      Azulejo(
                        icono: Icons.auto_awesome_rounded,
                        texto: 'Simulador',
                        pintura: Pintura.oxido,
                        onTap: () => context.push(Rutas.simulador),
                      ),
                      Azulejo(
                        icono: Icons.handyman_rounded,
                        texto: 'Herramientas',
                        pintura: Pintura.anil,
                        onTap: () => context.push(Rutas.herramientas),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  // 3. Hoy: visitas y trabajos del día.
                  margen(const TableroHoy()),
                  // 4. Tu mes: meta, números y ventas, todo junto.
                  margen(const TituloSeccion('Tu mes'), abajo: 12),
                  if (sesion.esAdmin) margen(const MetaTarjeta(), abajo: 12),
                  margen(_NumerosMes(r), abajo: 34),
                  margen(const TituloSeccion('Ventas de los últimos 6 meses'), abajo: 10),
                  margen(
                    SizedBox(
                      height: 270,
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
                    abajo: 34,
                  ),
                  // 5. Las últimas casas de tu calle.
                  margen(
                    TituloSeccion(
                      'Recientes',
                      accion: TextButton(
                        onPressed: () => context.go(Rutas.presupuestos),
                        child: const Text('Ver todas'),
                      ),
                    ),
                    abajo: 8,
                  ),
                  if (recientes.isEmpty)
                    margen(const Text('Aún no tienes cotizaciones. Toca el botón + para hacer la primera.'))
                  else ...[
                    ...CasaEnCalle.calle(context, recientes, alTocar: (p) => context.push(Rutas.presupuesto(p.id))),
                    const SizedBox(height: 30),
                  ],
                  margen(const AccesoIA(), abajo: 0),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AvisoDemo extends StatelessWidget {
  const _AvisoDemo();

  @override
  Widget build(BuildContext context) {
    final tono = FachadaTheme.of(context).advertencia;
    return Bloque(
      color: tono.fondo,
      child: Row(
        children: [
          Icon(Icons.science_rounded, color: tono.contenido),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Modo demostración: nada se guarda en Firebase y los datos '
              'se borran al cerrar la app. Sal desde Ajustes > Cerrar sesión.',
              style: TextStyle(color: tono.contenido, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cotizaciones enviadas que vencen en los próximos 3 días.
class _PorVencer extends StatelessWidget {
  const _PorVencer(this.lista);
  final List<Presupuesto> lista;

  @override
  Widget build(BuildContext context) => Seccion(
    titulo: 'Por vencer',
    child: Column(
      children: [
        for (final p in lista)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: AvatarIniciales(p.clienteNombre),
            title: Text(p.clienteNombre.trim().isEmpty ? p.folio : p.clienteNombre),
            subtitle: Text(
              'Vence ${Fechas.cercana(p.vigenteHasta).toLowerCase()}, ${Dinero.formatear(p.totalCentavos)}',
            ),
            trailing: BotonIcono(
              tooltip: 'Recordar por WhatsApp',
              icono: Icons.chat_rounded,
              onPressed: () => Contacto.whatsApp(
                p.clienteTelefono,
                mensaje:
                    'Hola ${p.clienteNombre}, le recordamos '
                    'que la cotización ${p.folio} por '
                    '${Dinero.formatear(p.totalCentavos)} vence el '
                    '${Fechas.corta(p.vigenteHasta)}.',
              ),
            ),
            onTap: () => context.push(Rutas.presupuesto(p.id)),
          ),
      ],
    ),
  );
}

/// Tres paredes con los números del mes: una alta y dos chicas. La de
/// aprobadas es la que tiene la luz.
class _NumerosMes extends StatelessWidget {
  const _NumerosMes(this.r);
  final ResumenDashboard r;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final b = Theme.of(context).brightness;
    return SizedBox(
      height: 236,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Mosaico(
              key: const Key('inicio_cotizaciones_mes'),
              alto: true,
              numero: r.total,
              titulo: 'Cotizaciones del mes',
              detalle: r.pendientes == 1 ? '1 por responder' : '${r.pendientes} por responder',
              color: Pintura.anil.muro(b),
              onTap: () => context.go(Rutas.presupuestos),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: _Mosaico(
                    key: const Key('inicio_vendido'),
                    numero: r.aceptados,
                    titulo: r.aceptados == 1 ? 'Aprobada' : 'Aprobadas',
                    detalle: Dinero.formatear(r.ventasCentavos),
                    color: k.luz,
                    onTap: () => context.go(Rutas.presupuestos),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _Mosaico(
                    key: const Key('inicio_ticket'),
                    numero: r.ticketPromedioCentavos,
                    formato: (v) => Dinero.formatear(v.round()),
                    titulo: 'Ticket promedio',
                    detalle: 'Cierre ${r.conversionPct.round()} %',
                    color: Pintura.cantera.muro(b),
                    onTap: () => context.go(Rutas.reportes),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pared con un número grande.
class _Mosaico extends StatelessWidget {
  const _Mosaico({
    super.key,
    required this.numero,
    required this.titulo,
    required this.detalle,
    required this.color,
    this.onTap,
    this.formato,
    this.alto = false,
  });

  /// Cómo se escribe el número (por defecto, entero).
  final String Function(num v)? formato;

  /// Pared alta: el número va más grande.
  final bool alto;
  final int numero;
  final String titulo;
  final String detalle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tinta = AppPalette.tintaSobre(color);
    return Bloque(
      color: color,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Align(
              alignment: alto ? Alignment.topLeft : Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: NumeroAnimado(
                  valor: numero,
                  formato: formato ?? ((v) => '${v.round()}'),
                  style: (alto ? t.displayLarge?.copyWith(fontSize: 128) : t.headlineLarge)?.copyWith(color: tinta),
                ),
              ),
            ),
          ),
          Text(
            titulo,
            maxLines: alto ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: (alto ? t.titleMedium : t.titleSmall)?.copyWith(color: tinta),
          ),
          Text(
            detalle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(color: tinta, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
