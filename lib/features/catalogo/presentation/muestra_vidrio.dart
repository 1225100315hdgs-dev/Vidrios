import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/validadores.dart';
import '../domain/catalogo.dart';
import '../domain/tipo_vidrio.dart';

/// Muestra del vidrio: una ventana en la pared con ese vidrio puesto y la
/// calle detrás. Así se ve qué hace cada uno: el claro deja ver todo, el
/// esmerilado difumina, el tintado oscurece, el espejo refleja. Dibujada con
/// código, sin imágenes.
class MuestraVidrio extends StatelessWidget {
  const MuestraVidrio({super.key, required this.material, this.radio = 26, this.hero = true});

  final MaterialCatalogo material;
  final double radio;
  final bool hero;

  static String heroTag(String id) => 'muestra_$id';

  /// Pared donde va puesto cada tipo de vidrio.
  static Pintura pintura(MaterialCatalogo m) => switch (TipoVisual.de(m)) {
    TipoVisual.claro => Pintura.bugambilia,
    TipoVisual.templado => Pintura.anil,
    TipoVisual.laminado => Pintura.jacaranda,
    TipoVisual.espejo => Pintura.cantera,
    TipoVisual.esmerilado => Pintura.nopal,
    TipoVisual.tintado => Pintura.cempasuchil,
    TipoVisual.reflectivo => Pintura.oxido,
    TipoVisual.otro => Pintura.cielo,
  };

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final b = Theme.of(context).brightness;
    final p = pintura(material);
    final dibujo = ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _PintorVidrio(
            tipo: TipoVisual.de(material),
            cartucho: _esCartucho(material),
            base: k.muestras[TipoVisual.tono(material)] ?? AppPalette.vidrioClaro,
            muro: p.muro(b),
            zoclo: p.zoclo(b),
            marco: p.tinta(b),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
    return hero ? Hero(tag: heroTag(material.id), child: dibujo) : dibujo;
  }
}

/// Silicones, selladores y pegamentos vienen en cartucho.
bool _esCartucho(MaterialCatalogo m) {
  final n = Validadores.normalizar('${m.nombre} ${m.tipoVidrio} ${m.categoria} ${m.unidad.etiqueta}');
  return ['silic', 'sella', 'pega', 'cartucho', 'adhesi'].any(n.contains);
}

class _PintorVidrio extends CustomPainter {
  const _PintorVidrio({
    required this.tipo,
    required this.cartucho,
    required this.base,
    required this.muro,
    required this.zoclo,
    required this.marco,
  });

  final TipoVisual tipo;
  final bool cartucho;
  final Color base;
  final Color muro;
  final Color zoclo;
  final Color marco;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint();
    final altoZoclo = s.height * 0.13;
    canvas
      ..drawRect(Offset.zero & s, p..color = muro)
      ..drawRect(Rect.fromLTWH(0, s.height - altoZoclo, s.width, altoZoclo), p..color = zoclo);

    final corto = s.shortestSide;
    final v = Rect.fromLTRB(s.width * 0.17, s.height * 0.14, s.width * 0.83, s.height - altoZoclo);
    if (tipo == TipoVisual.otro) {
      cartucho ? _cartucho(canvas, v) : _perfiles(canvas, v);
      return;
    }
    final g = corto * 0.035;
    canvas.drawRRect(RRect.fromRectAndRadius(v, Radius.circular(g * 0.7)), p..color = marco);
    final vidrio = Rect.fromLTRB(v.left + g, v.top + g, v.right - g, v.bottom);
    canvas
      ..save()
      ..clipRect(vidrio);
    if (tipo == TipoVisual.espejo) {
      _espejo(canvas, vidrio);
    } else {
      _calle(canvas, vidrio, difusa: tipo == TipoVisual.esmerilado);
      // Lo que cada vidrio le hace a la vista.
      final capa = switch (tipo) {
        TipoVisual.claro => base.withValues(alpha: 0.10),
        TipoVisual.templado => base.withValues(alpha: 0.14),
        TipoVisual.laminado => base.withValues(alpha: 0.24),
        TipoVisual.esmerilado => AppPalette.cal.withValues(alpha: 0.42),
        TipoVisual.tintado => Color.lerp(base, AppPalette.tinta, 0.18)!.withValues(alpha: 0.70),
        TipoVisual.reflectivo => base.withValues(alpha: 0.45),
        TipoVisual.espejo || TipoVisual.otro => base,
      };
      canvas.drawRect(vidrio, p..color = capa);
      if (tipo != TipoVisual.esmerilado) _reflejo(canvas, vidrio, 0.22);
    }
    switch (tipo) {
      case TipoVisual.laminado:
        // Dos láminas: se ve el canto de la segunda.
        canvas.drawRect(
          vidrio.deflate(corto * 0.05),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.4, corto * 0.014)
            ..color = AppPalette.cal.withValues(alpha: 0.9),
        );
      case TipoVisual.templado:
        // Sello de templado en la esquina.
        final sello = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, corto * 0.014)
          ..color = AppPalette.tinta;
        final c = Offset(vidrio.right - corto * 0.10, vidrio.top + corto * 0.10);
        canvas
          ..drawCircle(c, corto * 0.055, sello)
          ..drawCircle(c, corto * 0.022, sello);
      case TipoVisual.reflectivo:
        canvas.drawPath(
          Path()
            ..moveTo(vidrio.left, vidrio.top)
            ..lineTo(vidrio.right, vidrio.top)
            ..lineTo(vidrio.right, vidrio.top + vidrio.height * 0.30)
            ..lineTo(vidrio.left, vidrio.top + vidrio.height * 0.62)
            ..close(),
          Paint()..color = AppPalette.cal.withValues(alpha: 0.42),
        );
      default:
        break;
    }
    canvas.restore();
  }

  /// La calle que se ve del otro lado: cielo, sol y tres casas.
  void _calle(Canvas canvas, Rect v, {required bool difusa}) {
    Paint pinta(Color c) {
      final p = Paint()..color = c;
      if (difusa) p.maskFilter = MaskFilter.blur(BlurStyle.normal, v.shortestSide * 0.09);
      return p;
    }

    canvas
      ..drawRect(v, Paint()..color = const Color(0xFFD9EDFB))
      ..drawCircle(
        Offset(v.left + v.width * 0.72, v.top + v.height * 0.30),
        v.shortestSide * 0.15,
        pinta(AppPalette.sol),
      );
    const casas = [
      (0.00, 0.36, 0.52, Pintura.jacaranda),
      (0.36, 0.30, 0.38, Pintura.cempasuchil),
      (0.66, 0.36, 0.46, Pintura.bugambilia),
    ];
    for (final (x, w, h, c) in casas) {
      final r = Rect.fromLTWH(v.left + v.width * x, v.bottom - v.height * h, v.width * w + 1, v.height * h);
      canvas.drawRect(r, pinta(c.muro(Brightness.light)));
      if (difusa) continue;
      final vw = r.width * 0.22;
      for (final dx in [0.18, 0.60]) {
        canvas.drawRect(
          Rect.fromLTWH(r.left + r.width * dx, r.top + r.height * 0.20, vw, vw * 1.25),
          Paint()..color = AppPalette.luz,
        );
      }
    }
  }

  void _espejo(Canvas canvas, Rect v) {
    canvas.drawRect(v, Paint()..color = base);
    for (final (x, w, a) in const [(0.02, 0.26, 0.85), (0.36, 0.10, 0.85), (0.70, 0.34, 0.5)]) {
      canvas.drawPath(
        Path()
          ..moveTo(v.left + v.width * x, v.bottom)
          ..lineTo(v.left + v.width * (x + 0.42), v.top)
          ..lineTo(v.left + v.width * (x + 0.42 + w), v.top)
          ..lineTo(v.left + v.width * (x + w), v.bottom)
          ..close(),
        Paint()..color = AppPalette.cal.withValues(alpha: a),
      );
    }
  }

  void _reflejo(Canvas canvas, Rect v, double alfa) => canvas.drawPath(
    Path()
      ..moveTo(v.left + v.width * 0.06, v.bottom)
      ..lineTo(v.left + v.width * 0.50, v.top)
      ..lineTo(v.left + v.width * 0.68, v.top)
      ..lineTo(v.left + v.width * 0.24, v.bottom)
      ..close(),
    Paint()..color = AppPalette.cal.withValues(alpha: alfa),
  );

  /// Lo que no es vidrio (perfiles, sellador): tramos recargados en la pared.
  void _perfiles(Canvas canvas, Rect v) {
    final ancho = v.width * 0.13;
    for (final (i, alto) in const [0.95, 0.72, 0.86, 0.6].indexed) {
      final r = Rect.fromLTWH(
        v.left + i * (ancho + v.width * 0.16),
        v.bottom - v.height * alto,
        ancho,
        v.height * alto,
      );
      canvas
        ..drawRect(r, Paint()..color = marco)
        ..drawRect(
          Rect.fromLTWH(r.left + ancho * 0.36, r.top + ancho * 0.36, ancho * 0.28, r.height),
          Paint()..color = muro,
        );
    }
  }

  /// Cartucho de silicón parado: boquilla, tapa y cuerpo con su etiqueta.
  void _cartucho(Canvas canvas, Rect v) {
    final w = math.min(v.width * 0.30, v.height * 0.30);
    final cuerpo = Rect.fromLTWH(v.center.dx - w / 2, v.bottom - v.height * 0.62, w, v.height * 0.62);
    final tinta = Paint()..color = marco;
    canvas
      ..drawPath(
        Path()
          ..moveTo(v.center.dx - w * 0.07, v.top)
          ..lineTo(v.center.dx + w * 0.07, v.top)
          ..lineTo(v.center.dx + w * 0.17, cuerpo.top - w * 0.18)
          ..lineTo(v.center.dx - w * 0.17, cuerpo.top - w * 0.18)
          ..close(),
        tinta,
      )
      ..drawRect(Rect.fromLTRB(cuerpo.left, cuerpo.top - w * 0.18, cuerpo.right, cuerpo.top), tinta)
      ..drawRect(cuerpo, Paint()..color = AppPalette.cal)
      ..drawRect(
        Rect.fromLTRB(cuerpo.left, cuerpo.top + cuerpo.height * 0.26, cuerpo.right, cuerpo.top + cuerpo.height * 0.70),
        Paint()..color = zoclo,
      );
  }

  @override
  bool shouldRepaint(_PintorVidrio o) =>
      o.tipo != tipo ||
      o.cartucho != cartucho ||
      o.base != base ||
      o.muro != muro ||
      o.zoclo != zoclo ||
      o.marco != marco;
}
