import '../../presupuestos/domain/presupuesto.dart';

/// Metas, racha, nivel y logros del negocio. Todo se calcula con las
/// cotizaciones que ya existen: no se guarda nada nuevo en la nube.
class Metas {
  Metas._();

  static const _meses = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
    'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  static String nombreMes(DateTime d) => _meses[d.month - 1];

  static String claveMes(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

  static DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Cuándo se aprobó: el cambio a "aceptado" del historial, o la fecha de
  /// la cotización si no quedó registrado.
  static DateTime fechaAprobada(Presupuesto p) {
    for (final c in p.historial.reversed) {
      if (c.estado == EstadoPresupuesto.aceptado) return c.fecha;
    }
    return p.fecha;
  }

  static Iterable<Presupuesto> aprobadas(Iterable<Presupuesto> lista) =>
      lista.where((p) => p.estado == EstadoPresupuesto.aceptado);

  /// Lo vendido (aprobado) en el mes de [ahora].
  static int vendidoMes(Iterable<Presupuesto> lista, DateTime ahora) {
    var total = 0;
    for (final p in aprobadas(lista)) {
      final f = fechaAprobada(p);
      if (f.year == ahora.year && f.month == ahora.month) total += p.totalCentavos;
    }
    return total;
  }

  /// Días seguidos (hasta hoy, o hasta ayer si hoy aún no hay) con al menos
  /// una cotización que no sea borrador.
  static int racha(Iterable<Presupuesto> lista, DateTime ahora) {
    final dias = {
      for (final p in lista)
        if (p.estado != EstadoPresupuesto.borrador) _dia(p.fecha)
    };
    var d = _dia(ahora);
    if (!dias.contains(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (dias.contains(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  /// Reto del día: cotizaciones hechas hoy (sin borradores).
  static const retoDiario = 3;
  static int cotizacionesHoy(Iterable<Presupuesto> lista, DateTime ahora) {
    final hoy = _dia(ahora);
    return lista
        .where((p) => p.estado != EstadoPresupuesto.borrador && _dia(p.fecha) == hoy)
        .length;
  }
}

/// Progreso hacia la meta de ventas del mes.
class ProgresoMeta {
  const ProgresoMeta({
    required this.metaCentavos,
    required this.vendidoCentavos,
    required this.diasRestantes,
  });

  final int metaCentavos;
  final int vendidoCentavos;

  /// Días que quedan del mes, contando hoy.
  final int diasRestantes;

  bool get definida => metaCentavos > 0;
  double get fraccion => definida ? (vendidoCentavos / metaCentavos).clamp(0.0, 1.0) : 0;
  int get porcentaje => definida ? (vendidoCentavos * 100 ~/ metaCentavos) : 0;
  bool get cumplida => definida && vendidoCentavos >= metaCentavos;
  int get faltanCentavos => definida ? (metaCentavos - vendidoCentavos).clamp(0, metaCentavos) : 0;

  /// Cuánto hay que vender por día para llegar.
  int get porDiaCentavos =>
      faltanCentavos == 0 ? 0 : (faltanCentavos / diasRestantes.clamp(1, 31)).ceil();

  static ProgresoMeta calcular(Iterable<Presupuesto> lista, int metaCentavos, DateTime ahora) {
    final finMes = DateTime(ahora.year, ahora.month + 1, 0);
    return ProgresoMeta(
      metaCentavos: metaCentavos,
      vendidoCentavos: Metas.vendidoMes(lista, ahora),
      diasRestantes: finMes.day - ahora.day + 1,
    );
  }
}

/// Nivel del negocio por experiencia: 10 por cotización y 50 por aprobada.
class Nivel {
  const Nivel(this.numero, this.nombre, this.desde, this.hasta, this.xp);

  final int numero;
  final String nombre;
  final int desde;

  /// XP para el siguiente nivel (null = nivel máximo).
  final int? hasta;
  final int xp;

  double get fraccion =>
      hasta == null ? 1 : ((xp - desde) / (hasta! - desde)).clamp(0.0, 1.0);
  int get faltan => hasta == null ? 0 : hasta! - xp;

  static const _niveles = [
    (0, 'Aprendiz'),
    (100, 'Cortador'),
    (400, 'Oficial vidriero'),
    (1000, 'Maestro vidriero'),
    (2500, 'Experto en cristal'),
    (5000, 'Leyenda del vidrio'),
  ];

  static int experiencia(Iterable<Presupuesto> lista) {
    var xp = 0;
    for (final p in lista) {
      if (p.estado == EstadoPresupuesto.borrador) continue;
      xp += 10;
      if (p.estado == EstadoPresupuesto.aceptado) xp += 50;
    }
    return xp;
  }

  static Nivel de(int xp) {
    var i = 0;
    while (i + 1 < _niveles.length && xp >= _niveles[i + 1].$1) {
      i++;
    }
    final siguiente = i + 1 < _niveles.length ? _niveles[i + 1].$1 : null;
    return Nivel(i + 1, _niveles[i].$2, _niveles[i].$1, siguiente, xp);
  }
}

/// Qué tan difícil es un logro: cambia el color de su insignia.
enum Rareza {
  comun('Común'),
  raro('Raro'),
  epico('Épico'),
  legendario('Legendario');

  const Rareza(this.nombre);
  final String nombre;
}

/// Un logro (insignia). [actual]/[objetivo] para la barrita de avance.
class Logro {
  const Logro(this.id, this.titulo, this.descripcion, this.actual, this.objetivo);

  final String id;
  final String titulo;
  final String descripcion;
  final int actual;
  final int objetivo;

  bool get logrado => actual >= objetivo;
  double get fraccion => (actual / objetivo).clamp(0.0, 1.0);

  /// Venta que cuenta como "grande" para el logro del mismo nombre.
  static const ventaGrandeCentavos = 1000000;

  Rareza get rareza => switch (id) {
        'primera' || 'reto' || 'venta' || 'racha3' => Rareza.comun,
        'diez' || 'clientes' || 'fieles' || 'ticket' => Rareza.raro,
        'racha7' || 'cierres' || 'meta' || 'mes20' || 'cincuenta' => Rareza.epico,
        _ => Rareza.legendario,
      };

  static List<Logro> calcular(Iterable<Presupuesto> lista, ProgresoMeta meta, DateTime ahora) {
    final hechas = lista.where((p) => p.estado != EstadoPresupuesto.borrador).length;
    final aprobadas = Metas.aprobadas(lista).length;
    final racha = Metas.racha(lista, ahora);
    final clientes = {
      for (final p in lista)
        if (p.clienteId.isNotEmpty) p.clienteId
    }.length;
    final hoy = Metas.cotizacionesHoy(lista, ahora);
    final porCliente = <String, int>{};
    var delMes = 0;
    for (final p in lista) {
      if (p.estado == EstadoPresupuesto.borrador) continue;
      if (p.clienteId.isNotEmpty) porCliente[p.clienteId] = (porCliente[p.clienteId] ?? 0) + 1;
      if (p.fecha.year == ahora.year && p.fecha.month == ahora.month) delMes++;
    }
    final fiel = porCliente.values.fold(0, (a, b) => a > b ? a : b);
    final ventaGrande = Metas.aprobadas(lista).any((p) => p.totalCentavos >= ventaGrandeCentavos);
    return [
      Logro('primera', 'Primer paso', 'Envía tu primera cotización', hechas, 1),
      Logro('reto', 'Reto del día', 'Haz ${Metas.retoDiario} cotizaciones hoy', hoy, Metas.retoDiario),
      Logro('diez', 'Cotizador veloz', 'Llega a 10 cotizaciones', hechas, 10),
      Logro('venta', 'Primera venta', 'Que un cliente apruebe una cotización', aprobadas, 1),
      Logro('racha3', 'En racha', 'Cotiza 3 días seguidos', racha, 3),
      Logro('clientes', 'Clientela', 'Cotiza a 10 clientes distintos', clientes, 10),
      Logro('racha7', 'Semana perfecta', 'Cotiza 7 días seguidos', racha, 7),
      Logro('cierres', 'Cierre de oro', 'Logra 10 cotizaciones aprobadas', aprobadas, 10),
      Logro('meta', 'Meta cumplida', 'Alcanza tu meta de ventas del mes',
          meta.cumplida ? 1 : 0, 1),
      Logro('cincuenta', 'Maestro cotizador', 'Llega a 50 cotizaciones', hechas, 50),
      Logro('fieles', 'Cliente fiel', 'Cotiza 3 veces a un mismo cliente', fiel, 3),
      Logro('ticket', 'Venta grande', 'Que te aprueben una cotización de \$10,000 o más', ventaGrande ? 1 : 0, 1),
      Logro('mes20', 'Mes productivo', 'Haz 20 cotizaciones en un mes', delMes, 20),
      Logro('cierres25', 'Vendedor estrella', 'Logra 25 cotizaciones aprobadas', aprobadas, 25),
      Logro('racha30', 'Imparable', 'Cotiza 30 días seguidos', racha, 30),
      Logro('cien', 'Centenario', 'Llega a 100 cotizaciones', hechas, 100),
    ];
  }
}

/// Nivel del cliente según sus puntos acumulados (los ganados, sin restar canjes).
class NivelCliente {
  const NivelCliente(this.nombre, this.desde, this.hasta, this.ganados);

  final String nombre;
  final int desde;
  final int? hasta;
  final int ganados;

  double get fraccion =>
      hasta == null ? 1 : ((ganados - desde) / (hasta! - desde)).clamp(0.0, 1.0);
  int get faltan => hasta == null ? 0 : hasta! - ganados;
  String? get siguiente => switch (nombre) {
        'Bronce' => 'Plata',
        'Plata' => 'Oro',
        'Oro' => 'Diamante',
        _ => null,
      };

  static const _niveles = [(0, 'Bronce'), (300, 'Plata'), (1000, 'Oro'), (3000, 'Diamante')];

  static NivelCliente de(int ganados) {
    var i = 0;
    while (i + 1 < _niveles.length && ganados >= _niveles[i + 1].$1) {
      i++;
    }
    final sig = i + 1 < _niveles.length ? _niveles[i + 1].$1 : null;
    return NivelCliente(_niveles[i].$2, _niveles[i].$1, sig, ganados);
  }
}
