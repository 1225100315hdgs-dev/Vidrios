import '../../presupuestos/domain/presupuesto.dart';

enum PeriodoReporte {
  mes('Este mes'),
  tresMeses('3 meses'),
  anio('12 meses'),
  todo('Todo');

  const PeriodoReporte(this.etiqueta);
  final String etiqueta;

  /// Fecha desde la que cuenta el periodo (null = sin límite).
  DateTime? desde(DateTime ahora) => switch (this) {
    mes => DateTime(ahora.year, ahora.month),
    tresMeses => DateTime(ahora.year, ahora.month - 2),
    anio => DateTime(ahora.year, ahora.month - 11),
    todo => null,
  };
}

class FilaReporte {
  const FilaReporte(this.nombre, {this.cantidad = 0, this.aprobadas = 0, this.centavos = 0, this.m2 = 0});
  final String nombre;
  final int cantidad;
  final int aprobadas;
  final int centavos;
  final double m2;
}

/// Números del negocio en un periodo (función pura).
class Reporte {
  const Reporte({
    required this.cotizaciones,
    required this.aprobadas,
    required this.rechazadas,
    required this.cotizadoCentavos,
    required this.aprobadoCentavos,
    required this.porMes,
    required this.porMaterial,
    required this.porEmpleado,
    required this.motivosRechazo,
  });

  final int cotizaciones;
  final int aprobadas;
  final int rechazadas;
  final int cotizadoCentavos;
  final int aprobadoCentavos;

  /// Mes ("2026-12") → aprobado en centavos, en orden.
  final List<(String mes, int cotizado, int aprobado)> porMes;
  final List<FilaReporte> porMaterial;
  final List<FilaReporte> porEmpleado;
  final Map<String, int> motivosRechazo;

  /// % de cotizaciones decididas (aprobadas + rechazadas) que se aprobaron.
  double get tasaAprobacion {
    final decididas = aprobadas + rechazadas;
    return decididas == 0 ? 0 : aprobadas / decididas;
  }

  int get ticketPromedio => aprobadas == 0 ? 0 : aprobadoCentavos ~/ aprobadas;

  static const _meses = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

  static String etiquetaMes(String clave) {
    final partes = clave.split('-');
    final m = int.tryParse(partes.last) ?? 1;
    return '${_meses[(m - 1).clamp(0, 11)]} ${partes.first.substring(2)}';
  }

  static Reporte calcular(List<Presupuesto> todos, PeriodoReporte periodo, DateTime ahora) {
    final desde = periodo.desde(ahora);
    final lista = [
      for (final p in todos)
        if (p.estado != EstadoPresupuesto.borrador &&
            p.estado != EstadoPresupuesto.cancelado &&
            (desde == null || !p.fecha.isBefore(desde)))
          p,
    ];
    var aprobadas = 0, rechazadas = 0, cotizado = 0, aprobado = 0;
    final mesCot = <String, int>{}, mesApr = <String, int>{};
    final mat = <String, (int, int, int, double)>{};
    final emp = <String, (int, int, int)>{};
    final motivos = <String, int>{};

    String claveMes(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

    for (final p in lista) {
      final total = p.totalCentavos;
      final ok = p.estado == EstadoPresupuesto.aceptado;
      cotizado += total;
      final k = claveMes(p.fecha);
      mesCot[k] = (mesCot[k] ?? 0) + total;
      if (ok) {
        aprobadas++;
        aprobado += total;
        mesApr[k] = (mesApr[k] ?? 0) + total;
      }
      if (p.estado == EstadoPresupuesto.rechazado) {
        rechazadas++;
        final m = p.motivoRechazo?.etiqueta ?? 'Sin motivo';
        motivos[m] = (motivos[m] ?? 0) + 1;
      }
      final nombreEmp = p.creadoPorNombre.isEmpty ? 'Sin nombre' : p.creadoPorNombre;
      final e = emp[nombreEmp] ?? (0, 0, 0);
      emp[nombreEmp] = (e.$1 + 1, e.$2 + (ok ? 1 : 0), e.$3 + (ok ? total : 0));
      if (ok) {
        for (final el in p.elementos) {
          final nombre = el.descripcionMaterial.isEmpty ? 'Sin material' : el.descripcionMaterial;
          final area = el.anchoCm * el.altoCm / 10000 * el.cantidad;
          final importe = (el.precioM2Centavos * area).round();
          final x = mat[nombre] ?? (0, 0, 0, 0.0);
          mat[nombre] = (x.$1 + el.cantidad, 0, x.$3 + importe, x.$4 + area);
        }
      }
    }

    // Meses del periodo (máximo 12) aunque no tengan datos.
    final meses = <String>[];
    final inicio =
        desde ??
        (lista.isEmpty
            ? DateTime(ahora.year, ahora.month)
            : lista.map((p) => p.fecha).reduce((a, b) => a.isBefore(b) ? a : b));
    var cursor = DateTime(inicio.year, inicio.month);
    final fin = DateTime(ahora.year, ahora.month);
    while (!cursor.isAfter(fin)) {
      meses.add(claveMes(cursor));
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    final ultimos = meses.length > 12 ? meses.sublist(meses.length - 12) : meses;

    return Reporte(
      cotizaciones: lista.length,
      aprobadas: aprobadas,
      rechazadas: rechazadas,
      cotizadoCentavos: cotizado,
      aprobadoCentavos: aprobado,
      porMes: [for (final m in ultimos) (m, mesCot[m] ?? 0, mesApr[m] ?? 0)],
      porMaterial: [
        for (final e in mat.entries) FilaReporte(e.key, cantidad: e.value.$1, centavos: e.value.$3, m2: e.value.$4),
      ]..sort((a, b) => b.m2.compareTo(a.m2)),
      porEmpleado: [
        for (final e in emp.entries)
          FilaReporte(e.key, cantidad: e.value.$1, aprobadas: e.value.$2, centavos: e.value.$3),
      ]..sort((a, b) => b.centavos.compareTo(a.centavos)),
      motivosRechazo: motivos,
    );
  }

  /// Resumen en texto (sin datos de clientes) para que la IA lo analice.
  String resumenTexto(String periodo) {
    String pesos(int c) => '\$${(c / 100).toStringAsFixed(0)}';
    final b = StringBuffer()
      ..writeln('Periodo: $periodo')
      ..writeln('Cotizaciones: $cotizaciones (aprobadas $aprobadas, rechazadas $rechazadas)')
      ..writeln('Tasa de aprobación: ${(tasaAprobacion * 100).toStringAsFixed(0)} %')
      ..writeln(
        'Cotizado: ${pesos(cotizadoCentavos)}; aprobado: ${pesos(aprobadoCentavos)}; '
        'ticket promedio: ${pesos(ticketPromedio)}',
      )
      ..writeln('Por mes (cotizado / aprobado):');
    for (final m in porMes) {
      b.writeln('  ${etiquetaMes(m.$1)}: ${pesos(m.$2)} / ${pesos(m.$3)}');
    }
    if (porMaterial.isNotEmpty) {
      b.writeln('Vidrios aprobados (m² / importe):');
      for (final f in porMaterial.take(8)) {
        b.writeln('  ${f.nombre}: ${f.m2.toStringAsFixed(1)} m² / ${pesos(f.centavos)}');
      }
    }
    if (porEmpleado.length > 1) {
      b.writeln('Por quien cotizó (aprobadas de cotizadas):');
      for (final f in porEmpleado) {
        b.writeln('  ${f.nombre}: ${f.aprobadas} de ${f.cantidad}');
      }
    }
    if (motivosRechazo.isNotEmpty) {
      b.writeln(
        'Motivos de rechazo: '
        '${motivosRechazo.entries.map((e) => '${e.key} (${e.value})').join(', ')}',
      );
    }
    return b.toString().trim();
  }

  /// Filas para exportar las cotizaciones del periodo a CSV (Excel).
  static List<String> get encabezadosCsv => const [
    'Folio',
    'Fecha',
    'Cliente',
    'Teléfono',
    'Estado',
    'Trabajo',
    'Piezas',
    'm²',
    'Total',
    'Elaboró',
    'Motivo de rechazo',
  ];

  static List<List<Object?>> filasCsv(List<Presupuesto> todos, PeriodoReporte periodo, DateTime ahora) {
    final desde = periodo.desde(ahora);
    String d(DateTime f) => '${f.year}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';
    return [
      for (final p in todos)
        if (desde == null || !p.fecha.isBefore(desde))
          [
            p.folio,
            d(p.fecha),
            p.clienteNombre,
            p.clienteTelefono,
            p.estadoEfectivo(ahora).etiqueta,
            p.tipoTrabajo.etiqueta,
            p.elementos.fold<int>(0, (s, e) => s + e.cantidad),
            p.elementos.fold<double>(0, (s, e) => s + e.anchoCm * e.altoCm / 10000 * e.cantidad).toStringAsFixed(2),
            (p.totalCentavos / 100).toStringAsFixed(2),
            p.creadoPorNombre,
            p.motivoRechazo?.etiqueta ?? '',
          ],
    ];
  }
}
