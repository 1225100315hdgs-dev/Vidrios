import '../../presupuestos/domain/presupuesto.dart';

/// Dato que el usuario escribe al usar una plantilla (medida o número).
class ParametroPlantilla {
  const ParametroPlantilla({
    required this.clave,
    required this.etiqueta,
    required this.defecto,
    this.sufijo = 'cm',
    this.minimo = 1,
    this.maximo = 1000,
    this.entero = false,
    this.ayuda,
  });

  final String clave;
  final String etiqueta;
  final double defecto;
  final String sufijo;
  final double minimo;
  final double maximo;
  final bool entero;
  final String? ayuda;
}

/// Accesorio que la plantilla necesita, por categoría del catálogo.
/// La cantidad se calcula con los valores escritos.
class RolAccesorio {
  const RolAccesorio({
    required this.clave,
    required this.etiqueta,
    required this.categoria,
    required this.cantidad,
  });

  final String clave;
  final String etiqueta;

  /// Categoría de CategoriasAccesorio con la que se sugiere el accesorio.
  final String categoria;
  final int Function(Map<String, double> v) cantidad;
}

/// Pieza de vidrio que resulta de la plantilla (medidas de corte).
class PiezaPlantilla {
  const PiezaPlantilla({
    required this.nombre,
    required this.altoCm,
    required this.anchoCm,
    this.cantidad = 1,
    this.pulirCantos = false,
    this.perforaciones = 0,
  });

  final String nombre;
  final double altoCm;
  final double anchoCm;
  final int cantidad;
  final bool pulirCantos;
  final int perforaciones;
}

/// Error de datos al usar una plantilla.
class ErrorPlantilla implements Exception {
  const ErrorPlantilla(this.errores);
  final List<String> errores;
  @override
  String toString() => errores.join('\n');
}

/// Plantilla de trabajo: con las medidas del hueco calcula las piezas de
/// vidrio a cortar y los accesorios. Dart puro, sin Flutter ni Firebase.
class PlantillaTrabajo {
  const PlantillaTrabajo({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.tipo,
    required this.parametros,
    required this.piezas,
    this.accesorios = const [],
  });

  final String id;
  final String nombre;
  final String descripcion;
  final TipoTrabajo tipo;
  final List<ParametroPlantilla> parametros;
  final List<PiezaPlantilla> Function(Map<String, double> v) piezas;
  final List<RolAccesorio> accesorios;

  Map<String, double> get valoresIniciales =>
      {for (final p in parametros) p.clave: p.defecto};

  /// Revisa que cada valor exista y esté en su rango.
  List<String> validar(Map<String, double> v) {
    final err = <String>[];
    for (final p in parametros) {
      final x = v[p.clave];
      if (x == null) {
        err.add('Falta ${p.etiqueta.toLowerCase()}');
      } else if (x < p.minimo || x > p.maximo) {
        err.add('${p.etiqueta}: entre ${_n(p.minimo)} y ${_n(p.maximo)} ${p.sufijo}'
            .trim());
      } else if (p.entero && x != x.roundToDouble()) {
        err.add('${p.etiqueta} debe ser un número entero');
      }
    }
    return err;
  }

  /// Piezas de corte. Lanza [ErrorPlantilla] si algo no cuadra.
  List<PiezaPlantilla> generar(Map<String, double> v) {
    final err = validar(v);
    if (err.isNotEmpty) throw ErrorPlantilla(err);
    final r = piezas(v);
    for (final p in r) {
      if (p.altoCm <= 0 || p.anchoCm <= 0) {
        throw const ErrorPlantilla(
            ['Con estas medidas alguna pieza queda en cero. Revisa los datos.']);
      }
    }
    return r;
  }

  Map<String, int> cantidadesAccesorios(Map<String, double> v) =>
      {for (final a in accesorios) a.clave: a.cantidad(v)};

  static String _n(double x) =>
      x == x.roundToDouble() ? x.toInt().toString() : x.toString();
}

/// Redondea al milímetro. La pequeña tolerancia evita que 73.45 (que en la
/// computadora vale 73.4499999…) baje a 73.4 en lugar de subir a 73.5.
double _r1(double x) => ((x * 10) + (x >= 0 ? 1e-9 : -1e-9)).roundToDouble() / 10;
int _i(Map<String, double> v, String k) => (v[k] ?? 0).round();

/// Plantillas incluidas. Las holguras son valores comunes del oficio y se
/// pueden cambiar en cada uso.
class Plantillas {
  Plantillas._();

  static const _ancho = ParametroPlantilla(
      clave: 'ancho', etiqueta: 'Ancho del hueco', defecto: 150, maximo: 600);
  static const _alto = ParametroPlantilla(
      clave: 'alto', etiqueta: 'Alto del hueco', defecto: 120, maximo: 400);

  static final ventanaCorrediza = PlantillaTrabajo(
    id: 'ventana_corrediza',
    nombre: 'Ventana corrediza',
    descripcion: 'Hojas iguales que se traslapan; marco de aluminio.',
    tipo: TipoTrabajo.ventanas,
    parametros: const [
      _ancho,
      _alto,
      ParametroPlantilla(
          clave: 'hojas',
          etiqueta: 'Número de hojas',
          defecto: 2,
          sufijo: '',
          minimo: 2,
          maximo: 4,
          entero: true),
      ParametroPlantilla(
          clave: 'traslape',
          etiqueta: 'Traslape entre hojas',
          defecto: 5,
          minimo: 0,
          maximo: 15),
      ParametroPlantilla(
          clave: 'descuento',
          etiqueta: 'Descuento por marco',
          defecto: 4,
          minimo: 0,
          maximo: 20,
          ayuda: 'Se resta al alto y al ancho de cada vidrio'),
    ],
    piezas: (v) {
      final n = _i(v, 'hojas');
      final ancho = (v['ancho']! + v['traslape']! * (n - 1)) / n - v['descuento']!;
      return [
        PiezaPlantilla(
          nombre: 'Hoja corrediza',
          altoCm: _r1(v['alto']! - v['descuento']!),
          anchoCm: _r1(ancho),
          cantidad: n,
        ),
      ];
    },
    accesorios: [
      RolAccesorio(
          clave: 'rodamientos',
          etiqueta: 'Rodamientos (2 por hoja)',
          categoria: 'Rodamientos',
          cantidad: (v) => 2 * _i(v, 'hojas')),
      RolAccesorio(
          clave: 'jaladeras',
          etiqueta: 'Jaladeras (1 por hoja)',
          categoria: 'Jaladeras',
          cantidad: (v) => _i(v, 'hojas')),
    ],
  );

  static final ventanaFija = PlantillaTrabajo(
    id: 'ventana_fija',
    nombre: 'Ventana fija',
    descripcion: 'Un vidrio fijo dentro del marco.',
    tipo: TipoTrabajo.ventanas,
    parametros: const [
      _ancho,
      _alto,
      ParametroPlantilla(
          clave: 'descuento',
          etiqueta: 'Descuento por marco',
          defecto: 2,
          minimo: 0,
          maximo: 20),
    ],
    piezas: (v) => [
      PiezaPlantilla(
        nombre: 'Vidrio fijo',
        altoCm: _r1(v['alto']! - v['descuento']!),
        anchoCm: _r1(v['ancho']! - v['descuento']!),
      ),
    ],
  );

  static final cancelCorredizo = PlantillaTrabajo(
    id: 'cancel_corredizo',
    nombre: 'Cancel de baño corredizo',
    descripcion: 'Un fijo y una corrediza de vidrio templado.',
    tipo: TipoTrabajo.canceles,
    parametros: const [
      ParametroPlantilla(
          clave: 'ancho', etiqueta: 'Ancho de la regadera', defecto: 120, maximo: 250),
      ParametroPlantilla(
          clave: 'alto', etiqueta: 'Alto del cancel', defecto: 190, maximo: 250),
      ParametroPlantilla(
          clave: 'traslape', etiqueta: 'Traslape', defecto: 5, minimo: 0, maximo: 15),
      ParametroPlantilla(
          clave: 'descuento',
          etiqueta: 'Descuento por perfiles',
          defecto: 3,
          minimo: 0,
          maximo: 15),
    ],
    piezas: (v) {
      final ancho = (v['ancho']! + v['traslape']!) / 2 - v['descuento']!;
      final alto = _r1(v['alto']! - v['descuento']!);
      return [
        PiezaPlantilla(
            nombre: 'Hoja fija', altoCm: alto, anchoCm: _r1(ancho), pulirCantos: true),
        PiezaPlantilla(
            nombre: 'Hoja corrediza',
            altoCm: alto,
            anchoCm: _r1(ancho),
            pulirCantos: true,
            perforaciones: 2),
      ];
    },
    accesorios: [
      RolAccesorio(
          clave: 'riel',
          etiqueta: 'Riel corredizo',
          categoria: 'Rieles',
          cantidad: (_) => 1),
      RolAccesorio(
          clave: 'rodamientos',
          etiqueta: 'Rodamientos',
          categoria: 'Rodamientos',
          cantidad: (_) => 2),
      RolAccesorio(
          clave: 'jaladera',
          etiqueta: 'Jaladera',
          categoria: 'Jaladeras',
          cantidad: (_) => 1),
    ],
  );

  static final puertaAbatible = PlantillaTrabajo(
    id: 'puerta_abatible',
    nombre: 'Puerta de vidrio abatible',
    descripcion: 'Puerta templada con bisagras, jaladera y chapa.',
    tipo: TipoTrabajo.puertas,
    parametros: const [
      ParametroPlantilla(
          clave: 'ancho', etiqueta: 'Ancho del claro', defecto: 90, maximo: 150),
      ParametroPlantilla(
          clave: 'alto', etiqueta: 'Alto del claro', defecto: 210, maximo: 260),
      ParametroPlantilla(
          clave: 'holguraLado',
          etiqueta: 'Holgura por lado',
          defecto: 0.3,
          minimo: 0,
          maximo: 3),
      ParametroPlantilla(
          clave: 'holguraPiso',
          etiqueta: 'Holgura al piso',
          defecto: 1,
          minimo: 0,
          maximo: 5),
    ],
    piezas: (v) => [
      PiezaPlantilla(
        nombre: 'Puerta',
        altoCm: _r1(v['alto']! - v['holguraPiso']! - v['holguraLado']!),
        anchoCm: _r1(v['ancho']! - 2 * v['holguraLado']!),
        pulirCantos: true,
        perforaciones: 2,
      ),
    ],
    accesorios: [
      RolAccesorio(
          clave: 'bisagras',
          etiqueta: 'Bisagras',
          categoria: 'Bisagras',
          cantidad: (v) => v['alto']! > 200 ? 3 : 2),
      RolAccesorio(
          clave: 'jaladera',
          etiqueta: 'Jaladera',
          categoria: 'Jaladeras',
          cantidad: (_) => 1),
      RolAccesorio(
          clave: 'chapa', etiqueta: 'Chapa', categoria: 'Chapas', cantidad: (_) => 1),
    ],
  );

  static final espejo = PlantillaTrabajo(
    id: 'espejo',
    nombre: 'Espejo con canto pulido',
    descripcion: 'Espejo a la medida, pulido y fijado con tornillos.',
    tipo: TipoTrabajo.espejos,
    parametros: const [
      ParametroPlantilla(clave: 'ancho', etiqueta: 'Ancho', defecto: 60, maximo: 300),
      ParametroPlantilla(clave: 'alto', etiqueta: 'Alto', defecto: 90, maximo: 300),
      ParametroPlantilla(
          clave: 'cantidad',
          etiqueta: 'Cantidad',
          defecto: 1,
          sufijo: 'pzas',
          maximo: 50,
          entero: true),
    ],
    piezas: (v) => [
      PiezaPlantilla(
        nombre: 'Espejo',
        altoCm: _r1(v['alto']!),
        anchoCm: _r1(v['ancho']!),
        cantidad: _i(v, 'cantidad'),
        pulirCantos: true,
      ),
    ],
    accesorios: [
      RolAccesorio(
          clave: 'tornillos',
          etiqueta: 'Tornillos con taquete (4 por espejo)',
          categoria: 'Tornillos',
          cantidad: (v) => 4 * _i(v, 'cantidad')),
    ],
  );

  static final division = PlantillaTrabajo(
    id: 'division_oficina',
    nombre: 'División de oficina',
    descripcion: 'Muro de vidrio en módulos iguales.',
    tipo: TipoTrabajo.divisiones,
    parametros: const [
      ParametroPlantilla(
          clave: 'ancho', etiqueta: 'Largo del muro', defecto: 400, maximo: 2000),
      ParametroPlantilla(
          clave: 'alto', etiqueta: 'Alto del muro', defecto: 240, maximo: 400),
      ParametroPlantilla(
          clave: 'modulos',
          etiqueta: 'Número de módulos',
          defecto: 4,
          sufijo: '',
          maximo: 20,
          entero: true),
      ParametroPlantilla(
          clave: 'junta',
          etiqueta: 'Junta entre módulos',
          defecto: 0.5,
          minimo: 0,
          maximo: 5),
    ],
    piezas: (v) {
      final n = _i(v, 'modulos');
      final ancho = (v['ancho']! - v['junta']! * (n + 1)) / n;
      return [
        PiezaPlantilla(
          nombre: 'Módulo de vidrio',
          altoCm: _r1(v['alto']! - 2 * v['junta']!),
          anchoCm: _r1(ancho),
          cantidad: n,
          pulirCantos: true,
        ),
      ];
    },
    accesorios: [
      RolAccesorio(
          clave: 'perfil',
          etiqueta: 'Perfiles (2 por módulo)',
          categoria: 'Perfiles de aluminio',
          cantidad: (v) => 2 * _i(v, 'modulos')),
    ],
  );

  static final List<PlantillaTrabajo> todas = [
    ventanaCorrediza,
    ventanaFija,
    cancelCorredizo,
    puertaAbatible,
    espejo,
    division,
  ];
}
