import 'dart:math';

import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/config/datos_legales.dart';
import '../../../core/utilidades/fechas.dart';
import '../../cobros/domain/cobro.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../trabajo/domain/seguimiento.dart';

enum RespuestaCliente {
  pendiente('pendiente', 'Sin respuesta'),
  aceptada('aceptada', 'Aprobada por el cliente'),
  rechazada('rechazada', 'Rechazada por el cliente');

  const RespuestaCliente(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static RespuestaCliente desde(String? v) =>
      RespuestaCliente.values.firstWhere((e) => e.valor == v, orElse: () => pendiente);
}

/// Enlace público de una cotización (publicos/{token}).
class EnlacePublico {
  const EnlacePublico({
    required this.token,
    required this.presupuestoId,
    required this.respuesta,
    this.respondidoEn,
    this.comentario = '',
  });

  final String token;
  final String presupuestoId;
  final RespuestaCliente respuesta;
  final DateTime? respondidoEn;
  final String comentario;

  String get url => Portal.url(token);

  factory EnlacePublico.desdeMapa(String id, Map<String, dynamic> m) => EnlacePublico(
        token: id,
        presupuestoId: Leer.texto(m['presupuestoId']),
        respuesta: RespuestaCliente.desde(Leer.texto(m['respuesta'])),
        respondidoEn: Fechas.leer(m['respondidoEn']),
        comentario: Leer.texto(m['comentario']),
      );
}

/// Portal del cliente: una página web (public/c.html, en Firebase Hosting)
/// donde el cliente ve su cotización, la aprueba o rechaza y sigue el avance
/// de su trabajo, con un enlace secreto. Solo se publica lo necesario: sin
/// teléfono ni dirección del cliente, sin costos.
class Portal {
  Portal._();

  static const largoToken = 24;
  static const _alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';

  /// Token aleatorio difícil de adivinar (≈ 140 bits).
  static String nuevoToken([Random? azar]) {
    final r = azar ?? Random.secure();
    return String.fromCharCodes(
        List.generate(largoToken, (_) => _alfabeto.codeUnitAt(r.nextInt(_alfabeto.length))));
  }

  static bool tokenValido(String t) => RegExp(r'^[A-Za-z0-9]{24}$').hasMatch(t);

  /// Dirección base del portal, en el mismo sitio que el aviso de privacidad.
  static String get urlBase {
    final aviso = Uri.tryParse(DatosLegales.urlPrivacidad);
    if (aviso == null || !aviso.hasAuthority) return 'https://vidrio-presupuestos-hdgs.web.app/c.html';
    return aviso.replace(path: '/c.html', query: null).toString();
  }

  static String url(String token) => '$urlBase?t=$token';

  /// Siempre con 1 decimal (el milímetro), igual que en la app: «120.0».
  static String _medida(double v) => v.toStringAsFixed(1);

  /// Datos públicos de la cotización. [aFecha] convierte a Timestamp y
  /// [ahoraServidor] es el FieldValue.serverTimestamp() (los pone el repositorio).
  static Map<String, Object?> datos({
    required Presupuesto p,
    required String negocioId,
    required String negocioNombre,
    required String negocioTelefono,
    required EtapaTrabajo etapa,
    required Object Function(DateTime) aFecha,
    required Object ahoraServidor,
    DatosCobro? cobro,
  }) {
    List<ResultadoElemento> res;
    var iva = 0, base = 0;
    try {
      final r = p.resultado;
      res = r.elementos;
      iva = r.iva;
      base = r.baseGravable;
    } catch (_) {
      res = const [];
    }
    final total = p.totalCentavos;
    return {
      'negocioId': negocioId,
      'presupuestoId': p.id,
      'folio': p.folio,
      'fecha': aFecha(p.fecha),
      'vigenteHasta': aFecha(p.vigenteHasta),
      'negocio': {'nombre': negocioNombre, 'telefono': negocioTelefono},
      'clienteNombre': p.clienteNombre,
      'descripcion': p.descripcion,
      'partidas': [
        for (var i = 0; i < p.elementos.length; i++)
          {
            'descripcion': [
              p.elementos[i].nombre,
              p.elementos[i].descripcionMaterial,
            ].where((s) => s.trim().isNotEmpty).join(' · '),
            'medidas':
                '${_medida(p.elementos[i].anchoCm)} × ${_medida(p.elementos[i].altoCm)} cm',
            'cantidad': p.elementos[i].cantidad,
            'importeCentavos': i < res.length ? res[i].subtotal : 0,
          },
      ],
      'subtotalCentavos': base,
      'ivaCentavos': iva,
      'totalCentavos': total,
      'estado': p.estado.valor,
      'etapa': etapa.valor,
      'ligaPago': cobro?.ligaPago ?? '',
      'anticipoCentavos': cobro == null || !cobro.configurado ? 0 : cobro.anticipoCentavos(total),
      'actualizadoEn': ahoraServidor,
    };
  }

  /// Mensaje de WhatsApp con el enlace.
  static String mensaje({required String cliente, required String folio, required String url, String negocio = ''}) {
    final nombre = cliente.trim().split(RegExp(r'\s+')).first;
    return '${nombre.isEmpty ? 'Hola' : 'Hola $nombre'}, aquí puedes ver tu cotización $folio, '
        'aprobarla con un toque y seguir el avance de tu trabajo:\n$url'
        '${negocio.trim().isEmpty ? '' : '\n— ${negocio.trim()}'}';
  }
}
