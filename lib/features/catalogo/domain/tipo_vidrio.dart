import '../../../core/utilidades/validadores.dart';
import 'catalogo.dart';

/// Tipo "visual" de un vidrio, deducido de su nombre, tipo y categoría.
/// Sirve para los filtros del catálogo y para dibujar su muestra.
enum TipoVisual {
  claro('Claro'),
  templado('Templado'),
  laminado('Laminado'),
  espejo('Espejo'),
  esmerilado('Esmerilado'),
  tintado('Tintado'),
  reflectivo('Reflectivo'),
  otro('Otro');

  const TipoVisual(this.etiqueta);
  final String etiqueta;

  static TipoVisual de(MaterialCatalogo m) {
    final t = Validadores.normalizar('${m.nombre} ${m.tipoVidrio} ${m.categoria}');
    bool tiene(List<String> p) => p.any(t.contains);
    if (m.categoria == 'Espejo' || tiene(['espejo'])) return TipoVisual.espejo;
    if (tiene(['esmerilad', 'satinad', 'arenad', 'mate'])) return TipoVisual.esmerilado;
    if (tiene(['laminad', 'inastillable'])) return TipoVisual.laminado;
    if (tiene(['templad'])) return TipoVisual.templado;
    if (tiene(['reflect'])) return TipoVisual.reflectivo;
    if (tiene(['filtrasol', 'tintad', 'bronce', 'humo', 'gris', 'verde', 'azul'])) {
      return TipoVisual.tintado;
    }
    if (m.esVidrio || tiene(['claro', 'flotado', 'cristal'])) return TipoVisual.claro;
    return TipoVisual.otro;
  }

  /// Tono del vidrio: decide qué muestra en 3D le toca.
  static String tono(MaterialCatalogo m) {
    final t = Validadores.normalizar('${m.nombre} ${m.tipoVidrio}');
    if (TipoVisual.de(m) == TipoVisual.espejo) return 'espejo';
    if (t.contains('bronce')) return 'bronce';
    if (t.contains('humo') || t.contains('gris')) return 'humo';
    if (t.contains('verde')) return 'verde';
    if (t.contains('azul')) return 'azul';
    return 'claro';
  }
}
