/// Asistente de recomendación: con unas pocas respuestas sugiere el tipo de
/// vidrio, el grosor y el acabado, con las razones para explicárselas al
/// cliente. Es una guía práctica de taller, no un cálculo estructural: en
/// medidas fuera de lo común conviene confirmar con el proveedor.
library;

enum Espacio {
  ventana('Ventana'),
  bano('Cancel de baño'),
  puerta('Puerta de cristal'),
  barandal('Barandal o fachada'),
  division('División de oficina'),
  vitrina('Vitrina o mueble'),
  mesa('Cubierta de mesa'),
  espejo('Espejo decorativo');

  const Espacio(this.etiqueta);
  final String etiqueta;
}

enum Prioridad {
  privacidad('Privacidad'),
  seguridad('Seguridad'),
  estetica('Estética'),
  sol('Menos sol y calor'),
  economico('Lo más económico');

  const Prioridad(this.etiqueta);
  final String etiqueta;
}

enum Tamano {
  chico('Chico', 'menos de 1 m²'),
  mediano('Mediano', 'de 1 a 2.5 m²'),
  grande('Grande', 'más de 2.5 m²');

  const Tamano(this.etiqueta, this.detalle);
  final String etiqueta;
  final String detalle;
}

/// Respuestas del cliente.
class RespuestasAsistente {
  const RespuestasAsistente({
    required this.espacio,
    required this.prioridad,
    required this.tamano,
    this.ninosOTransito = false,
  });

  final Espacio espacio;
  final Prioridad prioridad;
  final Tamano tamano;

  /// Hay niños, mascotas o paso frecuente de personas junto al vidrio.
  final bool ninosOTransito;
}

/// Sugerencia del asistente.
class Recomendacion {
  const Recomendacion({
    required this.vidrio,
    required this.grosorMm,
    required this.acabado,
    required this.razones,
    this.alternativa,
    this.advertencias = const [],
  });

  /// Tipo de vidrio, p. ej. "Templado esmerilado".
  final String vidrio;

  /// Grosor en milímetros; los laminados se escriben como "6+6".
  final String grosorMm;

  /// Acabado de cantos o tratamiento sugerido.
  final String acabado;
  final List<String> razones;
  final String? alternativa;
  final List<String> advertencias;

  String get titulo => '$vidrio $grosorMm mm';

  /// Texto listo para mandar al cliente por WhatsApp.
  String textoParaCliente({String negocio = '', String? cliente}) {
    final b = StringBuffer()
      ..writeln(cliente == null || cliente.isEmpty ? 'Hola,' : 'Hola $cliente,')
      ..writeln('para tu proyecto te recomendamos:')
      ..writeln()
      ..writeln('• Vidrio: $titulo')
      ..writeln('• Acabado: $acabado');
    if (razones.isNotEmpty) {
      b
        ..writeln()
        ..writeln('¿Por qué?');
      for (final r in razones) {
        b.writeln('• $r');
      }
    }
    if (alternativa != null) {
      b
        ..writeln()
        ..writeln('Otra opción: $alternativa');
    }
    if (advertencias.isNotEmpty) {
      b.writeln();
      for (final a in advertencias) {
        b.writeln('Importante: $a');
      }
    }
    if (negocio.isNotEmpty) {
      b
        ..writeln()
        ..writeln('— $negocio');
    }
    return b.toString().trimRight();
  }
}

class AsistenteVidrio {
  AsistenteVidrio._();

  static const _templadoObligatorio =
      'En este uso el vidrio debe ser templado o laminado: si se rompe, no '
      'deja filos peligrosos.';

  static Recomendacion recomendar(RespuestasAsistente r) {
    final grande = r.tamano == Tamano.grande;
    final chico = r.tamano == Tamano.chico;
    return switch (r.espacio) {
      Espacio.bano => _bano(r, grande),
      Espacio.puerta => _puerta(r),
      Espacio.barandal => _barandal(r),
      Espacio.division => _division(r),
      Espacio.ventana => _ventana(r, chico, grande),
      Espacio.vitrina => _vitrina(r),
      Espacio.mesa => _mesa(r, grande),
      Espacio.espejo => _espejo(r, chico),
    };
  }

  static Recomendacion _bano(RespuestasAsistente r, bool grande) {
    final grosor = grande ? '8' : '6';
    return switch (r.prioridad) {
      Prioridad.privacidad => Recomendacion(
          vidrio: 'Templado esmerilado',
          grosorMm: grosor,
          acabado: 'Canto pulido',
          razones: const [
            'El esmerilado deja pasar la luz pero no deja ver hacia adentro.',
            'Disimula las manchas de agua y sarro.',
          ],
          alternativa: 'Templado claro con vinil esmerilado (más económico de cambiar).',
          advertencias: const [_templadoObligatorio],
        ),
      Prioridad.estetica => Recomendacion(
          vidrio: 'Templado claro',
          grosorMm: grande ? '10' : '8',
          acabado: 'Canto pulido brillante y herrajes de acero inoxidable',
          razones: const [
            'El vidrio claro hace que el baño se vea más amplio.',
            'Más grosor se siente más firme y se ve más elegante.',
          ],
          alternativa: 'Templado extra claro (sin tono verde) para un acabado premium.',
          advertencias: const [_templadoObligatorio],
        ),
      Prioridad.economico => Recomendacion(
          vidrio: 'Templado claro',
          grosorMm: '6',
          acabado: 'Canto pulido, cancel corredizo de aluminio',
          razones: const [
            'Es la opción más común y económica para cancel de baño.',
            'El cancel corredizo usa menos herrajes que el abatible.',
          ],
          advertencias: const [_templadoObligatorio],
        ),
      _ => Recomendacion(
          vidrio: 'Templado claro',
          grosorMm: grosor,
          acabado: 'Canto pulido',
          razones: const [
            'El templado es hasta 5 veces más resistente que el vidrio normal.',
            'Si se rompe, se hace pedacitos sin filo.',
          ],
          alternativa: 'Templado esmerilado si también se busca privacidad.',
          advertencias: const [_templadoObligatorio],
        ),
    };
  }

  static Recomendacion _puerta(RespuestasAsistente r) => Recomendacion(
        vidrio: r.prioridad == Prioridad.privacidad ? 'Templado esmerilado' : 'Templado claro',
        grosorMm: '10',
        acabado: 'Canto pulido, herrajes de piso o bisagras hidráulicas',
        razones: const [
          '10 mm es el grosor estándar para puertas de cristal sin marco.',
          'Soporta el uso diario y los golpes de la puerta al cerrar.',
        ],
        alternativa: r.prioridad == Prioridad.seguridad
            ? 'Laminado templado 5+5 para que no se caiga aunque se estrelle.'
            : null,
        advertencias: const [_templadoObligatorio],
      );

  static Recomendacion _barandal(RespuestasAsistente r) => const Recomendacion(
        vidrio: 'Laminado templado',
        grosorMm: '6+6',
        acabado: 'Canto pulido, sujeción con botones o perfil de aluminio',
        razones: [
          'Si una hoja se rompe, la película mantiene el vidrio en su lugar.',
          'Es lo recomendado donde hay riesgo de caída.',
        ],
        alternativa: 'Laminado 8+8 en tramos muy largos o en exteriores con viento.',
        advertencias: [
          'En barandales no se debe usar vidrio templado simple: si se rompe, '
              'el hueco queda abierto.',
        ],
      );

  static Recomendacion _division(RespuestasAsistente r) => Recomendacion(
        vidrio: r.prioridad == Prioridad.privacidad ? 'Templado esmerilado' : 'Templado claro',
        grosorMm: '10',
        acabado: 'Canto pulido, perfil de aluminio de piso a techo',
        razones: [
          'Separa el espacio sin quitar la luz natural.',
          if (r.prioridad == Prioridad.privacidad)
            'Se puede combinar con franjas de vinil esmerilado a la altura de la vista.',
        ],
        advertencias: const [_templadoObligatorio],
      );

  static Recomendacion _ventana(RespuestasAsistente r, bool chico, bool grande) {
    final base = grande ? '6' : (chico ? '4' : '6');
    final seguridadExtra = r.ninosOTransito
        ? const ['Con niños o paso frecuente, el laminado evita cortadas si se rompe.']
        : const <String>[];
    return switch (r.prioridad) {
      Prioridad.privacidad => Recomendacion(
          vidrio: 'Esmerilado (satinado)',
          grosorMm: base,
          acabado: 'Sin acabado de canto (va dentro del marco)',
          razones: const [
            'Deja pasar la luz pero no se ve hacia adentro.',
            'Ideal para baños y ventanas que dan a la calle.',
          ],
          alternativa: 'Vidrio claro con película esmerilada: se puede quitar después.',
        ),
      Prioridad.sol => Recomendacion(
          vidrio: 'Reflecta (filtrasol) bronce o humo',
          grosorMm: '6',
          acabado: 'Sin acabado de canto',
          razones: const [
            'Refleja parte del sol y reduce el calor dentro de la casa.',
            'De día da privacidad desde afuera.',
          ],
          alternativa: 'Vidrio claro con película de control solar.',
          advertencias: const [
            'De noche, con la luz encendida adentro, sí se ve desde afuera.',
          ],
        ),
      Prioridad.seguridad => Recomendacion(
          vidrio: 'Laminado claro',
          grosorMm: grande ? '4+4' : '3+3',
          acabado: 'Sin acabado de canto',
          razones: [
            'Si se rompe, los pedazos se quedan pegados a la película.',
            'Dificulta que alguien entre rompiendo la ventana.',
            ...seguridadExtra,
          ],
        ),
      Prioridad.estetica => Recomendacion(
          vidrio: 'Claro',
          grosorMm: '6',
          acabado: 'Sin acabado de canto, perfil de aluminio negro o natural',
          razones: const [
            'Máxima transparencia y luz natural.',
            '6 mm se siente firme y aísla mejor el ruido que 4 mm.',
          ],
          alternativa: 'Doble vidrio (vidrio aislante) si se busca menos ruido.',
        ),
      Prioridad.economico => Recomendacion(
          vidrio: 'Claro',
          grosorMm: base,
          acabado: 'Sin acabado de canto',
          razones: [
            'Es el vidrio más económico.',
            chico
                ? '4 mm alcanza para ventanas chicas.'
                : 'En ventanas medianas o grandes, 6 mm evita que vibre con el viento.',
            ...seguridadExtra,
          ],
        ),
    };
  }

  static Recomendacion _vitrina(RespuestasAsistente r) => Recomendacion(
        vidrio: r.ninosOTransito || r.prioridad == Prioridad.seguridad
            ? 'Templado claro'
            : 'Claro',
        grosorMm: '6',
        acabado: r.prioridad == Prioridad.estetica ? 'Canto biselado' : 'Canto pulido',
        razones: const [
          'El canto pulido evita cortadas al tocar las orillas.',
          'Repisas de 6 mm aguantan bien objetos de uso diario.',
        ],
        alternativa: 'Repisas de 8 mm si van a cargar mucho peso o miden más de 80 cm.',
      );

  static Recomendacion _mesa(RespuestasAsistente r, bool grande) => Recomendacion(
        vidrio: 'Templado claro',
        grosorMm: grande ? '10' : '8',
        acabado: r.prioridad == Prioridad.estetica
            ? 'Canto biselado y esquinas redondeadas'
            : 'Canto pulido y esquinas redondeadas',
        razones: const [
          'Las esquinas redondeadas evitan golpes, sobre todo con niños.',
          'El templado resiste golpes y cambios de temperatura (platos calientes).',
        ],
        alternativa: 'Vidrio claro de 6 mm solo como protector encima de una mesa de madera.',
      );

  static Recomendacion _espejo(RespuestasAsistente r, bool chico) => Recomendacion(
        vidrio: 'Espejo',
        grosorMm: chico ? '4' : '6',
        acabado: r.prioridad == Prioridad.estetica ? 'Canto biselado' : 'Canto pulido',
        razones: [
          'El biselado le da un marco de luz elegante sin necesidad de moldura.',
          if (!chico) 'En espejos grandes, 6 mm evita que la imagen se vea deformada.',
        ],
        alternativa: 'Espejo con luz LED integrada para baños y tocadores.',
        advertencias: r.ninosOTransito || r.prioridad == Prioridad.seguridad
            ? const ['Ponle película de seguridad por detrás: si se rompe, no se cae.']
            : const [],
      );
}
