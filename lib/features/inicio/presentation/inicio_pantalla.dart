import 'dart:ui' show FontFeature;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../metas/presentation/premios_widgets.dart';
import '../../../core/widgets/diseno.dart';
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

/// Inicio, ordenado de lo urgente a lo informativo: saludo y búsqueda,
/// lo que necesita atención (pagos, por vencer, avisos), accesos rápidos,
/// el día de hoy, tu mes (meta, números, ventas) y lo más reciente.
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
    final ancho = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: presupuestos.when(
        loading: () => const SafeArea(child: ListaEsqueleto()),
        error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
        data: (todos) {
          final r = ResumenDashboard.calcular(todos, ventas, ahora);
          final serie = VentasMensuales.calcular(ventas, ahora);
          var i = 0;
          Widget entra(Widget w) => EntradaEscalonada(indice: i++, child: w);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(presupuestosProvider),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.paddingOf(context).top + 8,
                16,
                Espacios.finalDeLista(context),
              ),
              children: [
                if (ref.watch(modoDemoProvider)) ...[
                  entra(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: CristalTheme.of(context).advertencia.fondo,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.science_rounded, color: CristalTheme.of(context).advertencia.contenido),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Modo demostración: nada se guarda en Firebase y los datos '
                              'se borran al cerrar la app. Sal desde Ajustes > Cerrar sesión.',
                              style: TextStyle(color: CristalTheme.of(context).advertencia.contenido),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                entra(
                  _Encabezado(
                    nombre: primerNombre,
                    nombreCompleto: sesion.nombre ?? negocio,
                    fecha: Fechas.larga(ahora),
                    negocio: negocio,
                  ),
                ),
                const SizedBox(height: 14),
                // Una sola caja para encontrar o pedir cualquier cosa.
                entra(const BarraBuscar()),
                const SizedBox(height: 14),
                // 1. Lo que necesita tu atención (solo aparece si hay algo).
                entra(const PagosPorRevisar()),
                if (r.porVencer.isNotEmpty) ...[
                  entra(
                    Seccion(
                      titulo: 'Por vencer (3 días)',
                      icono: Icons.timer_rounded,
                      child: Column(
                        children: [
                          for (final p in r.porVencer)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: AvatarIniciales(
                                p.clienteNombre,
                                tamano: 38,
                                colores: const [Color(0xFFF59E0B), Color(0xFFB45309)],
                              ),
                              title: Text('${p.folio} · ${p.clienteNombre}'),
                              subtitle: Text('Vence el ${Fechas.corta(p.vigenteHasta)}'),
                              trailing: IconButton(
                                tooltip: 'Recordar por WhatsApp',
                                icon: const Icon(Icons.chat_rounded),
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
                    ),
                  ),
                ],
                if (r.porVencer.isNotEmpty) const SizedBox(height: 14),
                if (sesion.esAdmin) entra(const PremioPendienteTarjeta()),
                entra(const AvisosVidrinTarjeta()),
                const SizedBox(height: 6),
                // 2. Accesos rápidos: lo que más se usa primero.
                entra(const _TituloBloque('Accesos rápidos', Icons.bolt_rounded)),
                entra(
                  GridView.count(
                    crossAxisCount: ancho > 700 ? 8 : 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.82,
                    children: [
                      _Acceso(
                        Icons.document_scanner_rounded,
                        'Leer hoja',
                        const Color(0xFFFBBF24),
                        () => context.push(Rutas.leerHojaIA),
                      ),
                      _Acceso(
                        Icons.mic_rounded,
                        'Dictar',
                        const Color(0xFF60A5FA),
                        () => context.push(Rutas.cotizarVoz),
                      ),
                      _Acceso(
                        Icons.people_alt_rounded,
                        'Clientes',
                        const Color(0xFF2DD4BF),
                        () => context.go(Rutas.clientes),
                      ),
                      _Acceso(Icons.event_rounded, 'Agenda', const Color(0xFFA78BFA), () => context.push(Rutas.agenda)),
                      _Acceso(
                        Icons.local_shipping_rounded,
                        'Trabajos',
                        const Color(0xFF38BDF8),
                        () => context.push(Rutas.trabajos),
                      ),
                      _Acceso(
                        Icons.straighten_rounded,
                        'Medir',
                        const Color(0xFF34D399),
                        () => context.push(Rutas.medirFoto),
                      ),
                      _Acceso(
                        Icons.auto_awesome_rounded,
                        'Simulador',
                        const Color(0xFFF472B6),
                        () => context.push(Rutas.simulador),
                      ),
                      _Acceso(
                        Icons.handyman_rounded,
                        'Herramientas',
                        const Color(0xFFFB923C),
                        () => context.push(Rutas.herramientas),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // 3. Hoy: visitas y trabajos del día.
                entra(const TableroHoy()),
                const SizedBox(height: 18),
                // 4. Tu mes: meta, números y ventas, todo junto.
                entra(const _TituloBloque('Tu mes', Icons.insights_rounded)),
                if (sesion.esAdmin) ...[entra(const MetaTarjeta()), const SizedBox(height: 12)],
                // Bento: un mosaico alto a la izquierda y dos chicos a la derecha.
                entra(
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: _Mosaico(
                            key: const Key('inicio_cotizaciones_mes'),
                            alto: true,
                            numero: r.total,
                            titulo: 'Cotizaciones del mes',
                            detalle: r.pendientes == 1 ? '1 por responder' : '${r.pendientes} por responder',
                            colores: const [Color(0xFF0E7490), Color(0xFF0F766E)],
                            onTap: () => context.go(Rutas.presupuestos),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 4,
                          child: Column(
                            children: [
                              _Mosaico(
                                key: const Key('inicio_vendido'),
                                numero: r.aceptados,
                                titulo: r.aceptados == 1 ? 'Aprobada' : 'Aprobadas',
                                detalle: 'Vendido ${Dinero.formatear(r.ventasCentavos)}',
                                colores: const [Color(0xFF6D28D9), Color(0xFF4338CA)],
                                onTap: () => context.go(Rutas.presupuestos),
                              ),
                              const SizedBox(height: 12),
                              _Mosaico(
                                key: const Key('inicio_ticket'),
                                numero: r.ticketPromedioCentavos,
                                formato: (v) => Dinero.formatear(v.round()),
                                titulo: 'Ticket promedio',
                                detalle: 'Cierre ${r.conversionPct.round()} %',
                                colores: const [Color(0xFFB45309), Color(0xFF9A3412)],
                                onTap: () => context.go(Rutas.reportes),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                entra(
                  GlassCard(
                    desenfocar: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ventas de los últimos 6 meses', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text('Ventas registradas, sin canceladas', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 190,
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
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // 5. Lo último que cotizaste.
                entra(
                  Seccion(
                    titulo: 'Recientes',
                    icono: Icons.history_rounded,
                    accion: TextButton(onPressed: () => context.go(Rutas.presupuestos), child: const Text('Ver todas')),
                    child: todos.isEmpty
                        ? const Text('Aún no tienes cotizaciones. Toca el botón + para hacer la primera.')
                        : Column(children: [for (final p in todos.take(4)) _FilaReciente(p)]),
                  ),
                ),
                const SizedBox(height: 16),
                entra(const AccesoIA()),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Título de cada bloque de Inicio.
class _TituloBloque extends StatelessWidget {
  const _TituloBloque(this.texto, this.icono);
  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Row(
        children: [
          Icon(icono, size: 18, color: c.primary),
          const SizedBox(width: 6),
          Text(texto, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Encabezado limpio: avatar, fecha, saludo y botón de tema.
class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.nombre, required this.nombreCompleto, required this.fecha, required this.negocio});

  final String nombre;
  final String nombreCompleto;
  final String fecha;
  final String negocio;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    return GlassCard(
      degradado: k.encabezado,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: IgnorePointer(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(shape: BoxShape.circle, color: sobre.withValues(alpha: 0.10)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: sobre.withValues(alpha: 0.5), width: 2),
                  ),
                  child: AvatarIniciales(nombreCompleto, tamano: 48),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        toBeginningOfSentenceCase(fecha),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: sobre.withValues(alpha: 0.85)),
                      ),
                      Text(
                        nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.headlineSmall?.copyWith(
                          color: sobre,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      if (negocio.isNotEmpty)
                        Text(
                          negocio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.labelMedium?.copyWith(color: sobre.withValues(alpha: 0.9)),
                        ),
                    ],
                  ),
                ),
                IconTheme(data: IconThemeData(color: sobre), child: const ThemeToggleButton()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mosaico de color con un número grande (cotizaciones, aprobadas).
class _Mosaico extends StatelessWidget {
  const _Mosaico({
    super.key,
    required this.numero,
    required this.titulo,
    required this.detalle,
    required this.colores,
    this.onTap,
    this.formato,
    this.alto = false,
  });

  /// Cómo se escribe el número (por defecto, entero).
  final String Function(num v)? formato;

  /// Mosaico alto del bento: el número va más grande y abajo.
  final bool alto;

  final int numero;
  final String titulo;
  final String detalle;
  final List<Color> colores;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Texto blanco sobre tonos oscuros de cada color: contraste ≥ 4.5:1.
    const blanco = Colors.white;
    return SizedBox(
      // Ancho completo: los dos mosaicos quedan del mismo tamaño.
      width: double.infinity,
      child: GlassCard(
        degradado: colores,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -34,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(shape: BoxShape.circle, color: blanco.withValues(alpha: 0.10)),
              ),
            ),
            Column(
          // stretch: el Stack de GlassCard afloja el ancho; así llena el mosaico.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (alto) const Spacer(),
            NumeroAnimado(
              valor: numero,
              formato: formato ?? ((v) => '${v.round()}'),
              style: (alto ? t.displaySmall : t.headlineMedium)?.copyWith(
                color: blanco,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.labelLarge?.copyWith(color: blanco),
            ),
            Text(
              detalle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.labelSmall?.copyWith(color: blanco.withValues(alpha: 0.85)),
            ),
          ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Acceso rápido: ícono en cuadro de color y nombre abajo.
class _Acceso extends StatelessWidget {
  const _Acceso(this.icono, this.texto, this.color, this.onTap);
  final IconData icono;
  final String texto;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Cuadro de color lleno con ícono blanco; en modo claro el color se
    // oscurece un poco para que el blanco contraste.
    final claro = Theme.of(context).brightness == Brightness.light;
    final color = claro ? Color.lerp(this.color, Colors.black, 0.15)! : this.color;
    return Semantics(
      button: true,
      label: texto,
      excludeSemantics: true,
      child: GestureDetector(
        // PressableScale solo anima; el toque lo recibe el GestureDetector.
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: PressableScale(
          onTap: onTap,
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color, Color.lerp(color, Colors.black, 0.3)!],
                  ),
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Icon(icono, color: Colors.white, size: 24),
              ),
              const SizedBox(height: 6),
              Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de cotización reciente: iniciales con el color del estado, cliente,
/// folio, total y estado.
class _FilaReciente extends StatelessWidget {
  const _FilaReciente(this.p);
  final Presupuesto p;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final estado = p.estadoEfectivo();
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(Rutas.presupuesto(p.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            AvatarIniciales(p.clienteNombre, tamano: 42, colores: coloresEstado(estado)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.clienteNombre.trim().isEmpty ? p.folio : p.clienteNombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${p.folio} · ${Fechas.corta(p.fecha)}',
                    style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Dinero.formatear(p.totalCentavos),
                  style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                EstadoChip(estado),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
