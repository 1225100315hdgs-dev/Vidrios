import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/utilidades/fechas.dart';

/// Configuración del negocio: negocios/{id}/configuracion/negocio.
/// Solo el administrador la modifica. [descuentoMaximoEmpleadoPct] ya no se
/// muestra (la app es de un solo usuario), pero se conserva porque las reglas
/// de Firestore lo exigen en el documento.
class ConfiguracionNegocio {
  const ConfiguracionNegocio({
    this.nombre = 'Mi vidriería',
    this.direccion = '',
    this.telefono = '',
    this.correo = '',
    this.rfc = '',
    this.logoBase64,
    this.aplicaIva = true,
    this.ivaPct = 16,
    this.descuentoMaximoEmpleadoPct = 10,
    this.vigenciaDias = 15,
    this.tiempoEntrega = '5 a 7 días hábiles',
    this.condiciones = 'Se requiere 50% de anticipo para iniciar el trabajo.\n'
        'Las medidas finales se confirman en sitio.\n'
        'Precios sujetos a cambio después de la vigencia.',
    this.prefijoFolio = 'VP',
    this.desperdicioPct = 0,
    this.areaMinimaM2 = 0.25,
    this.margenPct = 0,
    this.medidaMaximaCm = 400,
    this.redondeoCm = 0,
    this.moneda = 'MXN',
  });

  final String nombre;
  final String direccion;
  final String telefono;
  final String correo;
  final String rfc;

  /// Logotipo comprimido (máximo 200 KB) para no requerir Cloud Storage.
  final String? logoBase64;

  final bool aplicaIva;
  final double ivaPct;
  final double descuentoMaximoEmpleadoPct;
  final int vigenciaDias;
  final String tiempoEntrega;
  final String condiciones;

  /// Folio: {prefijo}-{año}-{0001}
  final String prefijoFolio;

  final double desperdicioPct;
  final double areaMinimaM2;
  final double margenPct;

  /// Código de moneda: MXN o USD (ver Moneda).
  final String moneda;
  final double medidaMaximaCm;

  /// Las medidas se cobran redondeadas hacia arriba a este múltiplo (cm).
  final double redondeoCm;

  static const int maxLogoBytes = 200 * 1024;

  ParametrosCalculo get parametros => ParametrosCalculo(
        desperdicioPct: desperdicioPct,
        areaMinimaM2: areaMinimaM2,
        margenPct: margenPct,
        aplicaIva: aplicaIva,
        ivaPct: ivaPct,
        medidaMaximaCm: medidaMaximaCm,
        redondeoCm: redondeoCm,
      );

  /// Datos del negocio que se copian a cada presupuesto (snapshot).
  Map<String, dynamic> snapshotNegocio() => {
        'nombre': nombre,
        'direccion': direccion,
        'telefono': telefono,
        'correo': correo,
        'rfc': rfc,
      };

  static String formatoFolio(String prefijo, int anio, int numero) =>
      '$prefijo-$anio-${numero.toString().padLeft(4, '0')}';

  ConfiguracionNegocio copyWith({
    String? nombre,
    String? direccion,
    String? telefono,
    String? correo,
    String? rfc,
    String? logoBase64,
    bool quitarLogo = false,
    bool? aplicaIva,
    double? ivaPct,
    double? descuentoMaximoEmpleadoPct,
    int? vigenciaDias,
    String? tiempoEntrega,
    String? condiciones,
    String? prefijoFolio,
    double? desperdicioPct,
    double? areaMinimaM2,
    double? margenPct,
    double? medidaMaximaCm,
    double? redondeoCm,
    String? moneda,
  }) =>
      ConfiguracionNegocio(
        nombre: nombre ?? this.nombre,
        direccion: direccion ?? this.direccion,
        telefono: telefono ?? this.telefono,
        correo: correo ?? this.correo,
        rfc: rfc ?? this.rfc,
        logoBase64: quitarLogo ? null : (logoBase64 ?? this.logoBase64),
        aplicaIva: aplicaIva ?? this.aplicaIva,
        ivaPct: ivaPct ?? this.ivaPct,
        descuentoMaximoEmpleadoPct:
            descuentoMaximoEmpleadoPct ?? this.descuentoMaximoEmpleadoPct,
        vigenciaDias: vigenciaDias ?? this.vigenciaDias,
        tiempoEntrega: tiempoEntrega ?? this.tiempoEntrega,
        condiciones: condiciones ?? this.condiciones,
        prefijoFolio: prefijoFolio ?? this.prefijoFolio,
        desperdicioPct: desperdicioPct ?? this.desperdicioPct,
        areaMinimaM2: areaMinimaM2 ?? this.areaMinimaM2,
        margenPct: margenPct ?? this.margenPct,
        medidaMaximaCm: medidaMaximaCm ?? this.medidaMaximaCm,
        redondeoCm: redondeoCm ?? this.redondeoCm,
        moneda: moneda ?? this.moneda,
      );

  factory ConfiguracionNegocio.desdeMapa(Map<String, dynamic>? m) {
    const d = ConfiguracionNegocio();
    if (m == null) return d;
    return ConfiguracionNegocio(
      nombre: Leer.texto(m['nombre'], d.nombre),
      direccion: Leer.texto(m['direccion']),
      telefono: Leer.texto(m['telefono']),
      correo: Leer.texto(m['correo']),
      rfc: Leer.texto(m['rfc']),
      logoBase64: Leer.textoONulo(m['logoBase64']),
      aplicaIva: Leer.booleano(m['aplicaIva'], d.aplicaIva),
      ivaPct: Leer.decimal(m['ivaPct'], d.ivaPct),
      descuentoMaximoEmpleadoPct: Leer.decimal(
          m['descuentoMaximoEmpleadoPct'], d.descuentoMaximoEmpleadoPct),
      vigenciaDias: Leer.entero(m['vigenciaDias'], d.vigenciaDias),
      tiempoEntrega: Leer.texto(m['tiempoEntrega'], d.tiempoEntrega),
      condiciones: Leer.texto(m['condiciones'], d.condiciones),
      prefijoFolio: Leer.texto(m['prefijoFolio'], d.prefijoFolio),
      desperdicioPct: Leer.decimal(m['desperdicioPct'], d.desperdicioPct),
      areaMinimaM2: Leer.decimal(m['areaMinimaM2'], d.areaMinimaM2),
      margenPct: Leer.decimal(m['margenPct'], d.margenPct),
      medidaMaximaCm: Leer.decimal(m['medidaMaximaCm'], d.medidaMaximaCm),
      redondeoCm: Leer.decimal(m['redondeoCm'], d.redondeoCm),
      moneda: Leer.texto(m['moneda'], d.moneda),
    );
  }

  Map<String, dynamic> aMapa() => {
        'nombre': nombre.trim(),
        'direccion': direccion.trim(),
        'telefono': telefono.trim(),
        'correo': correo.trim(),
        'rfc': rfc.trim().toUpperCase(),
        'logoBase64': logoBase64,
        'aplicaIva': aplicaIva,
        'ivaPct': ivaPct,
        'descuentoMaximoEmpleadoPct': descuentoMaximoEmpleadoPct,
        'vigenciaDias': vigenciaDias,
        'tiempoEntrega': tiempoEntrega.trim(),
        'condiciones': condiciones.trim(),
        'prefijoFolio': prefijoFolio.trim().toUpperCase(),
        'desperdicioPct': desperdicioPct,
        'areaMinimaM2': areaMinimaM2,
        'margenPct': margenPct,
        'medidaMaximaCm': medidaMaximaCm,
        'redondeoCm': redondeoCm,
        'moneda': moneda,
      };
}
