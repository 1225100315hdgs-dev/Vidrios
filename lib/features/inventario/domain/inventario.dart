import '../../../core/utilidades/fechas.dart';

enum CategoriaInventario {
  vidrio('vidrio', 'Hojas de vidrio', 'hojas'),
  aluminio('aluminio', 'Perfiles de aluminio', 'tramos'),
  herraje('herraje', 'Herrajes y accesorios', 'piezas'),
  insumo('insumo', 'Insumos (silicón, felpa…)', 'piezas');

  const CategoriaInventario(this.valor, this.etiqueta, this.unidadSugerida);
  final String valor;
  final String etiqueta;
  final String unidadSugerida;

  static CategoriaInventario desde(String? v) =>
      CategoriaInventario.values.firstWhere((e) => e.valor == v, orElse: () => insumo);
}

/// Material en existencia (negocios/{n}/inventario/{id}).
class ArticuloInventario {
  const ArticuloInventario({
    this.id = '',
    required this.nombre,
    required this.categoria,
    required this.unidad,
    this.cantidad = 0,
    this.minimo = 0,
    this.notas = '',
    this.actualizadoEn,
  });

  final String id;
  final String nombre;
  final CategoriaInventario categoria;
  final String unidad;
  final double cantidad;

  /// Abajo de esta cantidad se marca "por agotarse".
  final double minimo;
  final String notas;
  final DateTime? actualizadoEn;

  bool get porAgotarse => minimo > 0 && cantidad <= minimo;
  bool get agotado => cantidad <= 0;

  static String numero(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  String get existencia => '${numero(cantidad)} $unidad';

  factory ArticuloInventario.desdeMapa(String id, Map<String, dynamic> m) => ArticuloInventario(
        id: id,
        nombre: Leer.texto(m['nombre']),
        categoria: CategoriaInventario.desde(Leer.texto(m['categoria'])),
        unidad: Leer.texto(m['unidad'], 'piezas'),
        cantidad: Leer.decimal(m['cantidad']),
        minimo: Leer.decimal(m['minimo']),
        notas: Leer.texto(m['notas']),
        actualizadoEn: Fechas.leer(m['actualizadoEn']),
      );

  Map<String, Object?> aMapa() => {
        'nombre': nombre.trim(),
        'categoria': categoria.valor,
        'unidad': unidad.trim().isEmpty ? categoria.unidadSugerida : unidad.trim(),
        'cantidad': cantidad,
        'minimo': minimo,
        'notas': notas.trim(),
      };

  /// Ordena: primero lo agotado y por agotarse, luego por nombre.
  static List<ArticuloInventario> ordenar(Iterable<ArticuloInventario> lista) =>
      [...lista]..sort((a, b) {
          int nivel(ArticuloInventario x) => x.agotado ? 0 : (x.porAgotarse ? 1 : 2);
          final c = nivel(a).compareTo(nivel(b));
          return c != 0 ? c : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
        });

  /// Texto de pedido al proveedor con lo que está por agotarse.
  static String pedidoProveedor(Iterable<ArticuloInventario> lista, {String negocio = ''}) {
    final faltan = lista.where((a) => a.porAgotarse || a.agotado).toList();
    if (faltan.isEmpty) return '';
    final b = StringBuffer('Pedido${negocio.isEmpty ? '' : ' de $negocio'}:\n');
    for (final a in faltan) {
      final sugerido = (a.minimo * 2 - a.cantidad).clamp(1, double.infinity);
      b.writeln('• ${a.nombre}: ${numero(sugerido.toDouble())} ${a.unidad}');
    }
    return b.toString().trim();
  }
}
