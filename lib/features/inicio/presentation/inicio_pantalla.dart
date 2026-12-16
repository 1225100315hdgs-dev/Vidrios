import 'dart:ui' show FontFeature;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../../core/demo/modo_demo.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/domain/venta.dart';
import '../../presupuestos/presentation/estado_chip.dart';
import 'grafica_ventas.dart';
import '../../ia/presentation/acceso_ia.dart';
import 'avisos_vidrin_tarjeta.dart';
import 'buscador_universal.dart';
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

  factory ResumenDashboard.calcular(
      List<Presupuesto> todos, List<Venta> ventas, DateTime ahora) {
    final inicioMes = DateTime(ahora.year, ahora.month);
    final delMes = todos.where((p) => !p.fecha.isBefore(inicioMes)).toList();
    int cuenta(EstadoPresupuesto e) =>
        delMes.where((p) => p.estadoEfectivo(ahora) == e).length;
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
      ticketPromedioCentavos:
          vigentes.isEmpty ? 0 : (totalVentas / vigentes.length).round(),
      porVencer: todos
          .where((p) =>
              p.estadoEfectivo(ahora) == EstadoPresupuesto.enviado &&
              !p.vigenteHasta.isAfter(limite))
          .toList(),
    );
  }
}

/// Ventas vigentes por mes para la gráfica (función pura, probada).
class VentasMensuales {
  VentasMensuales._();

  /// Últimos [meses] meses, del más antiguo al actual (incluye meses en 0).
  static List<({DateTime mes, int centavos})> calcular(
      List<Venta> ventas, DateTime ahora, {int meses = 6}) {
    final lista = [
      for (var i = meses - 1; i >= 0; i--) DateTime(ahora.year, ahora.month - i),
    ];
    final totales = {for (final m in lista) m: 0};
    for (final v in ventas.where((v) => v.vigente)) {
      final m = DateTime(v.fecha.year, v.fecha.month);
      if (totales.containsKey(m)) totales[m] = totales[m]! + v.totalCentavos;
    }
    return [for (final m in lista) (mes: m, centavos: totales[m]!)];
  }
}

/// Inicio: saludo, resumen del mes, gráfica de ventas, accesos rápidos,
/// cotizaciones por vencer y recientes.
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

  String _saludo(DateTime ahora) => ahora.hour < 12
      ? 'Buenos días'
      : ahora.hour < 19
          ? 'Buenas tardes'
          : 'Buenas noches';

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionActualProvider);
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final presupuestos = ref.watch(presupuestosProvider);
    final ventas = ref.watch(ventasProvider).value ?? const <Venta>[];
    final ahora = DateTime.now();
    final primerNombre = (sesion.nombre ?? '').split(' ').first;
    final k = CristalTheme.of(context);
    final ancho = MediaQuery.sizeOf(context).width;
    final columnas = ancho > 700 ? 4 : 2;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: presupuestos.when(
        loading: () => const SafeArea(child: ListaEsqueleto()),
        error: (e, _) =>
            EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
        data: (todos) {
          final r = ResumenDashboard.calcular(todos, ventas, ahora);
          final serie = VentasMensuales.calcular(ventas, ahora);
          var i = 0;
          Widget entra(Widget w) => EntradaEscalonada(indice: i++, child: w);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(presupuestosProvider),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.paddingOf(context).top + 8, 16, Espacios.finalDeLista(context)),
              children: [
                if (ref.watch(modoDemoProvider)) ...[
                  entra(Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: CristalTheme.of(context).advertencia.fondo,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      Icon(Icons.science_rounded,
                          color: CristalTheme.of(context).advertencia.contenido),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Modo demostración: nada se guarda en Firebase y los datos '
                          'se borran al cerrar la app. Sal desde Ajustes > Cerrar sesión.',
                          style: TextStyle(
                              color: CristalTheme.of(context).advertencia.contenido),
                        ),
                      ),
                    ]),
                  )),
                  const SizedBox(height: 12),
                ],
                entra(_Encabezado(
                  saludo: _saludo(ahora),
                  nombre: primerNombre,
                  negocio: negocio,
                  fecha: Fechas.larga(ahora),
                  pendientes: r.pendientes,
                  vendido: Dinero.formatear(r.ventasCentavos),
                )),
                const SizedBox(height: 12),
                // Una sola caja para encontrar o pedir cualquier cosa.
                entra(const BarraBuscar()),
                const SizedBox(height: 12),
                entra(const PagosPorRevisar()),
                entra(const AvisosVidrinTarjeta()),
                const SizedBox(height: 12),
                // Lo más usado, a un toque: cotizar mientras el cliente espera.
                entra(SizedBox(
                  height: 64,
                  child: PrimaryButton(
                    key: const Key('inicio_nueva_cotizacion'),
                    onPressed: () => context.push(Rutas.presupuestoNuevo),
                    icono: Icons.add_rounded,
                    texto: 'Nueva cotización',
                  ),
                )),
                const SizedBox(height: 16),
                // Meta del mes, racha, nivel y reto del día.
                if (sesion.esAdmin) ...[
                  entra(const MetaTarjeta()),
                  const SizedBox(height: 16),
                ],
                entra(GridView.count(
                  crossAxisCount: columnas,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.1,
                  children: [
                    StatCard(
                      titulo: 'Cotizaciones del mes',
                      valor: '${r.total}',
                      numero: r.total,
                      icono: Icons.request_quote_rounded,
                      tono: k.info,
                      onTap: () => context.go(Rutas.presupuestos),
                    ),
                    StatCard(
                      titulo: 'Pendientes',
                      valor: '${r.pendientes}',
                      numero: r.pendientes,
                      icono: Icons.hourglass_top_rounded,
                      tono: k.advertencia,
                    ),
                    StatCard(
                      titulo: 'Aprobadas',
                      valor: '${r.aceptados}',
                      numero: r.aceptados,
                      icono: Icons.check_circle_rounded,
                      tono: k.exito,
                      detalle: 'Conversión ${r.conversionPct.toStringAsFixed(0)}%',
                    ),
                    StatCard(
                      key: const Key('inicio_vendido'),
                      titulo: 'Vendido este mes',
                      valor: Dinero.formatear(r.ventasCentavos),
                      numero: r.ventasCentavos,
                      formato: (v) => Dinero.formatear(v.round()),
                      icono: Icons.payments_rounded,
                      tono: Tono(k.exito.fondo, k.exito.contenido),
                      detalle: 'Ticket ${Dinero.formatear(r.ticketPromedioCentavos)}',
                    ),
                  ],
                )),
                const SizedBox(height: 16),
                entra(GlassCard(
                  desenfocar: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ventas de los últimos 6 meses',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text('Ventas registradas, sin canceladas',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 190,
                        child: GraficaVentas(
                          serie: [
                            for (final m in serie)
                              (
                                etiqueta: toBeginningOfSentenceCase(
                                    DateFormat('MMM', 'es_MX').format(m.mes).replaceAll('.', '')),
                                centavos: m.centavos
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
                const SizedBox(height: 16),
                entra(const _TituloSeccion('Accesos rápidos')),
                const SizedBox(height: 10),
                entra(GridView.count(
                  crossAxisCount: ancho > 700 ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.5,
                  children: [
                    _Acceso(Icons.add_circle_rounded, 'Nueva cotización',
                        () => context.push(Rutas.presupuestoNuevo)),
                    _Acceso(Icons.handyman_rounded, 'Herramientas',
                        () => context.push(Rutas.herramientas)),
                    _Acceso(Icons.local_shipping_rounded, 'Trabajos',
                        () => context.push(Rutas.trabajos)),
                    _Acceso(Icons.auto_awesome_rounded, 'Simulador',
                        () => context.push(Rutas.simulador)),
                    _Acceso(Icons.event_rounded, 'Agenda',
                        () => context.push(Rutas.agenda)),
                    _Acceso(Icons.window_rounded, 'Catálogo',
                        () => context.go(Rutas.catalogo)),
                    _Acceso(Icons.people_alt_rounded, 'Clientes',
                        () => context.go(Rutas.clientes)),
                    _Acceso(Icons.photo_library_rounded, 'Galería',
                        () => context.push(Rutas.galeria)),
                  ],
                )),
                const SizedBox(height: 16),
                entra(const AccesoIA()),
                const SizedBox(height: 16),
                entra(const TableroHoy()),
                if (r.porVencer.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  entra(Seccion(
                    titulo: 'Por vencer (3 días)',
                    child: Column(children: [
                      for (final p in r.porVencer)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${p.folio} · ${p.clienteNombre}'),
                          subtitle: Text('Vence el ${Fechas.corta(p.vigenteHasta)}'),
                          trailing: IconButton(
                            tooltip: 'Recordar por WhatsApp',
                            icon: const Icon(Icons.chat_rounded),
                            onPressed: () => Contacto.whatsApp(
                              p.clienteTelefono,
                              mensaje: 'Hola ${p.clienteNombre}, le recordamos '
                                  'que la cotización ${p.folio} por '
                                  '${Dinero.formatear(p.totalCentavos)} vence el '
                                  '${Fechas.corta(p.vigenteHasta)}.',
                            ),
                          ),
                          onTap: () => context.push(Rutas.presupuesto(p.id)),
                        ),
                    ]),
                  )),
                ],
                const SizedBox(height: 16),
                entra(Seccion(
                  titulo: 'Recientes',
                  accion: TextButton(
                      onPressed: () => context.go(Rutas.presupuestos),
                      child: const Text('Ver todas')),
                  child: todos.isEmpty
                      ? const Text('Aún no tienes cotizaciones. ¡Haz la primera!')
                      : Column(children: [
                          for (final p in todos.take(5))
                            _FilaReciente(p),
                        ]),
                )),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Encabezado: degradado de marca con paneles de vidrio dibujados, inicial
/// del usuario, saludo y un resumen rápido del mes.
class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.saludo,
    required this.nombre,
    required this.negocio,
    required this.fecha,
    required this.pendientes,
    required this.vendido,
  });

  final String saludo;
  final String nombre;
  final String negocio;
  final String fecha;
  final int pendientes;
  final String vendido;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final k = CristalTheme.of(context);
    final contraste = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    final inicial = nombre.isEmpty ? '?' : nombre.characters.first.toUpperCase();

    Widget pastilla(IconData icono, String texto) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: contraste.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: contraste.withValues(alpha: 0.25)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icono, size: 16, color: contraste),
            const SizedBox(width: 6),
            Text(texto,
                style: t.labelMedium?.copyWith(
                    color: contraste, fontFeatures: const [FontFeature.tabularFigures()])),
          ]),
        );

    return GlassCard(
      degradado: k.encabezado,
      radio: 28,
      padding: EdgeInsets.zero,
      child: Stack(children: [
        // Paneles de vidrio decorativos a la derecha.
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _PanelesEncabezado(contraste)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: contraste.withValues(alpha: 0.2),
                    border: Border.all(color: contraste.withValues(alpha: 0.6), width: 1.5),
                  ),
                  child: Text(inicial,
                      style: t.titleLarge?.copyWith(color: contraste, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(saludo, style: t.bodyMedium?.copyWith(color: contraste)),
                    Text(fecha,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: contraste.withValues(alpha: 0.85))),
                  ]),
                ),
                IconTheme(
                  data: IconThemeData(color: contraste),
                  child: const ThemeToggleButton(),
                ),
              ]),
              const SizedBox(height: 14),
              Text(nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
                  style: t.headlineMedium?.copyWith(color: contraste)),
              const SizedBox(height: 2),
              Text(negocio,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(color: contraste.withValues(alpha: 0.9))),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                pastilla(Icons.hourglass_top_rounded,
                    pendientes == 1 ? '1 pendiente' : '$pendientes pendientes'),
                pastilla(Icons.payments_rounded, '$vendido este mes'),
              ]),
            ],
          ),
        ),
      ]),
    );
  }
}

class _PanelesEncabezado extends CustomPainter {
  _PanelesEncabezado(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final relleno = Paint()..color = color.withValues(alpha: 0.10);
    final canto = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.save();
    canvas.translate(s.width - 70, -20);
    canvas.rotate(0.38);
    for (final r in const [
      Rect.fromLTWH(0, 0, 70, 120),
      Rect.fromLTWH(-48, 70, 58, 96),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(14));
      canvas.drawRRect(rr, relleno);
      canvas.drawRRect(rr, canto);
      // Reflejo diagonal dentro del panel.
      canvas.drawLine(r.topLeft + const Offset(14, 30), r.topLeft + const Offset(34, 10),
          canto..strokeWidth = 2);
      canto.strokeWidth = 1.2;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PanelesEncabezado old) => old.color != color;
}

/// Título de sección fuera de tarjeta, con barrita de color.
class _TituloSeccion extends StatelessWidget {
  const _TituloSeccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(children: [
      Container(
        width: 4,
        height: 18,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c.primary, c.tertiary],
          ),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      Text(texto, style: Theme.of(context).textTheme.titleMedium),
    ]);
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso(this.icono, this.texto, this.onTap);
  final IconData icono;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      radio: 18,
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.primary, c.tertiary],
            ),
          ),
          child: Icon(icono, size: 20, color: c.onPrimary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(texto,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge),
        ),
      ]),
    );
  }
}

/// Fila de cotización reciente: inicial del cliente con el color del estado,
/// folio, cliente, fecha, total y estado.
class _FilaReciente extends StatelessWidget {
  const _FilaReciente(this.p);
  final Presupuesto p;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final estado = p.estadoEfectivo();
    final tono = EstadoChip.tono(estado, CristalTheme.of(context));
    final nombre = p.clienteNombre.trim();
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(Rutas.presupuesto(p.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(13)),
            child: Text(nombre.isEmpty ? '#' : nombre.characters.first.toUpperCase(),
                style: t.titleMedium?.copyWith(color: tono.contenido, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p.folio} · ${p.clienteNombre}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
              const SizedBox(height: 2),
              Text(Fechas.corta(p.fecha),
                  style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(Dinero.formatear(p.totalCentavos),
                style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 4),
            EstadoChip(estado),
          ]),
        ]),
      ),
    );
  }
}
