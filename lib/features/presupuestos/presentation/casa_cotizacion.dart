import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fachada.dart';
import '../domain/presupuesto.dart';

/// Traduce una cotización a su casa: la pintura es la del cliente (siempre la
/// misma), las ventanas son sus piezas a escala y la luz es su estado.
class CasaCotizacion {
  CasaCotizacion._();

  static Pintura pintura(Presupuesto p) => Pintura.para(p.clienteNombre.trim().isEmpty ? p.folio : p.clienteNombre);

  /// Pintura por folio, para las listas donde todas son de la misma persona:
  /// folios seguidos quedan de colores distintos.
  static Pintura deFolio(Presupuesto p) {
    final numero = int.tryParse(RegExp(r'(\d+)\D*$').firstMatch(p.folio)?.group(1) ?? '');
    return numero == null ? Pintura.para(p.folio) : Pintura.calle[numero % Pintura.calle.length];
  }

  static LuzVentana luz(EstadoPresupuesto e) => switch (e) {
    EstadoPresupuesto.borrador => LuzVentana.trazo,
    EstadoPresupuesto.pendiente => LuzVentana.apagada,
    EstadoPresupuesto.enviado => LuzVentana.media,
    EstadoPresupuesto.aceptado => LuzVentana.encendida,
    EstadoPresupuesto.rechazado || EstadoPresupuesto.cancelado || EstadoPresupuesto.vencido => LuzVentana.cerrada,
  };

  /// Las piezas como huecos en la pared, con sus medidas reales. Con más de
  /// [maximo] piezas se dibujan las primeras.
  static List<Vano> vanos(Iterable<ElementoPresupuesto> elementos, TipoTrabajo tipo, {int maximo = 8}) {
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

  /// Un hueco: cuántas hojas lleva y si es ventana, puerta, espejo o barandal.
  static Vano vano(double ancho, double alto, TipoTrabajo tipo, {String nombre = ''}) {
    final n = nombre.toLowerCase();
    if (tipo == TipoTrabajo.espejos || n.contains('espejo')) return Vano(ancho, alto, tipo: TipoVano.espejo);
    if (tipo == TipoTrabajo.puertas || n.contains('puerta')) {
      return Vano(ancho, alto, hojas: ancho > 110 ? 2 : 1, tipo: TipoVano.puerta);
    }
    if (tipo == TipoTrabajo.barandales) {
      return Vano(ancho, alto, hojas: (ancho / 100).round().clamp(2, 5), tipo: TipoVano.barandal);
    }
    final hojas = switch (ancho) {
      < 75 => 1,
      < 210 => 2,
      < 330 => 3,
      _ => 4,
    };
    return Vano(ancho, alto, hojas: hojas);
  }
}

/// Pinta [color] solo en la franja de arriba, a la altura de las esquinas.
class _Detras extends StatelessWidget {
  const _Detras({required this.color, required this.child});
  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) => color == null
      ? child
      : Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: CasaEnCalle.radio + 4,
              child: ColoredBox(color: color!),
            ),
            child,
          ],
        );
}

/// Un pedazo de pared con una o varias piezas a escala: la muestra de una
/// pieza en listas y plantillas.
class MuroPieza extends StatelessWidget {
  const MuroPieza({
    super.key,
    required this.vanos,
    required this.pintura,
    this.estado = LuzVentana.apagada,
    this.ancho = 84,
    this.alto = 84,
    this.radio = 20,
  });

  final List<Vano> vanos;
  final Pintura pintura;
  final LuzVentana estado;
  final double ancho;
  final double alto;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: SizedBox(
        width: ancho,
        height: alto,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ColoredBox(
                color: pintura.muro(b),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Ventanas(vanos: vanos, estado: estado, marco: pintura.tinta(b), separacion: 5),
                ),
              ),
            ),
            SizedBox(
              height: alto * 0.14,
              child: ColoredBox(color: pintura.zoclo(b)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Una casa de la calle: la cotización en la lista. Las casas van pegadas una
/// sobre otra, como en un cerro; [detras] es el color que asoma en las
/// esquinas de arriba (el guardapolvo de la casa anterior).
class CasaEnCalle extends StatelessWidget {
  const CasaEnCalle(
    this.p, {
    super.key,
    required this.onTap,
    this.detras,
    this.ultima = false,
    this.nota,
    this.volar = false,
    this.titulo,
    this.soloTitulo = false,
    this.pintura,
    this.luz,
    this.etiqueta,
  });

  final Presupuesto p;
  final VoidCallback onTap;
  final Color? detras;

  /// La última de la calle cierra con esquinas redondas abajo.
  final bool ultima;

  /// Aviso extra en el guardapolvo (por ejemplo, el pago).
  final Widget? nota;

  /// Las ventanas «vuelan» al detalle al abrirla.
  final bool volar;

  /// Texto grande; si no se da, el nombre del cliente.
  final String? titulo;

  /// En la ficha de un cliente el nombre sobra: el importe va arriba.
  final bool soloTitulo;

  /// Pintura propia; si no se da, la del cliente.
  final Pintura? pintura;

  /// Luz y texto propios (por ejemplo, la etapa del trabajo). Si no se dan,
  /// los del estado de la cotización.
  final LuzVentana? luz;
  final String? etiqueta;

  static const double radio = 30;

  /// Arma la calle completa con [lista]. [alTocar] recibe la cotización.
  static List<Widget> calle(
    BuildContext context,
    List<Presupuesto> lista, {
    required void Function(Presupuesto p) alTocar,
    bool volar = false,
  }) => [
    for (var i = 0; i < lista.length; i++)
      CasaEnCalle(
        lista[i],
        volar: volar,
        onTap: () => alTocar(lista[i]),
        detras: i == 0 ? null : CasaCotizacion.pintura(lista[i - 1]).zoclo(Theme.of(context).brightness),
        ultima: i == lista.length - 1,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final pintura = this.pintura ?? CasaCotizacion.pintura(p);
    final muro = pintura.muro(b), tinta = pintura.tinta(b);
    final zoclo = pintura.zoclo(b), tintaZoclo = pintura.tintaZoclo(b);
    final estado = p.estadoEfectivo();
    final luz = this.luz ?? CasaCotizacion.luz(estado);
    final etiqueta = this.etiqueta ?? estado.etiqueta;
    final vanos = CasaCotizacion.vanos(p.elementos, p.tipoTrabajo);
    final nombre = titulo ?? (p.clienteNombre.trim().isEmpty ? 'Sin nombre' : p.clienteNombre);
    Widget ventanas = Ventanas(vanos: vanos, estado: luz, marco: tinta, separacion: 7);
    if (volar) ventanas = Hero(tag: 'casa_${p.id}', child: ventanas);
    // Con letra grande en el teléfono la casa crece, no se corta el texto.
    final escala = Espacios.escala(context);
    // Los nombres largos bajan a dos renglones en vez de cortarse.
    final angosto = (MediaQuery.sizeOf(context).width / 390).clamp(0.7, 1.0);
    final largo = !soloTitulo && nombre.length * escala > 13.5 * angosto;
    return Semantics(
      button: true,
      label: '$nombre, ${p.tipoTrabajo.etiqueta}, ${Dinero.formatear(p.totalCentavos)}, $etiqueta, ${p.folio}',
      child: PressableScale(
        onTap: onTap,
        escala: 0.985,
        // Detrás de las esquinas de arriba asoma la casa anterior; abajo, la
        // página.
        child: _Detras(
          color: detras,
          child: Material(
            color: muro,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(radio),
              bottom: ultima ? const Radius.circular(radio) : Radius.zero,
            ),
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: (soloTitulo ? 112 : (largo ? 150 : 136)) * escala,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 11,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombre,
                                  maxLines: largo ? 2 : 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: (soloTitulo ? t.headlineLarge : (largo ? t.titleLarge : t.headlineSmall))
                                      ?.copyWith(color: tinta, height: largo ? 1.0 : null),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${p.tipoTrabajo.etiqueta}, ${Fechas.cercana(p.fecha).toLowerCase()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall?.copyWith(color: tinta, fontWeight: FontWeight.w500),
                                ),
                                if (!soloTitulo) ...[
                                  const Spacer(),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      Dinero.formatear(p.totalCentavos),
                                      maxLines: 1,
                                      style: t.headlineLarge?.copyWith(color: tinta, fontSize: 38),
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(flex: 10, child: ventanas),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    color: zoclo,
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 7),
                    child: Row(
                      children: [
                        PuntoLuz(estado: luz, marco: tintaZoclo, tam: 15),
                        const SizedBox(width: 9),
                        Text(etiqueta, style: t.titleSmall?.copyWith(color: tintaZoclo)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child:
                                nota ??
                                Text(
                                  p.folio,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall?.copyWith(color: tintaZoclo, fontWeight: FontWeight.w500),
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
