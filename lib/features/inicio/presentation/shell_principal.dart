import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/firebase/estado_sincronizacion.dart';
import '../../../core/notificaciones/ajustes_notificaciones.dart';
import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/barras_sistema.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/barra_inferior.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../agenda/data/visitas_repositorio.dart';
import '../../ia/presentation/burbuja_vidrin.dart';
import '../../agenda/domain/visita.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../pagos/presentation/escucha_pagos.dart';

/// Contenedor de las 4 secciones: Inicio, Catálogo, Cotizaciones y Ajustes.
/// Cada sección conserva su propia pila (StatefulShellRoute). En teléfono usa
/// la barra inferior; en tableta (≥ 840 px), NavigationRail.
///
/// El botón «atrás» del teléfono: en Catálogo, Cotizaciones o Ajustes regresa
/// directo a Inicio, sin preguntar; en Inicio sale de la app.
///
/// También conecta las notificaciones: pide permiso la primera vez, suscribe
/// al push del negocio, mantiene programados los recordatorios de las
/// cotizaciones y abre la cotización cuando se toca una notificación.
class ShellPrincipal extends ConsumerStatefulWidget {
  const ShellPrincipal({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<ShellPrincipal> createState() => _ShellPrincipalState();
}

class _ShellPrincipalState extends ConsumerState<ShellPrincipal> {
  static const _clavePermisoPedido = 'notif_permiso_pedido';
  StreamSubscription<String>? _toques;

  StatefulNavigationShell get navigationShell => widget.navigationShell;

  @override
  void initState() {
    super.initState();
    final n = Notificaciones.instancia;
    _toques = n.toques.listen(_abrir);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !n.disponible) return;
      final prefs = ref.read(preferenciasProvider);
      // Permiso de notificaciones: se pide una sola vez, al entrar.
      if (prefs != null && !(prefs.getBool(_clavePermisoPedido) ?? false)) {
        await prefs.setBool(_clavePermisoPedido, true);
        await n.pedirPermiso();
        if (!mounted) return;
      }
      unawaited(n.suscribirNegocio(ref.read(sesionActualProvider).negocioId));
      final pendiente = n.tomarToquePendiente();
      if (pendiente != null) _abrir(pendiente);
      _sincronizar();
      _sincronizarVisitas();
    });
  }

  @override
  void dispose() {
    _toques?.cancel();
    super.dispose();
  }

  /// Abre lo que indica la notificación: "visita:{id}" abre la agenda;
  /// cualquier otro valor es el id de una cotización.
  void _abrir(String destino) {
    if (!mounted) return;
    if (destino.startsWith('visita:')) {
      context.push(Rutas.agendaVisita(destino.substring(7)));
    } else {
      context.push(Rutas.presupuesto(destino));
    }
  }

  void _sincronizarVisitas([List<Visita>? lista]) {
    final visitas = lista ?? ref.read(visitasProvider).value;
    if (visitas == null) return;
    Notificaciones.instancia
        .sincronizarVisitas(
          PlanVisitas.calcular(visitas, DateTime.now()),
          ref.read(preferenciasProvider),
          activos: ref.read(recordatoriosActivosProvider),
        )
        .catchError((Object _) {});
  }

  void _sincronizar([List<Presupuesto>? lista]) {
    final presupuestos = lista ?? ref.read(presupuestosProvider).value;
    if (presupuestos == null) return;
    Notificaciones.instancia
        .sincronizar(presupuestos, ref.read(preferenciasProvider), activos: ref.read(recordatoriosActivosProvider))
        .catchError((Object _) {});
  }

  static const _destinos = [
    (Iconos.inicio, 'Inicio'),
    (Iconos.catalogo, 'Catálogo'),
    (Iconos.cotizacion, 'Cotizaciones'),
    (Iconos.ajustes, 'Ajustes'),
  ];

  void _irA(int indice) => navigationShell.goBranch(
    indice,
    // Tocar la sección activa regresa a su pantalla inicial.
    initialLocation: indice == navigationShell.currentIndex,
  );

  /// Atrás en la raíz de Catálogo, Cotizaciones o Ajustes: va directo a
  /// Inicio, sin preguntar nada.
  void _alRegresar(bool didPop, Object? _) {
    if (didPop || !mounted) return;
    if (navigationShell.currentIndex != 0) navigationShell.goBranch(0);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // En Inicio, «atrás» sale de la app como siempre; en las demás
      // pestañas regresa a Inicio.
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: _alRegresar,
      child: EscuchaPagos(child: _contenido(context)),
    );
  }

  Widget _contenido(BuildContext context) {
    // Cada cambio en las cotizaciones o en el ajuste reprograma recordatorios.
    ref.listen(presupuestosProvider, (_, s) {
      final lista = s.value;
      if (lista != null) _sincronizar(lista);
    });
    ref.listen(visitasProvider, (_, s) {
      final lista = s.value;
      if (lista != null) _sincronizarVisitas(lista);
    });
    // Volvió el internet y ya subió lo pendiente: lo guardado sin conexión
    // recibe su folio definitivo.
    ref.listen(estadoSincronizacionProvider, (antes, ahora) {
      final v = ahora.value, a = antes?.value;
      if (v == null || v.sinConexion || v.pendientes > 0) return;
      if (a != null && !a.sinConexion && a.pendientes == 0) return;
      ref
          .read(presupuestosRepositorioProvider)
          .asignarFoliosPendientes(ref.read(configuracionActualProvider))
          .catchError((Object _) => 0);
    });
    ref.listen(recordatoriosActivosProvider, (_, _) {
      _sincronizar();
      _sincronizarVisitas();
    });
    final ancho = MediaQuery.sizeOf(context).width;
    final k = Showroom.of(context);
    if (ancho >= 840) {
      return Scaffold(
        body: FondoApp(
          child: Row(
            children: [
              ColoredBox(
                color: k.hoja,
                child: SafeArea(
                  right: false,
                  child: NavigationRail(
                    // Teléfono acostado: si no cabe a lo alto, se desliza.
                    scrollable: true,
                    leading: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FloatingActionButton(
                        key: const Key('barra_accion_central'),
                        heroTag: 'rail_nueva',
                        tooltip: 'Nueva cotización',
                        onPressed: () => context.push(Rutas.presupuestoNuevo),
                        child: const Icon(Iconos.mas, size: 24),
                      ),
                    ),
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _irA,
                    destinations: [
                      for (final (i, t) in _destinos) NavigationRailDestination(icon: Icon(i), label: Text(t)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: _TransicionPestana(indice: navigationShell.currentIndex, child: navigationShell),
                        ),
                        const AvisoSincronizacion(),
                      ],
                    ),
                    // Vidrín flota sobre todas las pestañas.
                    const Positioned.fill(child: BurbujaVidrin(margenInferior: 24)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          FondoApp(
            child: _TransicionPestana(indice: navigationShell.currentIndex, child: navigationShell),
          ),
          // Vidrín flota sobre todas las pestañas (arriba de la barra inferior).
          const Positioned.fill(child: BurbujaVidrin()),
        ],
      ),
      bottomNavigationBar: BarrasSistema(
        fondo: k.pagina,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AvisoSincronizacion(),
            BarraInferior(
              indice: navigationShell.currentIndex,
              alElegir: _irA,
              // Cotizar está siempre a un toque, en medio de la barra.
              accionCentral: () => context.push(Rutas.presupuestoNuevo),
              destinos: [for (final (i, t) in _destinos) DestinoBarra(i, t)],
            ),
          ],
        ),
      ),
    );
  }
}

/// Al cambiar de pestaña, el contenido se aclara rápido, sin moverse de
/// lugar. No recrea las pantallas: cada una conserva su estado y su scroll.
class _TransicionPestana extends StatefulWidget {
  const _TransicionPestana({required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  State<_TransicionPestana> createState() => _TransicionPestanaState();
}

class _TransicionPestanaState extends State<_TransicionPestana> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    value: 1,
  );
  late final Animation<double> _curva = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(covariant _TransicionPestana anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.indice != widget.indice) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: Tween(begin: 0.4, end: 1.0).animate(_curva), child: widget.child);
  }
}
