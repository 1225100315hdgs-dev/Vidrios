import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import 'presupuesto.dart';

/// Lista de corte para el taller (función pura, probada): las piezas
/// agrupadas por vidrio, con medidas ancho × alto, cantidad y los m² que hay
/// que comprar o tomar del almacén. Sin precios: es para quien corta.
class ListaCorte {
  const ListaCorte._();

  static String texto(Presupuesto p) {
    final grupos = <String, List<ElementoPresupuesto>>{};
    for (final e in p.elementos) {
      grupos.putIfAbsent(e.descripcionMaterial, () => []).add(e);
    }
    final b = StringBuffer()
      ..writeln('LISTA DE CORTE · ${p.folio}')
      ..writeln('Cliente: ${p.clienteNombre} · ${Fechas.corta(p.fecha)}')
      ..writeln('Medidas: ancho × alto en cm');
    var totalPiezas = 0;
    for (final g in grupos.entries) {
      var m2 = 0.0;
      var piezas = 0;
      b
        ..writeln()
        ..writeln(g.key.isEmpty ? 'Vidrio sin especificar' : g.key.toUpperCase());
      for (final e in g.value) {
        m2 += e.anchoCm * e.altoCm / 10000 * e.cantidad;
        piezas += e.cantidad;
        final extras = [
          if (e.pulirCantos) 'pulir cantos',
          if (e.perforaciones > 0) '${e.perforaciones} perf.',
        ];
        b.writeln('• ${e.cantidad} × ${Numero.medida(e.anchoCm)} × '
            '${Numero.medida(e.altoCm)}  ${e.nombre}'
            '${extras.isEmpty ? '' : ' (${extras.join(', ')})'}'
            '${e.observaciones.trim().isEmpty ? '' : ' · ${e.observaciones.trim()}'}');
      }
      totalPiezas += piezas;
      b.writeln('  Subtotal: $piezas pza · ${Numero.area(m2)}');
    }
    b
      ..writeln()
      ..writeln('Total: $totalPiezas pieza(s)');
    final notas = p.observaciones.trim();
    if (notas.isNotEmpty) b.writeln('Notas: $notas');
    return b.toString().trimRight();
  }
}
