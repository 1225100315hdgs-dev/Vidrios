import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/firebase/estado_sincronizacion.dart';
import '../../../core/notificaciones/ajustes_notificaciones.dart';
import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../../core/widgets/barra_inferior.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../agenda/data/visitas_repositorio.dart';
import '../../ia/presentation/burbuja_vidrin.dart';
import '../../agenda/domain/visita.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';

/// Contenedor de las 4 secciones: Inicio, Catálogo, Cotizaciones y Ajustes.
/// Cada sección conserva su propia pila (StatefulShellRoute). En teléfono usa
/// NavigationBar inferior de vidrio; en tableta (≥ 840 px), NavigationRail.
///
/// El botón «atrás» del teléfono: en Catálogo, Cotizaciones o Ajustes regresa
/// a Inicio; en Inicio pide tocar otra vez para salir, así la app no se cierra
/// por accidente.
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

  /// Pagos: avisa al momento cuando algo cambia. Al administrador, cuando un
  /// cliente avisa que pagó; al cliente, cuando la vidriería confirma (o no
  /// encuentra) su pago. Lo ya visto se guarda en el teléfono, así que también
  /// avisa de lo que cambió mientras la app estaba cerrada.
  void _revisarPagos(List<AvisoPago> pagos) {
    final sesion = ref.read(sesionActualProvider);
    final prefs = ref.read(preferenciasProvider);
    if (prefs == null || sesion.negocioId == null) return;
    final clave = 'pagos_vistos_${sesion.negocioId}_${sesion.uid}';
    final guardado = prefs.getString(clave);
    Map<String, String> vistos = {};
    if (guardado != null) {
      try {
        vistos = Map<String, String>.from(jsonDecode(guardado) as Map);
      } catch (_) {}
    }
    final (cambios, nuevo) = CambiosPago.detectar(vistos, pagos);
    if (cambios.isEmpty && guardado != null) return;
    prefs.setString(clave, jsonEncode(nuevo));
    // La primera vez solo se toma nota: no se avisa de pagos viejos.
    if (guardado == null) return;
    final cotizaciones = ref.read(presupuestosProvider).value ?? const <Presupuesto>[];
    for (final c in cambios) {
      final a = c.aviso;
      final nombre = cotizaciones.where((p) => p.id == a.presupuestoId).firstOrNull?.clienteNombre ?? 'Un cliente';
      String? titulo;
      String? cuerpo;
      if (sesion.esAdmin && a.estado == EstadoPago.avisado) {
        titulo = 'Pago por revisar';
        cuerpo = '$nombre avisó que pagó ${Dinero.formatear(a.montoCentavos)} · ${a.folio}';
      } else if (!sesion.esAdmin && a.estado == EstadoPago.confirmado) {
        titulo = 'Pago confirmado';
        cuerpo = a.restaCentavos == 0
            ? 'Recibimos ${Dinero.formatear(a.montoCentavos)} de ${a.folio}. Tu trabajo está pagado.'
            : 'Recibimos ${Dinero.formatear(a.montoCentavos)} de ${a.folio}. Resta ${Dinero.formatear(a.restaCentavos)}.';
      } else if (!sesion.esAdmin && a.estado == EstadoPago.rechazado) {
        titulo = 'Revisa tu pago';
        cuerpo = 'La vidriería no encontró tu pago de ${a.folio}: ${a.nota}';
      }
      if (titulo == null || cuerpo == null) continue;
      Notificaciones.instancia
          .avisoPago(titulo: titulo, cuerpo: cuerpo, presupuestoId: a.presupuestoId)
          .catchError((Object _) {});
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text('$titulo: $cuerpo'),
            duration: const Duration(seconds: 6),
            action: SnackBarAction(label: 'Ver', onPressed: () => _abrir(a.presupuestoId)),
          ),
        );
      }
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

  DateTime? _ultimoAtras;

  /// Atrás en la raíz de una pestaña: si no es Inicio, va a Inicio; en Inicio,
  /// un segundo toque en menos de 2 segundos cierra la app.
  void _alRegresar(bool didPop, Object? _) {
    if (didPop || !mounted) return;
    if (navigationShell.currentIndex != 0) {
      navigationShell.goBranch(0);
      return;
    }
    final ahora = DateTime.now();
    final previo = _ultimoAtras;
    if (previo != null && ahora.difference(previo) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _ultimoAtras = ahora;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        key: Key('aviso_salir'),
        content: Text('Toca «atrás» otra vez para salir'),
        duration: Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _alRegresar,
      child: _contenido(context),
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
    // Pagos en vivo: el administrador ve todos; el cliente, los suyos.
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    ref.listen(esAdmin ? pagosTodosProvider : misPagosProvider, (_, s) {
      final lista = s.value;
      if (lista != null) _revisarPagos(lista);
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
          child: Row(
            children: [
              SafeArea(
                child: NavigationRail(
                  leading: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FloatingActionButton(
                      key: const Key('barra_accion_central'),
                      heroTag: 'rail_nueva',
                      tooltip: 'Nueva cotización',
                      onPressed: () => context.push(Rutas.presupuestoNuevo),
                      child: const Icon(Icons.add_rounded),
                    ),
                  ),
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _irA,
                  destinations: [
                    for (final (i, s, t) in _destinos)
                      NavigationRailDestination(icon: Icon(i), selectedIcon: Icon(s), label: Text(t)),
                  ],
                ),
              ),
              VerticalDivider(width: 1, color: k.bordeVidrio),
              Expanded(
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: _TransicionPestana(
                            indice: navigationShell.currentIndex,
                            child: navigationShell,
                          ),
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
          FondoCristal(
            child: _TransicionPestana(
              indice: navigationShell.currentIndex,
              child: navigationShell,
            ),
          ),
          // Vidrín flota sobre todas las pestañas (arriba de la barra inferior).
          const Positioned.fill(child: BurbujaVidrin()),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AvisoSincronizacion(),
          // Barra flotante compacta: la pestaña activa muestra ícono y nombre.
          BarraInferior(
            indice: navigationShell.currentIndex,
            alElegir: _irA,
            // Cotizar está siempre a un toque, en medio de la barra.
            accionCentral: () => context.push(Rutas.presupuestoNuevo),
            destinos: [for (final (i, s, t) in _destinos) DestinoBarra(i, s, t)],
          ),
        ],
      ),
    );
  }
}

/// Al cambiar de pestaña, el contenido aparece con un desvanecido y un leve
/// deslizamiento hacia arriba. No recrea las pantallas: cada pestaña conserva
/// su estado y su scroll.
class _TransicionPestana extends StatefulWidget {
  const _TransicionPestana({required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  State<_TransicionPestana> createState() => _TransicionPestanaState();
}

class _TransicionPestanaState extends State<_TransicionPestana>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final Animation<double> _curva =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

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
    return AnimatedBuilder(
      animation: _curva,
      child: widget.child,
      builder: (context, child) {
        final v = _curva.value;
        return Opacity(
          opacity: 0.35 + 0.65 * v,
          child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child),
        );
      },
    );
  }
}
