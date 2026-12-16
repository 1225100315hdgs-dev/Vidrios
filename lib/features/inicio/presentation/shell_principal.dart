import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/firebase/estado_sincronizacion.dart';
import '../../../core/notificaciones/ajustes_notificaciones.dart';
import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../agenda/data/visitas_repositorio.dart';
import '../../ia/presentation/burbuja_vidrin.dart';
import '../../agenda/domain/visita.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';

/// Contenedor de las 4 secciones: Inicio, Catálogo, Cotizaciones y Ajustes.
/// Cada sección conserva su propia pila (StatefulShellRoute). En teléfono usa
/// NavigationBar inferior de vidrio; en tableta (≥ 840 px), NavigationRail.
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
      }
      await n.suscribirNegocio(ref.read(sesionActualProvider).negocioId);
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
        .sincronizarVisitas(PlanVisitas.calcular(visitas, DateTime.now()),
            ref.read(preferenciasProvider),
            activos: ref.read(recordatoriosActivosProvider))
        .catchError((Object _) {});
  }

  void _sincronizar([List<Presupuesto>? lista]) {
    final presupuestos = lista ?? ref.read(presupuestosProvider).value;
    if (presupuestos == null) return;
    Notificaciones.instancia
        .sincronizar(presupuestos, ref.read(preferenciasProvider),
            activos: ref.read(recordatoriosActivosProvider))
        .catchError((Object _) {});
  }

  static const _destinos = [
    (Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, 'Inicio'),
    (Icons.window_outlined, Icons.window_rounded, 'Catálogo'),
    (Icons.request_quote_outlined, Icons.request_quote_rounded, 'Cotizaciones'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Ajustes'),
  ];

  void _irA(int indice) => navigationShell.goBranch(
        indice,
        // Tocar la sección activa regresa a su pantalla inicial.
        initialLocation: indice == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context) {
    // Cada cambio en las cotizaciones o en el ajuste reprograma recordatorios.
    ref.listen(presupuestosProvider, (_, s) {
      final lista = s.value;
      if (lista != null) _sincronizar(lista);
    });
    ref.listen(visitasProvider, (_, s) {
      final lista = s.value;
      if (lista != null) _sincronizarVisitas(lista);
    });
    ref.listen(recordatoriosActivosProvider, (_, _) {
      _sincronizar();
      _sincronizarVisitas();
    });
    final ancho = MediaQuery.sizeOf(context).width;
    final k = CristalTheme.of(context);
    if (ancho >= 840) {
      return Scaffold(
        body: FondoCristal(
          child: Row(children: [
            SafeArea(
              child: NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _irA,
                destinations: [
                  for (final (i, s, t) in _destinos)
                    NavigationRailDestination(
                        icon: Icon(i), selectedIcon: Icon(s), label: Text(t)),
                ],
              ),
            ),
            VerticalDivider(width: 1, color: k.bordeVidrio),
            Expanded(
              child: Stack(children: [
                Column(children: [
                  Expanded(child: navigationShell),
                  const AvisoSincronizacion(),
                ]),
                // Vidrín flota sobre todas las pestañas.
                const Positioned.fill(child: BurbujaVidrin(margenInferior: 24)),
              ]),
            ),
          ]),
        ),
      );
    }
    return Scaffold(
      extendBody: true,
      body: Stack(children: [
        FondoCristal(child: navigationShell),
        // Vidrín flota sobre todas las pestañas (arriba de la barra inferior).
        const Positioned.fill(child: BurbujaVidrin()),
      ]),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AvisoSincronizacion(),
          // Barra flotante compacta: cápsula de vidrio centrada (máx. 420 px),
          // solo íconos y el nombre de la pestaña activa.
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 2, 20, 8 + MediaQuery.paddingOf(context).bottom),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(BarraCompacta.radio),
                    boxShadow: k.sombra,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(BarraCompacta.radio),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: k.desenfoque, sigmaY: k.desenfoque),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(BarraCompacta.radio),
                          border: Border.all(color: k.bordeVidrio, width: 1),
                        ),
                        child: MediaQuery.removePadding(
                          context: context,
                          removeBottom: true,
                          child: NavigationBarTheme(
                            data: BarraCompacta.tema(context),
                            child: NavigationBar(
                              height: BarraCompacta.alto,
                              labelBehavior:
                                  NavigationDestinationLabelBehavior.onlyShowSelected,
                              selectedIndex: navigationShell.currentIndex,
                              onDestinationSelected: _irA,
                              destinations: [
                                for (final (i, s, t) in _destinos)
                                  NavigationDestination(
                                      icon: Icon(i), selectedIcon: Icon(s), label: t),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Medidas y estilo de la barra inferior compacta.
class BarraCompacta {
  BarraCompacta._();

  static const double alto = 58;
  static const double radio = 24;

  static NavigationBarThemeData tema(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final base = Theme.of(context).navigationBarTheme;
    return base.copyWith(
      height: alto,
      backgroundColor: Colors.transparent,
      indicatorColor: c.primary.withValues(alpha: 0.16),
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected) ? c.primary : c.onSurfaceVariant,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((s) =>
          (Theme.of(context).textTheme.labelSmall ?? const TextStyle()).copyWith(
            fontSize: 10.5,
            letterSpacing: 0.1,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? c.primary : c.onSurfaceVariant,
          )),
    );
  }
}
