import '../../../core/utilidades/dinero.dart';

/// Datos para cobrar anticipos sin pasarela de pago: una liga de pago que el
/// negocio crea gratis en su app de cobro (Mercado Pago, Clip, etc.) y/o sus
/// datos de transferencia. Se guardan en la nube para que el cliente con
/// cuenta pague desde la app.
class DatosCobro {
  const DatosCobro({
    this.ligaPago = '',
    this.banco = '',
    this.titular = '',
    this.clabe = '',
    this.porcentajeAnticipo = 50,
  });

  final String ligaPago;
  final String banco;
  final String titular;
  final String clabe;
  final int porcentajeAnticipo;

  bool get configurado => ligaPago.isNotEmpty || clabe.isNotEmpty;

  static bool ligaValida(String v) {
    final u = Uri.tryParse(v.trim());
    return v.trim().isEmpty || (u != null && u.scheme == 'https' && u.host.contains('.'));
  }

  static bool clabeValida(String v) {
    final d = v.replaceAll(RegExp(r'\D'), '');
    return d.isEmpty || d.length == 18;
  }

  /// Anticipo redondeado a pesos completos.
  int anticipoCentavos(int totalCentavos) {
    final pct = porcentajeAnticipo.clamp(1, 100);
    final c = totalCentavos * pct / 100;
    return ((c / 100).ceil()) * 100;
  }

  Map<String, Object> aMapa() => {
        'ligaPago': ligaPago.trim(),
        'banco': banco.trim(),
        'titular': titular.trim(),
        'clabe': clabe.replaceAll(RegExp(r'\D'), ''),
        'porcentajeAnticipo': porcentajeAnticipo,
      };

  factory DatosCobro.desdeMapa(Map<String, Object?> m) => DatosCobro(
        ligaPago: (m['ligaPago'] as String?) ?? '',
        banco: (m['banco'] as String?) ?? '',
        titular: (m['titular'] as String?) ?? '',
        clabe: (m['clabe'] as String?) ?? '',
        porcentajeAnticipo: (m['porcentajeAnticipo'] as int?) ?? 50,
      );

  /// Mensaje de WhatsApp para pedir el anticipo de una cotización.
  String mensajeAnticipo({
    required String cliente,
    required String folio,
    required int totalCentavos,
    String negocio = '',
  }) {
    final nombre = cliente.trim().split(RegExp(r'\s+')).first;
    final anticipo = anticipoCentavos(totalCentavos);
    final b = StringBuffer()
      ..writeln(nombre.isEmpty ? 'Hola,' : 'Hola $nombre,')
      ..writeln('para iniciar tu trabajo ($folio) el anticipo es de '
          '${Dinero.formatear(anticipo)} ($porcentajeAnticipo % de '
          '${Dinero.formatear(totalCentavos)}).');
    if (ligaPago.isNotEmpty) {
      b
        ..writeln()
        ..writeln('Paga con tarjeta aquí: $ligaPago');
    }
    if (clabe.isNotEmpty) {
      b
        ..writeln()
        ..writeln('O por transferencia:');
      if (banco.isNotEmpty) b.writeln('Banco: $banco');
      if (titular.isNotEmpty) b.writeln('A nombre de: $titular');
      b
        ..writeln('CLABE: $clabe')
        ..writeln('Concepto: $folio');
    }
    b
      ..writeln()
      ..writeln('Mándanos tu comprobante por aquí. ¡Gracias!');
    if (negocio.trim().isNotEmpty) b.writeln('— ${negocio.trim()}');
    return b.toString().trim();
  }
}
