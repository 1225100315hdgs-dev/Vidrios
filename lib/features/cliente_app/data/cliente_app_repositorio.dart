import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../../configuracion/domain/configuracion_negocio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../puntos/domain/puntos.dart';

/// Lo que ve un cliente con cuenta: SOLO lo de su ficha. Todas las consultas
/// filtran por su clienteId (firestore.rules rechaza cualquier otra) y se
/// ordenan aquí para no necesitar índices nuevos.
class ClienteAppRepositorio {
  ClienteAppRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  bool get _listo => _sesion.esCliente && _sesion.negocioId != null;

  /// Sus cotizaciones, más recientes primero. Los borradores no se muestran:
  /// el cliente solo ve lo que la vidriería ya le preparó.
  Stream<List<Presupuesto>> misCotizaciones() {
    if (!_listo) return Stream.value(const []);
    return _rutas
        .presupuestos(_sesion.negocioId!)
        .where('clienteId', isEqualTo: _sesion.clienteId)
        .snapshots()
        .map((s) => ordenarParaCliente(
            [for (final d in s.docs) Presupuesto.desdeMapa(d.id, d.data())]));
  }

  /// Sus movimientos de puntos, más recientes primero.
  Stream<List<MovimientoPuntos>> misPuntos() {
    if (!_listo) return Stream.value(const []);
    return _rutas
        .puntos(_sesion.negocioId!)
        .where('clienteId', isEqualTo: _sesion.clienteId)
        .snapshots()
        .map((s) => [
              for (final d in s.docs) MovimientoPuntos.desdeMapa(d.id, d.data())
            ]..sort((a, b) => b.fecha.compareTo(a.fecha)));
  }

  /// Quita borradores y ordena: primero las que esperan respuesta del
  /// cliente, luego el resto por fecha (más reciente primero).
  static List<Presupuesto> ordenarParaCliente(List<Presupuesto> lista,
      [DateTime? ahora]) {
    final visibles = [
      for (final p in lista)
        if (p.estado != EstadoPresupuesto.borrador) p
    ];
    int peso(Presupuesto p) => esperaRespuesta(p, ahora) ? 0 : 1;
    visibles.sort((a, b) {
      final c = peso(a).compareTo(peso(b));
      return c != 0 ? c : b.fecha.compareTo(a.fecha);
    });
    return visibles;
  }

  /// La cotización espera que el cliente la acepte o rechace.
  static bool esperaRespuesta(Presupuesto p, [DateTime? ahora]) {
    final e = p.estadoEfectivo(ahora);
    return e == EstadoPresupuesto.pendiente || e == EstadoPresupuesto.enviado;
  }

  /// Precio de referencia que ve el cliente en el catálogo: el del catálogo
  /// más el cargo general y el IVA del negocio (como en la cotización), a
  /// pesos completos. Nunca se usa el costo de compra.
  static int precioPublico(int precioCentavos, ConfiguracionNegocio c) {
    var v = precioCentavos * (1 + c.margenPct / 100);
    if (c.aplicaIva) v *= 1 + c.ivaPct / 100;
    return (v / 100).ceil() * 100;
  }

  /// Trabajos en marcha o terminados: cotizaciones aprobadas.
  static List<Presupuesto> trabajos(List<Presupuesto> lista) => [
        for (final p in lista)
          if (p.estado == EstadoPresupuesto.aceptado) p
      ];
}

final clienteAppRepositorioProvider = Provider<ClienteAppRepositorio>((ref) =>
    ClienteAppRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)));

final misCotizacionesProvider = StreamProvider<List<Presupuesto>>(
    (ref) => ref.watch(clienteAppRepositorioProvider).misCotizaciones());

final misPuntosProvider = StreamProvider<List<MovimientoPuntos>>(
    (ref) => ref.watch(clienteAppRepositorioProvider).misPuntos());
