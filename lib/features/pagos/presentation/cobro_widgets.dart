import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fachada.dart';
import '../../metas/domain/metas.dart';
import '../data/pagos_repositorio.dart';
import '../domain/pago.dart';

/// Piezas visuales compartidas de Cobros y de las tarjetas de pago: tablero
/// de lo cobrado, etiquetas de estado, opciones grandes para tocar, tarjeta
/// de transferencia, avance de lo pagado y la burbuja de WhatsApp.

/// Tablero de arriba en Cobros: lo cobrado en el mes en letra de barda y, en
/// el guardapolvo, lo que falta por revisar y por cobrar.
class TarjetaResumenCobros extends ConsumerWidget {
  const TarjetaResumenCobros({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final b = Theme.of(context).brightness;
    final ahora = DateTime.now();
    final pagos = ref.watch(pagosTodosProvider).value ?? const <AvisoPago>[];
    final r = ResumenCobros.calcular(pagos, ahora);
    const pintura = Pintura.nopal;
    final tinta = pintura.tinta(b), tintaZoclo = pintura.tintaZoclo(b);
    return ClipRRect(
      key: const Key('cobros_resumen'),
      borderRadius: BorderRadius.circular(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: pintura.muro(b),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cobrado en ${Metas.nombreMes(ahora)}', style: t.titleMedium?.copyWith(color: tinta)),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: r.cobradoMesCentavos.toDouble()),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) =>
                          Text(Dinero.formatear(v.round()), style: t.displayMedium?.copyWith(color: tinta)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.pagosMes == 1 ? '1 pago confirmado este mes' : '${r.pagosMes} pagos confirmados este mes',
                    style: t.bodyMedium?.copyWith(color: tinta),
                  ),
                ],
              ),
            ),
          ),
          ColoredBox(
            color: pintura.zoclo(b),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Dato(
                      titulo: 'Por revisar',
                      valor: Dinero.formatear(r.porRevisarCentavos),
                      detalle: r.porRevisar == 1 ? '1 aviso' : '${r.porRevisar} avisos',
                      tinta: tintaZoclo,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _Dato(
                      titulo: 'Por cobrar',
                      valor: Dinero.formatear(r.porCobrarCentavos),
                      detalle: 'Resto de anticipos',
                      tinta: tintaZoclo,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.titulo, required this.valor, required this.detalle, required this.tinta});
  final String titulo;
  final String valor;
  final String detalle;
  final Color tinta;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: t.labelLarge?.copyWith(color: tinta)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(valor, style: t.headlineSmall?.copyWith(color: tinta)),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(detalle, style: t.bodySmall?.copyWith(color: tinta)),
        ),
      ],
    );
  }
}

/// Pastilla de estado con ícono: "Por revisar", "Confirmado", "Activa"...
class EtiquetaEstado extends StatelessWidget {
  const EtiquetaEstado({super.key, required this.texto, required this.icono, required this.tono});
  final String texto;
  final IconData icono;
  final Tono tono;

  static Tono tonoDe(BuildContext context, EstadoPago e) {
    final k = FachadaTheme.of(context);
    return switch (e) {
      EstadoPago.avisado => k.advertencia,
      EstadoPago.confirmado => k.exito,
      EstadoPago.rechazado => k.peligro,
    };
  }

  static IconData iconoDe(EstadoPago e) => switch (e) {
    EstadoPago.avisado => Icons.hourglass_top_rounded,
    EstadoPago.confirmado => Icons.verified_rounded,
    EstadoPago.rechazado => Icons.error_rounded,
  };

  factory EtiquetaEstado.pago(BuildContext context, EstadoPago e) =>
      EtiquetaEstado(texto: e.etiqueta, icono: iconoDe(e), tono: tonoDe(context, e));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 5, 12, 5),
      decoration: ShapeDecoration(color: tono.fondo, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 15, color: tono.contenido),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.labelMedium?.copyWith(color: tono.contenido, fontWeight: FontWeight.w700, height: 1.15),
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta de cómo va el pago en las listas de cotizaciones.
class EtiquetaPago extends StatelessWidget {
  const EtiquetaPago(this.situacion, {super.key});
  final SituacionPago situacion;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final (tono, icono) = switch (situacion) {
      SituacionPago.porRevisar => (k.advertencia, Icons.hourglass_top_rounded),
      SituacionPago.anticipo => (k.info, Icons.pie_chart_rounded),
      SituacionPago.pagado => (k.exito, Icons.verified_rounded),
      SituacionPago.rechazado => (k.peligro, Icons.error_rounded),
    };
    return EtiquetaEstado(
      key: Key('etiqueta_pago_${situacion.name}'),
      texto: situacion.etiqueta,
      icono: icono,
      tono: tono,
    );
  }
}

/// Opción grande para tocar (recoger/instalación, anticipo/total, tarjeta/
/// transferencia). La elegida se pinta de tinta.
class OpcionTarjeta extends StatelessWidget {
  const OpcionTarjeta({
    super.key,
    required this.icono,
    required this.titulo,
    required this.seleccionada,
    required this.onTap,
    this.subtitulo,
  });
  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final tinta = seleccionada ? k.sobreTinta : c.onSurface;
    return Semantics(
      selected: seleccionada,
      button: true,
      child: Material(
        color: seleccionada ? k.tinta : c.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
            child: Row(
              children: [
                Icon(icono, color: tinta),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: t.titleSmall?.copyWith(color: tinta)),
                      if (subtitulo != null) Text(subtitulo!, style: t.bodySmall?.copyWith(color: tinta)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// CLABE en grupos de 3-3-11-1 para leerla fácil.
String clabeAgrupada(String clabe) {
  final d = clabe.replaceAll(RegExp(r'\D'), '');
  if (d.length != 18) return d;
  return '${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6, 17)} ${d.substring(17)}';
}

/// Dibujos de fondo para la tarjeta de transferencia. Son diseños propios de
/// la app: no copian logotipos ni tarjetas reales de los bancos.
enum EstiloTarjeta { ondas, diagonales, anillos, puntos, lineas, prismas, liso }

/// Un banco de México con los colores de su tarjeta.
class BancoMx {
  const BancoMx(this.codigo, this.nombre, this.colores, {this.alias = const [], this.estilo = EstiloTarjeta.ondas});
  final String codigo;
  final String nombre;
  final List<Color> colores;

  /// Dibujo de fondo de la tarjeta (diseño propio de la app, no el del banco).
  final EstiloTarjeta estilo;

  /// Otras formas de escribirlo ("Citibanamex", "Nu México"…).
  final List<String> alias;

  /// Los primeros 3 dígitos de la CLABE son la clave del banco.
  static const todos = [
    BancoMx(
      '002',
      'Banamex',
      [Color(0xFF0A3D91), Color(0xFF00A3E0)],
      alias: ['citibanamex', 'citi'],
      estilo: EstiloTarjeta.anillos,
    ),
    BancoMx(
      '012',
      'BBVA',
      [Color(0xFF072146), Color(0xFF1464A5)],
      alias: ['bancomer'],
      estilo: EstiloTarjeta.diagonales,
    ),
    BancoMx('014', 'Santander', [Color(0xFFEC0000), Color(0xFF8E0000)], estilo: EstiloTarjeta.ondas),
    BancoMx('021', 'HSBC', [Color(0xFFDB0011), Color(0xFF4A4A4A)], estilo: EstiloTarjeta.prismas),
    BancoMx('030', 'BanBajío', [Color(0xFF4B2A82), Color(0xFF7C4DBC)], alias: ['bajio'], estilo: EstiloTarjeta.puntos),
    BancoMx('036', 'Inbursa', [Color(0xFF003F7D), Color(0xFF0078BE)], estilo: EstiloTarjeta.lineas),
    BancoMx(
      '044',
      'Scotiabank',
      [Color(0xFFEC111A), Color(0xFF7A0A0F)],
      alias: ['scotia'],
      estilo: EstiloTarjeta.anillos,
    ),
    BancoMx('058', 'Banregio', [Color(0xFFF26722), Color(0xFFA33E0D)], estilo: EstiloTarjeta.ondas),
    BancoMx('072', 'Banorte', [Color(0xFFEB0029), Color(0xFF5B0010)], estilo: EstiloTarjeta.diagonales),
    BancoMx(
      '127',
      'Banco Azteca',
      [Color(0xFF00843D), Color(0xFF00401E)],
      alias: ['azteca'],
      estilo: EstiloTarjeta.prismas,
    ),
    BancoMx(
      '137',
      'BanCoppel',
      [Color(0xFF00539F), Color(0xFF0A7BD3)],
      alias: ['coppel'],
      estilo: EstiloTarjeta.puntos,
    ),
    BancoMx(
      '638',
      'Nu',
      [Color(0xFF820AD1), Color(0xFF4A0577)],
      alias: ['nu mexico', 'nubank'],
      estilo: EstiloTarjeta.liso,
    ),
    BancoMx('646', 'STP', [Color(0xFF1E2A3A), Color(0xFF3E5875)], estilo: EstiloTarjeta.lineas),
    BancoMx(
      '722',
      'Mercado Pago',
      [Color(0xFF009EE3), Color(0xFF0066A8)],
      alias: ['mercadopago'],
      estilo: EstiloTarjeta.anillos,
    ),
  ];

  /// El banco por la clave de la CLABE y, si no, por el nombre escrito.
  static BancoMx? de({String clabe = '', String nombre = ''}) {
    final d = clabe.replaceAll(RegExp(r'\D'), '');
    if (d.length >= 3) {
      final porClave = todos.where((b) => b.codigo == d.substring(0, 3)).firstOrNull;
      if (porClave != null) return porClave;
    }
    // Se compara por palabras completas: "Nu" no debe coincidir con "Continental".
    final n = ' ${_normal(nombre)} ';
    if (n.trim().isEmpty) return null;
    bool tiene(String x) => n.contains(' ${_normal(x)} ');
    return todos.where((b) => tiene(b.nombre) || b.alias.any(tiene)).firstOrNull;
  }

  static String _normal(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
      .trim();
}

/// Datos de transferencia con aspecto de tarjeta bancaria y botón de copiar.
/// Toma el color del banco (por la CLABE o por el nombre escrito).
class TarjetaClabe extends StatelessWidget {
  const TarjetaClabe({super.key, required this.clabe, this.banco = '', this.titular = '', this.concepto = ''});
  final String clabe;
  final String banco;
  final String titular;
  final String concepto;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const tinta = Colors.white;
    final b = BancoMx.de(clabe: clabe, nombre: banco);
    final titulo = banco.isNotEmpty ? banco : (b?.nombre ?? 'Transferencia');
    return AnimatedContainer(
      key: const Key('tarjeta_clabe'),
      duration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), color: b?.colores.first ?? AppPalette.tinta),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _FondoTarjeta(
                  b?.estilo ?? EstiloTarjeta.ondas,
                  b?.colores.last ?? Pintura.obsidiana.muro(Brightness.light),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 10, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titulo,
                        key: const Key('tarjeta_clabe_banco'),
                        style: t.headlineSmall?.copyWith(color: tinta),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copiar CLABE',
                      onPressed: clabe.isEmpty
                          ? null
                          : () {
                              Clipboard.setData(ClipboardData(text: clabe));
                              Avisos.snack(context, 'CLABE copiada');
                            },
                      icon: const Icon(Icons.copy_rounded, color: tinta),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text('CLABE', style: t.labelMedium?.copyWith(color: tinta)),
                const SizedBox(height: 2),
                SelectableText(
                  clabe.isEmpty ? '— — —' : clabeAgrupada(clabe),
                  style: t.headlineSmall?.copyWith(color: tinta, letterSpacing: 0.8),
                ),
                // El texto completo, para buscar o copiar sin espacios.
                if (clabe.isNotEmpty) Text('CLABE: $clabe', style: t.bodySmall?.copyWith(color: tinta)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 22,
                  runSpacing: 4,
                  children: [
                    if (titular.isNotEmpty) _Campo('A nombre de', titular),
                    if (concepto.isNotEmpty) _Campo('Concepto', concepto),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dibujo de fondo de la tarjeta según [EstiloTarjeta], plano y con el
/// segundo color del banco.
class _FondoTarjeta extends CustomPainter {
  _FondoTarjeta(this.estilo, this.color);
  final EstiloTarjeta estilo;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final relleno = Paint()..color = color.withValues(alpha: 0.42);
    final trazo = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    switch (estilo) {
      case EstiloTarjeta.ondas:
        for (var i = 0; i < 3; i++) {
          final y = s.height * (0.55 + i * 0.16);
          final p = Path()..moveTo(0, y);
          p.cubicTo(s.width * 0.3, y - 40, s.width * 0.6, y + 40, s.width, y - 10);
          p
            ..lineTo(s.width, s.height)
            ..lineTo(0, s.height)
            ..close();
          canvas.drawPath(p, relleno);
        }
      case EstiloTarjeta.diagonales:
        for (var x = -s.height; x < s.width; x += 26) {
          canvas.drawLine(Offset(x, s.height), Offset(x + s.height, 0), trazo);
        }
        canvas.drawPath(
          Path()
            ..moveTo(s.width * 0.55, 0)
            ..lineTo(s.width, 0)
            ..lineTo(s.width, s.height)
            ..lineTo(s.width * 0.8, s.height)
            ..close(),
          relleno,
        );
      case EstiloTarjeta.anillos:
        final centro = Offset(s.width * 0.92, s.height * 0.15);
        for (var r = 30.0; r < s.width; r += 34) {
          canvas.drawCircle(centro, r, trazo);
        }
      case EstiloTarjeta.puntos:
        for (var y = 10.0; y < s.height; y += 16) {
          for (var x = s.width * 0.45; x < s.width; x += 16) {
            final t = (x - s.width * 0.45) / (s.width * 0.55);
            canvas.drawCircle(Offset(x, y), 1.2 + t * 1.8, relleno);
          }
        }
      case EstiloTarjeta.lineas:
        for (var y = 12.0; y < s.height; y += 12) {
          canvas.drawLine(Offset(s.width * 0.5, y), Offset(s.width, y), trazo);
        }
      case EstiloTarjeta.prismas:
        final w = s.width;
        final h = s.height;
        canvas
          ..drawPath(
            Path()
              ..moveTo(w * 0.6, 0)
              ..lineTo(w, 0)
              ..lineTo(w, h * 0.6)
              ..close(),
            relleno,
          )
          ..drawPath(
            Path()
              ..moveTo(w * 0.75, h)
              ..lineTo(w, h * 0.35)
              ..lineTo(w, h)
              ..close(),
            relleno,
          )
          ..drawPath(
            Path()
              ..moveTo(w * 0.45, h)
              ..lineTo(w * 0.7, h * 0.4)
              ..lineTo(w * 0.85, h)
              ..close(),
            relleno,
          );
      case EstiloTarjeta.liso:
        canvas.drawCircle(Offset(s.width * 1.05, s.height * 1.1), s.height * 0.9, relleno);
    }
  }

  @override
  bool shouldRepaint(_FondoTarjeta old) => old.estilo != estilo || old.color != color;
}

class _Campo extends StatelessWidget {
  const _Campo(this.etiqueta, this.valor);
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(etiqueta, style: t.labelMedium?.copyWith(color: Colors.white)),
        Text(valor, style: t.titleSmall?.copyWith(color: Colors.white)),
      ],
    );
  }
}

/// Barra de lo pagado contra el total, con el monto que falta.
class BarraPagado extends StatelessWidget {
  const BarraPagado({super.key, required this.pagadoCentavos, required this.totalCentavos, this.etiqueta = 'Pagado'});
  final int pagadoCentavos;
  final int totalCentavos;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final fraccion = totalCentavos <= 0 ? 0.0 : (pagadoCentavos / totalCentavos).clamp(0.0, 1.0);
    final resta = (totalCentavos - pagadoCentavos).clamp(0, totalCentavos);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HileraVentanas(valor: fraccion, alto: 22),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Text('$etiqueta ${Dinero.formatear(pagadoCentavos)}', style: t.titleSmall)),
            Text('de ${Dinero.formatear(totalCentavos)}', style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
          ],
        ),
        if (resta > 0)
          Text('Resta ${Dinero.formatear(resta)}', style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
      ],
    );
  }
}

/// Vista previa del mensaje como burbuja de WhatsApp.
class BurbujaWhatsApp extends StatelessWidget {
  const BurbujaWhatsApp(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final t = Theme.of(context).textTheme;
    final fondo = oscuro ? const Color(0xFF005C4B) : const Color(0xFFD9FDD3);
    final tinta = oscuro ? const Color(0xFFE9EDEF) : const Color(0xFF111B21);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        padding: const EdgeInsets.fromLTRB(18, 14, 16, 10),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(6),
            bottomLeft: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(texto, style: t.bodyMedium?.copyWith(color: tinta)),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('12:00', style: t.labelSmall?.copyWith(color: tinta.withValues(alpha: 0.6))),
                const SizedBox(width: 4),
                const Icon(Icons.done_all_rounded, size: 16, color: Color(0xFF53BDEB)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
