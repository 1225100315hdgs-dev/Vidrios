import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/agenda/presentation/agenda_pantalla.dart';
import '../../features/agenda/presentation/visita_form_pantalla.dart';
import '../../features/auth/presentation/estado_cuenta_pantalla.dart';
import '../../features/auth/presentation/login_pantalla.dart';
import '../../features/auth/presentation/recuperar_pantalla.dart';
import '../../features/auth/presentation/registro_pantalla.dart';
import '../../features/catalogo/presentation/catalogo_form_pantallas.dart';
import '../../features/cliente_app/presentation/cliente_cotizacion_pantalla.dart';
import '../../features/cliente_app/presentation/cliente_inicio_pantalla.dart';
import '../../features/cobros/presentation/cobros_pantalla.dart';
import '../../features/firma/presentation/firma_pantalla.dart';
import '../../features/inventario/presentation/inventario_pantalla.dart';
import '../../features/reportes/presentation/reportes_pantalla.dart';
import '../../features/taller/presentation/optimizador_pantalla.dart';
import '../../features/catalogo/presentation/catalogo_pantalla.dart';
import '../../features/catalogo/presentation/producto_pantalla.dart';
import '../../features/clientes/presentation/cliente_detalle_pantalla.dart';
import '../../features/clientes/presentation/cliente_form_pantalla.dart';
import '../../features/configuracion/presentation/configuracion_pantalla.dart';
import '../../features/cuenta/presentation/mi_cuenta_pantalla.dart';
import '../../features/galeria/presentation/galeria_pantalla.dart';
import '../../features/galeria/presentation/trabajo_nuevo_pantalla.dart';
import '../../features/galeria/presentation/trabajo_pantalla.dart';
import '../../features/herramientas/domain/medicion_foto.dart';
import '../../features/herramientas/presentation/asistente_pantalla.dart';
import '../../features/herramientas/presentation/guia_cuidados_pantalla.dart';
import '../../features/herramientas/presentation/herramientas_pantalla.dart';
import '../../features/herramientas/presentation/medir_foto_pantalla.dart';
import '../../features/herramientas/presentation/mensajes_rapidos_pantalla.dart';
import '../../features/herramientas/presentation/simulador_pantalla.dart';
import '../../features/ia/presentation/asistente_ia_pantalla.dart';
import '../../features/ia/presentation/cotizar_voz_pantalla.dart';
import '../../features/ia/presentation/leer_hoja_ia_pantalla.dart';
import '../../features/inicio/presentation/inicio_pantalla.dart';
import '../../features/inicio/presentation/shell_principal.dart';
import '../../features/legal/presentation/legal_pantalla.dart';
import '../../features/mas/presentation/mas_pantalla.dart';
import '../../features/metas/presentation/metas_widgets.dart';
import '../../features/presupuestos/presentation/presupuesto_detalle_pantalla.dart';
import '../../features/puntos/presentation/puntos_cliente_pantalla.dart';
import '../../features/puntos/presentation/puntos_pantalla.dart';
import '../../features/presupuestos/presentation/presupuesto_flujo_pantalla.dart';
import '../../features/presupuestos/presentation/presupuestos_pantalla.dart';
import '../../features/presupuestos/presentation/vista_previa_pantalla.dart';
import '../../features/splash/presentation/splash_pantalla.dart';
import '../../features/trabajo/presentation/trabajos_pantalla.dart';
import '../../features/usuarios/presentation/usuarios_pantalla.dart';
import '../sesion/sesion.dart';
import 'redireccion.dart';
import 'rutas.dart';

final _raiz = GlobalKey<NavigatorState>(debugLabel: 'raiz');

/// Router con protección de rutas por sesión y rol.
final routerProvider = Provider<GoRouter>((ref) {
  final sesionActual = ValueNotifier<Sesion>(Sesion.cargando);
  ref.listen<AsyncValue<Sesion>>(
    sesionProvider,
    (_, siguiente) => sesionActual.value = siguiente.value ?? Sesion.cargando,
    fireImmediately: true,
  );

  // Pantallas que se abren encima del menú inferior (pantalla completa).
  GoRoute completa(String path, Widget Function(GoRouterState s) pantalla) =>
      GoRoute(
        path: path,
        parentNavigatorKey: _raiz,
        builder: (context, state) => pantalla(state),
      );

  final router = GoRouter(
    navigatorKey: _raiz,
    initialLocation: Rutas.splash,
    refreshListenable: sesionActual,
    redirect: (context, state) => calcularRedireccion(
      sesion: sesionActual.value,
      ubicacion: state.matchedLocation,
    ),
    errorBuilder: (context, state) => _RutaNoEncontrada(ruta: state.uri.path),
    routes: [
      GoRoute(path: Rutas.splash, builder: (_, _) => const SplashPantalla()),
      GoRoute(path: Rutas.login, builder: (_, _) => const LoginPantalla()),
      GoRoute(path: Rutas.registro, builder: (_, _) => const RegistroPantalla()),
      GoRoute(
          path: Rutas.invitacion,
          builder: (_, _) => const RegistroPantalla(conCodigo: true)),
      GoRoute(path: Rutas.recuperar, builder: (_, _) => const RecuperarPantalla()),
      GoRoute(
          path: Rutas.privacidad,
          builder: (_, _) =>
              const LegalPantalla(documento: DocumentoLegal.privacidad)),
      GoRoute(
          path: Rutas.terminos,
          builder: (_, _) => const LegalPantalla(documento: DocumentoLegal.terminos)),
      GoRoute(
          path: Rutas.estadoCuenta, builder: (_, _) => const EstadoCuentaPantalla()),
      // Clientes y galería: pantallas completas fuera del menú inferior.
      // ("nuevo" va antes de ":id" para que no se confunda con un id).
      // App del cliente.
      completa(Rutas.clienteInicio, (_) => const ClienteInicioPantalla()),
      completa(Rutas.clienteCuenta, (_) => const MiCuentaPantalla()),
      completa('${Rutas.clienteInicio}/:id',
          (s) => ClienteCotizacionPantalla(presupuestoId: s.pathParameters['id']!)),
      completa('${Rutas.clienteInicio}/:id/firmar',
          (s) => FirmaPantalla(presupuestoId: s.pathParameters['id']!)),
      completa(Rutas.clienteNuevo, (_) => const ClienteFormPantalla()),
      completa('/clientes/:id',
          (s) => ClienteDetallePantalla(clienteId: s.pathParameters['id']!)),
      completa('/clientes/:id/editar',
          (s) => ClienteFormPantalla(clienteId: s.pathParameters['id'])),
      completa('/clientes/:id/puntos',
          (s) => PuntosClientePantalla(clienteId: s.pathParameters['id']!)),
      completa(Rutas.agenda,
          (s) => AgendaPantalla(visitaId: s.uri.queryParameters['visita'])),
      completa('${Rutas.agenda}/nueva', (s) => VisitaFormPantalla(
            fechaInicial: DateTime.tryParse(s.uri.queryParameters['fecha'] ?? ''),
            clienteId: s.uri.queryParameters['cliente'],
          )),
      completa('${Rutas.agenda}/:id/editar',
          (s) => VisitaFormPantalla(visitaId: s.pathParameters['id'])),
      completa(Rutas.trabajos, (_) => const TrabajosPantalla()),
      completa(Rutas.metas, (_) => const MetasPantalla()),
      completa(Rutas.puntos, (_) => const PuntosPantalla()),
      completa(Rutas.inventario, (_) => const InventarioPantalla()),
      completa(Rutas.cobros, (_) => const CobrosPantalla()),
      completa('/firma/:id', (s) => FirmaPantalla(presupuestoId: s.pathParameters['id']!)),
      completa('/cortes/:id', (s) => OptimizadorPantalla(presupuestoId: s.pathParameters['id']!)),
      completa(Rutas.galeria, (_) => const GaleriaPantalla()),
      completa(Rutas.galeriaNuevo, (_) => const TrabajoNuevoPantalla()),
      completa('/galeria/:id',
          (s) => TrabajoPantalla(trabajoId: s.pathParameters['id']!)),
      completa(Rutas.herramientas, (_) => const HerramientasPantalla()),
      completa(Rutas.asistenteIA,
          (s) => AsistenteIAPantalla(pregunta: s.uri.queryParameters['q'])),
      completa(Rutas.leerHojaIA, (_) => const LeerHojaIAPantalla()),
      completa(Rutas.cotizarVoz, (_) => const CotizarVozPantalla()),
      completa(Rutas.simulador, (_) => const SimuladorPantalla()),
      completa(Rutas.medirFoto, (_) => const MedirFotoPantalla()),
      completa(Rutas.asistente, (_) => const AsistentePantalla()),
      completa(Rutas.cuidados, (_) => const GuiaCuidadosPantalla()),
      completa(Rutas.mensajes,
          (s) => MensajesRapidosPantalla(clienteId: s.uri.queryParameters['cliente'])),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ShellPrincipal(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Rutas.inicio, builder: (_, _) => const InicioPantalla()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Rutas.catalogo,
              builder: (_, _) => const CatalogoPantalla(),
              routes: [
                completa('producto/:id',
                    (s) => ProductoPantalla(materialId: s.pathParameters['id']!)),
                completa('editar/material/:id', (s) =>
                    MaterialFormPantalla(materialId: s.pathParameters['id']!)),
                completa('editar/accesorio/:id', (s) =>
                    AccesorioFormPantalla(accesorioId: s.pathParameters['id']!)),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Rutas.presupuestos,
              builder: (_, s) =>
                  PresupuestosPantalla(vista: s.uri.queryParameters['vista']),
              routes: [
                completa('nuevo', (s) {
                  final q = s.uri.queryParameters;
                  if (q['desde'] != null || q['cliente'] != null) {
                    return PresupuestoNuevoDesdePantalla(
                        desdeId: q['desde'], clienteId: q['cliente']);
                  }
                  return PresupuestoFlujoPantalla(
                      materialInicialId: q['material'],
                      nombreClienteInicial: q['nombre'],
                      telefonoClienteInicial: q['telefono'],
                      medidasIniciales: MedicionFoto.leerParametro(q['medidas']));
                }),
                completa(':id', (s) =>
                    PresupuestoDetallePantalla(presupuestoId: s.pathParameters['id']!)),
                completa(':id/editar', (s) =>
                    PresupuestoEditarPantalla(presupuestoId: s.pathParameters['id']!)),
                completa(':id/vista-previa', (s) =>
                    VistaPreviaPantalla(presupuestoId: s.pathParameters['id']!)),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Rutas.mas,
              builder: (_, _) => const MasPantalla(),
              routes: [
                completa('usuarios', (_) => const UsuariosPantalla()),
                completa('configuracion', (_) => const ConfiguracionPantalla()),
                completa('cuenta', (_) => const MiCuentaPantalla()),
                completa('reportes', (_) => const ReportesPantalla()),
              ],
            ),
          ]),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    sesionActual.dispose();
  });
  return router;
});

class _RutaNoEncontrada extends StatelessWidget {
  const _RutaNoEncontrada({required this.ruta});
  final String ruta;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Página no encontrada')),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.search_off, size: 64),
            const SizedBox(height: 12),
            Text('La ruta "$ruta" no existe.'),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () => context.go(Rutas.inicio),
                child: const Text('Ir al inicio')),
          ]),
        ),
      );
}
