/// Guía de cuidados para entregar al cliente con su trabajo terminado.
/// Contenido fijo (sin internet) y listo para compartir por WhatsApp.
class TemaCuidado {
  const TemaCuidado({
    required this.id,
    required this.titulo,
    required this.resumen,
    required this.hacer,
    required this.evitar,
  });

  final String id;
  final String titulo;
  final String resumen;
  final List<String> hacer;
  final List<String> evitar;

  String textoParaCliente({String negocio = ''}) {
    final b = StringBuffer()
      ..writeln('Cuidados: $titulo')
      ..writeln(resumen)
      ..writeln()
      ..writeln('Recomendado:');
    for (final h in hacer) {
      b.writeln('✔ $h');
    }
    b
      ..writeln()
      ..writeln('Evita:');
    for (final e in evitar) {
      b.writeln('✖ $e');
    }
    if (negocio.isNotEmpty) {
      b
        ..writeln()
        ..writeln('Cualquier duda, con gusto te ayudamos. — $negocio');
    }
    return b.toString().trimRight();
  }
}

class GuiaCuidados {
  GuiaCuidados._();

  static const temas = <TemaCuidado>[
    TemaCuidado(
      id: 'claro',
      titulo: 'Vidrio claro y templado',
      resumen: 'Ventanas, puertas, mesas y divisiones.',
      hacer: [
        'Limpia con agua tibia y unas gotas de jabón neutro, o con limpiavidrios sin amoniaco.',
        'Seca con un paño de microfibra o un jalador de hule en movimientos de arriba hacia abajo.',
        'Limpia en la sombra: con el sol directo el líquido se seca y deja marcas.',
      ],
      evitar: [
        'Fibras metálicas, estropajos verdes o polvos abrasivos: rayan el vidrio.',
        'Golpear las orillas o esquinas del templado: es su punto débil.',
        'Pegar calcomanías con pegamento fuerte; si lo haces, retíralas con alcohol, nunca con navaja.',
      ],
    ),
    TemaCuidado(
      id: 'bano',
      titulo: 'Cancel de baño',
      resumen: 'Para que el vidrio no se manche de sarro y los rieles duren.',
      hacer: [
        'Al terminar de bañarte, pasa un jalador de hule por el vidrio: evita el sarro.',
        'Una vez por semana limpia con vinagre blanco y agua (mitad y mitad); enjuaga y seca.',
        'Limpia el riel inferior para que no se acumule agua ni cabello.',
        'Deja la puerta un poco abierta para que se ventile y no salga moho.',
      ],
      evitar: [
        'Cloro o productos con ácido muriático: dañan el aluminio y los empaques.',
        'Colgar toallas pesadas de la puerta o del jaladera.',
        'Forzar la puerta si se atora: llámanos para ajustar las ruedas.',
      ],
    ),
    TemaCuidado(
      id: 'esmerilado',
      titulo: 'Vidrio esmerilado o satinado',
      resumen: 'Su superficie mate atrapa grasa con facilidad; necesita un poco más de cuidado.',
      hacer: [
        'Limpia la cara esmerilada con agua y jabón neutro, con un paño suave.',
        'Para huellas de dedos, usa alcohol isopropílico diluido en agua.',
        'Enjuaga bien para que no queden restos de jabón.',
      ],
      evitar: [
        'Limpiadores con aceite, silicón o cera: dejan manchas oscuras difíciles de quitar.',
        'Marcadores o cinta adhesiva sobre la cara esmerilada.',
      ],
    ),
    TemaCuidado(
      id: 'espejo',
      titulo: 'Espejos',
      resumen: 'El enemigo del espejo es la humedad en sus orillas.',
      hacer: [
        'Rocía el limpiador sobre el paño, no directo sobre el espejo.',
        'Seca muy bien las orillas, sobre todo en baños.',
        'Ventila el baño para reducir el vapor.',
      ],
      evitar: [
        'Que escurra líquido por las orillas: oxida la plata y aparecen manchas negras.',
        'Limpiadores con amoniaco o vinagre en los cantos.',
      ],
    ),
    TemaCuidado(
      id: 'pelicula',
      titulo: 'Polarizado, reflecta y películas',
      resumen: 'Vidrios con película de control solar, seguridad o decorativa.',
      hacer: [
        'Espera 30 días después de instalar la película antes de limpiarla.',
        'Usa agua con jabón neutro y un paño de microfibra.',
        'Las burbujas pequeñas de los primeros días desaparecen solas.',
      ],
      evitar: [
        'Navajas, espátulas o fibras sobre la película.',
        'Limpiadores con amoniaco o alcohol puro: opacan la película.',
      ],
    ),
    TemaCuidado(
      id: 'aluminio',
      titulo: 'Aluminio (natural, anodizado o pintado)',
      resumen: 'Marcos, canceles y ventanas de aluminio.',
      hacer: [
        'Limpia cada mes con agua y jabón neutro y seca con un trapo suave.',
        'Cerca del mar o en zonas con mucho polvo, limpia cada dos semanas.',
        'Revisa que los desagües de las ventanas (los orificios del riel) no estén tapados.',
      ],
      evitar: [
        'Solventes como thinner o acetona: manchan el anodizado y la pintura.',
        'Fibras o cepillos de alambre.',
        'Taladrar el marco para colgar cosas: se pierde la garantía.',
      ],
    ),
    TemaCuidado(
      id: 'herrajes',
      titulo: 'Rieles, ruedas y herrajes',
      resumen: 'Para que corra suave y cierre bien por años.',
      hacer: [
        'Aspira o barre los rieles cada mes.',
        'Lubrica las ruedas y bisagras con silicón en aerosol cada 6 meses.',
        'Si la puerta o ventana se baja o roza, pide un ajuste antes de que se dañe.',
      ],
      evitar: [
        'Aceite de cocina o grasa: juntan polvo y traban el riel.',
        'Azotar puertas o ventanas corredizas.',
      ],
    ),
  ];

  static TemaCuidado? porId(String id) {
    for (final t in temas) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// La guía completa en un solo mensaje.
  static String textoCompleto({String negocio = ''}) {
    final b = StringBuffer();
    if (negocio.isNotEmpty) b.writeln('Guía de cuidados — $negocio\n');
    for (final t in temas) {
      b
        ..writeln(t.textoParaCliente())
        ..writeln();
    }
    return b.toString().trimRight();
  }
}
