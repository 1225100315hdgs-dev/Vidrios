/// Mensajes rápidos para WhatsApp: plantillas con datos que se llenan solos
/// ({cliente}, {negocio}, {telefonoNegocio}). Sirven como "chat directo"
/// con el cliente sin escribir lo mismo cada vez.
class PlantillaMensaje {
  const PlantillaMensaje({required this.id, required this.titulo, required this.categoria, required this.texto});

  final String id;
  final String titulo;
  final String categoria;
  final String texto;

  /// Llena los datos; si falta el nombre del cliente, el saludo queda
  /// genérico ("Hola,").
  String rellenar({String cliente = '', String negocio = '', String telefonoNegocio = ''}) {
    var t = texto;
    final nombre = cliente.trim().split(RegExp(r'\s+')).first;
    t = nombre.isEmpty ? t.replaceAll(' {cliente}', '').replaceAll('{cliente}', '') : t.replaceAll('{cliente}', nombre);
    t = t.replaceAll('{negocio}', negocio.trim().isEmpty ? 'nosotros' : negocio.trim());
    t = t.replaceAll('{telefonoNegocio}', telefonoNegocio.trim());
    return t.trim();
  }
}

class MensajesRapidos {
  MensajesRapidos._();

  static const plantillas = <PlantillaMensaje>[
    PlantillaMensaje(
      id: 'saludo',
      titulo: 'Primer contacto',
      categoria: 'Atención',
      texto:
          'Hola {cliente}, gracias por comunicarte con {negocio}. '
          '¿Qué trabajo necesitas? Si tienes medidas o fotos del lugar, '
          'mándalas por aquí y te cotizamos en minutos.',
    ),
    PlantillaMensaje(
      id: 'medidas',
      titulo: 'Pedir medidas',
      categoria: 'Atención',
      texto:
          'Hola {cliente}, para cotizarte necesito:\n'
          '1. Ancho y alto del hueco (en cm), medidos en 3 puntos.\n'
          '2. Una foto del lugar.\n'
          '3. Si buscas vidrio claro, esmerilado, espejo o templado.\n'
          'Si prefieres, agendamos una visita para medir.',
    ),
    PlantillaMensaje(
      id: 'cotizacion',
      titulo: 'Cotización enviada',
      categoria: 'Ventas',
      texto:
          'Hola {cliente}, te acabo de enviar tu cotización. '
          'Si tienes dudas o quieres ajustar algo, aquí estoy. '
          'El precio se respeta durante la vigencia indicada.',
    ),
    PlantillaMensaje(
      id: 'seguimiento',
      titulo: 'Seguimiento',
      categoria: 'Ventas',
      texto:
          'Hola {cliente}, ¿pudiste revisar la cotización? '
          'Si quieres, la ajustamos a tu presupuesto o te propongo otra opción de vidrio.',
    ),
    PlantillaMensaje(
      id: 'visita',
      titulo: 'Confirmar visita',
      categoria: 'Visitas',
      texto:
          'Hola {cliente}, te confirmo la visita para tomar medidas. '
          '¿Me compartes tu ubicación por aquí? Llegamos con el tiempo justo; '
          'si necesitas cambiar la hora, avísanos.',
    ),
    PlantillaMensaje(
      id: 'corte',
      titulo: 'Trabajo en corte',
      categoria: 'Trabajo',
      texto:
          'Hola {cliente}, tu trabajo ya está en corte en el taller. '
          'Te aviso en cuanto esté listo para instalar.',
    ),
    PlantillaMensaje(
      id: 'instalacion',
      titulo: 'Instalación programada',
      categoria: 'Trabajo',
      texto:
          'Hola {cliente}, tu trabajo está listo. '
          '¿Qué día y hora te queda bien para la instalación? '
          'Te pedimos que el área esté despejada.',
    ),
    PlantillaMensaje(
      id: 'terminado',
      titulo: 'Trabajo terminado',
      categoria: 'Trabajo',
      texto:
          'Hola {cliente}, ¡gracias por confiar en {negocio}! '
          'Tu trabajo quedó terminado. Te mando la guía de cuidados para que dure muchos años. '
          'Si te gustó, nos ayudas mucho recomendándonos.',
    ),
    PlantillaMensaje(
      id: 'recomendacion',
      titulo: 'Pedir recomendación',
      categoria: 'Clientes',
      texto:
          'Hola {cliente}, ¿conoces a alguien que necesite vidrio o aluminio? '
          'Por cada persona que nos recomiendes y haga su trabajo, te damos puntos '
          'para descuento en tu próxima compra.',
    ),
  ];

  static List<String> get categorias => {for (final p in plantillas) p.categoria}.toList();
}
