import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/pieza.dart';
import '../domain/presupuesto.dart';

/// Traduce una cotización a lo que se ve en el showroom: sus piezas en 3D, el
/// color de su canto y cuánto lleva avanzado.
class PiezasCotizacion {
  PiezasCotizacion._();

  /// Color del canto según el estado.
  static Color canto(EstadoPresupuesto e, Showroom k) => tono(e, k).canto;

  static Tono tono(EstadoPresupuesto e, Showroom k) => switch (e) {
    EstadoPresupuesto.borrador => k.neutro,
    EstadoPresupuesto.pendiente => k.advertencia,
    EstadoPresupuesto.enviado => k.info,
    EstadoPresupuesto.aceptado => k.exito,
    EstadoPresupuesto.rechazado => k.peligro,
    EstadoPresupuesto.cancelado => k.neutro,
    EstadoPresupuesto.vencido => k.peligro,
  };

  /// Qué tanto del canto está pintado: del borrador a la aprobación.
  static double avance(EstadoPresupuesto e) => switch (e) {
    EstadoPresupuesto.borrador => 0.14,
    EstadoPresupuesto.pendiente => 0.30,
    EstadoPresupuesto.enviado => 0.62,
    _ => 1,
  };

  /// Las piezas con sus medidas reales. Con más de [maximo] se muestran las
  /// primeras.
  static List<Vano> vanos(Iterable<ElementoPresupuesto> elementos, TipoTrabajo tipo, {int maximo = 6}) {
    final lista = <Vano>[];
    for (final e in elementos) {
      if (e.anchoCm <= 0 || e.altoCm <= 0) continue;
      final v = vano(e.anchoCm, e.altoCm, tipo, nombre: '${e.nombre} ${e.materialNombre} ${e.tipoVidrio}');
      for (var i = 0; i < e.cantidad && lista.length < maximo; i++) {
        lista.add(v);
      }
      if (lista.length >= maximo) break;
    }
    return lista;
  }

  /// La pieza que representa a toda la cotización: la más grande, o una
  /// típica de su tipo de trabajo si todavía no tiene medidas.
  static Vano principal(Presupuesto p) {
    final lista = vanos(p.elementos, p.tipoTrabajo, maximo: 24);
    if (lista.isEmpty) return tipica(p.tipoTrabajo);
    return lista.reduce((a, b) => b.ancho * b.alto > a.ancho * a.alto ? b : a);
  }

  /// Una pieza de muestra de cada tipo de trabajo.
  static Vano tipica(TipoTrabajo t) => switch (t) {
    TipoTrabajo.ventanas => const Vano(150, 120, hojas: 2),
    TipoTrabajo.puertas => const Vano(90, 210, tipo: TipoVano.puerta),
    TipoTrabajo.canceles => const Vano(120, 190, hojas: 2, tipo: TipoVano.cancel),
    TipoTrabajo.espejos => const Vano(90, 120, tipo: TipoVano.espejo),
    TipoTrabajo.domos => const Vano(150, 100, tipo: TipoVano.domo),
    TipoTrabajo.barandales => const Vano(200, 100, hojas: 2, tipo: TipoVano.barandal),
    TipoTrabajo.vitrinas => const Vano(100, 180, tipo: TipoVano.vitrina),
    TipoTrabajo.divisiones => const Vano(260, 240, hojas: 3, tipo: TipoVano.division),
    TipoTrabajo.otros => const Vano(100, 100, tipo: TipoVano.hoja),
  };

  /// Cómo se ve una pieza: cuántas hojas lleva y si es ventana, puerta,
  /// espejo, barandal…
  static Vano vano(double ancho, double alto, TipoTrabajo tipo, {String nombre = ''}) {
    final n = nombre.toLowerCase();
    if (tipo == TipoTrabajo.espejos || n.contains('espejo')) return Vano(ancho, alto, tipo: TipoVano.espejo);
    if (tipo == TipoTrabajo.canceles || n.contains('cancel')) {
      return ancho >= 75
          ? Vano(ancho, alto, hojas: 2, tipo: TipoVano.cancel)
          : Vano(ancho, alto, tipo: TipoVano.puerta);
    }
    if (tipo == TipoTrabajo.puertas || n.contains('puerta')) {
      return Vano(ancho, alto, hojas: ancho > 110 ? 2 : 1, tipo: TipoVano.puerta);
    }
    if (tipo == TipoTrabajo.barandales || n.contains('barandal')) {
      return Vano(ancho, alto, hojas: (ancho / 95).round().clamp(1, 5), tipo: TipoVano.barandal);
    }
    if (tipo == TipoTrabajo.domos || n.contains('domo')) return Vano(ancho, alto, tipo: TipoVano.domo);
    if (tipo == TipoTrabajo.vitrinas || n.contains('vitrina')) return Vano(ancho, alto, tipo: TipoVano.vitrina);
    if (tipo == TipoTrabajo.divisiones) return Vano(ancho, alto, tipo: TipoVano.division);
    if (tipo == TipoTrabajo.otros && !n.contains('ventana')) return Vano(ancho, alto, tipo: TipoVano.hoja);
    final hojas = switch (ancho) {
      < 75 => 1,
      < 210 => 2,
      < 330 => 3,
      _ => 4,
    };
    return Vano(ancho, alto, hojas: hojas);
  }

  /// «Ventanas, 3 piezas»
  static String resumen(Presupuesto p) {
    final n = p.elementos.fold<int>(0, (s, e) => s + e.cantidad);
    final tipo = p.tipoTrabajo.etiqueta;
    return switch (n) {
      0 => tipo,
      1 => '$tipo, 1 pieza',
      _ => '$tipo, $n piezas',
    };
  }
}

/// Una cotización en la lista: su pieza en 3D, de quién es, cuánto y, en el
/// canto de la hoja, en qué va.
class TarjetaCotizacion extends StatelessWidget {
  const TarjetaCotizacion(
    this.p, {
    super.key,
    required this.onTap,
    this.titulo,
    this.detalle,
    this.nota,
    this.volar = false,
    this.tono,
    this.avance,
    this.etiqueta,
  });

  final Presupuesto p;
  final VoidCallback onTap;

  /// Si no se da, el nombre del cliente.
  final String? titulo;

  /// Si no se da, el tipo de trabajo, cuántas piezas y la fecha.
  final String? detalle;

  /// Aviso extra debajo (por ejemplo, el pago).
  final Widget? nota;

  /// La pieza «vuela» al detalle al abrirla.
  final bool volar;

  /// Estado propio (por ejemplo, la etapa del trabajo). Si no se da, el de la
  /// cotización.
  final Tono? tono;
  final double? avance;
  final String? etiqueta;

  /// Las tarjetas de [lista], una debajo de otra. [alTocar] recibe la
  /// cotización.
  static List<Widget> lista(
    List<Presupuesto> lista, {
    required void Function(Presupuesto p) alTocar,
    bool volar = false,
  }) => [
    for (final (i, p) in lista.indexed) ...[
      if (i > 0) const SizedBox(height: AppTheme.hueco),
      TarjetaCotizacion(p, volar: volar, onTap: () => alTocar(p)),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final estado = p.estadoEfectivo();
    final tono = this.tono ?? PiezasCotizacion.tono(estado, k);
    final etiqueta = this.etiqueta ?? estado.etiqueta;
    final nombre = titulo ?? (p.clienteNombre.trim().isEmpty ? 'Sin nombre' : p.clienteNombre);
    final linea = detalle ?? '${PiezasCotizacion.resumen(p)}, ${Fechas.cercana(p.fecha).toLowerCase()}';
    final escala = Espacios.escala(context);
    final angosto = MediaQuery.sizeOf(context).width < 350;
    final anchoPieza = angosto ? 88.0 : 112.0;
    Widget pieza = MuestraPieza(PiezasCotizacion.principal(p), luz: k.tinta, ancho: anchoPieza, alto: 108);
    if (volar) pieza = Hero(tag: 'pieza_${p.id}', child: pieza);
    return Semantics(
      button: true,
      label: '$nombre, $linea, ${Dinero.formatear(p.totalCentavos)}, $etiqueta, ${p.folio}',
      child: Hoja(
        padding: EdgeInsets.zero,
        canto: tono.canto,
        avance: avance ?? PiezasCotizacion.avance(estado),
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // La pieza está en la sala: el fondo se desvanece hacia la hoja.
              Container(
                width: anchoPieza,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [k.fondoAlto, k.fondoAlto.withValues(alpha: 0.7), k.fondoAlto.withValues(alpha: 0)],
                    stops: const [0, 0.55, 1],
                  ),
                ),
                child: Center(child: pieza),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(angosto ? 6 : 10, 14, 16, 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        maxLines: escala > 1.15 ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium?.copyWith(height: 1.25),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        linea,
                        maxLines: escala > 1.15 ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: k.tenue),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                Dinero.formatear(p.totalCentavos),
                                maxLines: 1,
                                style: t.headlineMedium?.copyWith(fontSize: 21),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          EtiquetaEstado(etiqueta, color: tono.canto),
                        ],
                      ),
                      if (nota != null) Padding(padding: const EdgeInsets.only(top: 6), child: nota),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
