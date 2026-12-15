import '../../../core/utilidades/fechas.dart';

/// Unidades de medida del catálogo.
enum UnidadMedida {
  m2('m2', 'm²'),
  metroLineal('ml', 'metro lineal'),
  pieza('pieza', 'pieza'),
  tramo('tramo', 'tramo'),
  cartucho('cartucho', 'cartucho');

  const UnidadMedida(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static UnidadMedida desde(String? v) => UnidadMedida.values
      .firstWhere((u) => u.valor == v, orElse: () => UnidadMedida.pieza);
}

class CategoriasMaterial {
  CategoriasMaterial._();
  static const todas = [
    'Vidrio',
    'Espejo',
    'Aluminio',
    'Herrajes',
    'Silicón',
    'Accesorios',
    'Otros',
  ];
  static bool esVidrio(String c) => c == 'Vidrio' || c == 'Espejo';
}

class CategoriasAccesorio {
  CategoriasAccesorio._();
  static const todas = [
    'Bisagras',
    'Jaladeras',
    'Chapas',
    'Perfiles de aluminio',
    'Rieles',
    'Rodamientos',
    'Tornillos',
    'Silicón',
    'Empaques',
    'Otros',
  ];
}

/// Material del catálogo. El COSTO de compra no vive aquí: está en
/// materiales/{id}/privado/costos, que solo el administrador puede leer.
class MaterialCatalogo {
  const MaterialCatalogo({
    required this.id,
    required this.nombre,
    required this.categoria,
    this.tipoVidrio = '',
    this.grosorMm = 0,
    required this.precioCentavos,
    this.unidad = UnidadMedida.m2,
    this.descripcion = '',
    this.activo = true,
    this.hojaAltoCm,
    this.hojaAnchoCm,
    this.largoTramoCm,
    required this.actualizadoEn,
  });

  final String id;
  final String nombre;
  final String categoria;
  final String tipoVidrio;
  final double grosorMm;

  /// Precio de venta por unidad (por m² en vidrios y espejos).
  final int precioCentavos;
  final UnidadMedida unidad;
  final String descripcion;
  final bool activo;

  /// Medida de la hoja comercial (vidrios), para el optimizador de cortes.
  final double? hojaAltoCm;
  final double? hojaAnchoCm;

  /// Largo del tramo (perfiles), para el optimizador de cortes.
  final double? largoTramoCm;
  final DateTime actualizadoEn;

  bool get esVidrio => CategoriasMaterial.esVidrio(categoria);

  String get etiqueta {
    if (grosorMm <= 0) return nombre;
    final g = grosorMm == grosorMm.roundToDouble()
        ? grosorMm.toInt().toString()
        : grosorMm.toString();
    return '$nombre $g mm';
  }

  factory MaterialCatalogo.desdeMapa(String id, Map<String, dynamic> m) =>
      MaterialCatalogo(
        id: id,
        nombre: Leer.texto(m['nombre']),
        categoria: Leer.texto(m['categoria'], 'Otros'),
        tipoVidrio: Leer.texto(m['tipoVidrio']),
        grosorMm: Leer.decimal(m['grosorMm']),
        precioCentavos: Leer.entero(m['precioCentavos']),
        unidad: UnidadMedida.desde(m['unidad'] as String?),
        descripcion: Leer.texto(m['descripcion']),
        activo: Leer.booleano(m['activo'], true),
        hojaAltoCm: (m['hojaAltoCm'] as num?)?.toDouble(),
        hojaAnchoCm: (m['hojaAnchoCm'] as num?)?.toDouble(),
        largoTramoCm: (m['largoTramoCm'] as num?)?.toDouble(),
        actualizadoEn: Fechas.leerOAhora(m['actualizadoEn']),
      );

  Map<String, dynamic> aMapa() => {
        'nombre': nombre.trim(),
        'categoria': categoria,
        'tipoVidrio': tipoVidrio.trim(),
        'grosorMm': grosorMm,
        'precioCentavos': precioCentavos,
        'unidad': unidad.valor,
        'descripcion': descripcion.trim(),
        'activo': activo,
        'hojaAltoCm': hojaAltoCm,
        'hojaAnchoCm': hojaAnchoCm,
        'largoTramoCm': largoTramoCm,
        'actualizadoEn': Fechas.aTimestamp(actualizadoEn),
      };

  MaterialCatalogo copyWith({int? precioCentavos, bool? activo}) =>
      MaterialCatalogo(
        id: id,
        nombre: nombre,
        categoria: categoria,
        tipoVidrio: tipoVidrio,
        grosorMm: grosorMm,
        precioCentavos: precioCentavos ?? this.precioCentavos,
        unidad: unidad,
        descripcion: descripcion,
        activo: activo ?? this.activo,
        hojaAltoCm: hojaAltoCm,
        hojaAnchoCm: hojaAnchoCm,
        largoTramoCm: largoTramoCm,
        actualizadoEn: DateTime.now(),
      );
}

class Accesorio {
  const Accesorio({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.precioCentavos,
    this.unidad = UnidadMedida.pieza,
    this.activo = true,
    required this.actualizadoEn,
  });

  final String id;
  final String nombre;
  final String categoria;
  final int precioCentavos;
  final UnidadMedida unidad;
  final bool activo;
  final DateTime actualizadoEn;

  factory Accesorio.desdeMapa(String id, Map<String, dynamic> m) => Accesorio(
        id: id,
        nombre: Leer.texto(m['nombre']),
        categoria: Leer.texto(m['categoria'], 'Otros'),
        precioCentavos: Leer.entero(m['precioCentavos']),
        unidad: UnidadMedida.desde(m['unidad'] as String?),
        activo: Leer.booleano(m['activo'], true),
        actualizadoEn: Fechas.leerOAhora(m['actualizadoEn']),
      );

  Map<String, dynamic> aMapa() => {
        'nombre': nombre.trim(),
        'categoria': categoria,
        'precioCentavos': precioCentavos,
        'unidad': unidad.valor,
        'activo': activo,
        'actualizadoEn': Fechas.aTimestamp(actualizadoEn),
      };
}
