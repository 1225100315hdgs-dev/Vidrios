/// Rutas de la app.
class Rutas {
  Rutas._();

  // --- Arranque y acceso (públicas) ---
  static const String splash = '/splash';
  static const String login = '/login';
  static const String registro = '/registro';
  static const String invitacion = '/invitacion';
  static const String recuperar = '/recuperar';
  static const String legal = '/legal';
  static const String privacidad = '/legal/privacidad';
  static const String terminos = '/legal/terminos';

  // --- Estados de cuenta (sesión sin acceso todavía) ---
  static const String estadoCuenta = '/estado-cuenta';

  // --- Pestañas: Inicio, Catálogo, Cotizaciones y Ajustes ---
  static const String inicio = '/inicio';
  static const String catalogo = '/catalogo';
  static const String presupuestos = '/presupuestos';
  static const String mas = '/mas';

  /// Clientes viven dentro de Cotizaciones, en su propia pestaña superior.
  static const String clientes = '/presupuestos?vista=clientes';

  // --- Presupuestos ---
  static const String presupuestoNuevo = '/presupuestos/nuevo';

  /// Nueva cotización con un producto del catálogo ya elegido.
  static String presupuestoNuevoCon(String materialId) =>
      '$presupuestoNuevo?material=${Uri.encodeQueryComponent(materialId)}';

  /// Nueva cotización con medidas ya escritas ("120x90,60x45", en cm),
  /// p. ej. las que salen de "Medir con foto".
  /// "Duplicar": nueva cotización con el cliente y las piezas de [id].
  static String presupuestoCopia(String id) =>
      '$presupuestoNuevo?desde=${Uri.encodeQueryComponent(id)}';

  /// Nueva cotización con el cliente ya elegido.
  static String presupuestoParaCliente(String clienteId) =>
      '$presupuestoNuevo?cliente=${Uri.encodeQueryComponent(clienteId)}';

  static String presupuestoNuevoConMedidas(String medidas) =>
      '$presupuestoNuevo?medidas=${Uri.encodeQueryComponent(medidas)}';
  /// Cotización armada al dictarla: medidas, cliente y vidrio.
  static String presupuestoDictado({
    required String medidas,
    String nombre = '',
    String telefono = '',
    String? material,
  }) =>
      Uri(path: presupuestoNuevo, queryParameters: {
        'medidas': medidas,
        if (nombre.isNotEmpty) 'nombre': nombre,
        if (telefono.isNotEmpty) 'telefono': telefono,
        if (material != null) 'material': material,
      }).toString();
  static String presupuesto(String id) => '/presupuestos/$id';
  static String presupuestoEditar(String id) => '/presupuestos/$id/editar';
  static String vistaPrevia(String id) => '/presupuestos/$id/vista-previa';

  // --- Clientes ---
  static const String clienteNuevo = '/clientes/nuevo';
  static String cliente(String id) => '/clientes/$id';
  static String clienteEditar(String id) => '/clientes/$id/editar';

  // --- Catálogo ---
  static String producto(String id) => '/catalogo/producto/$id';

  // --- Galería de trabajos (pantalla completa) ---
  static const String galeria = '/galeria';
  static const String galeriaNuevo = '/galeria/nuevo';
  static String trabajo(String id) => '/galeria/$id';

  // --- Herramientas (pantalla completa) ---
  static const String herramientas = '/herramientas';
  static const String simulador = '/herramientas/simulador';
  static const String medirFoto = '/herramientas/medir';
  static const String asistente = '/herramientas/asistente';
  static const String cuidados = '/herramientas/cuidados';
  static const String mensajes = '/herramientas/mensajes';
  static const String asistenteIA = '/herramientas/ia';
  static const String leerHojaIA = '/herramientas/ia-hoja';
  static const String cotizarVoz = '/herramientas/voz';
  static String mensajesPara(String clienteId) =>
      '$mensajes?cliente=${Uri.encodeQueryComponent(clienteId)}';

  // --- Agenda, trabajos y puntos (pantalla completa) ---
  static const String agenda = '/agenda';
  static String agendaVisita(String visitaId) =>
      '$agenda?visita=${Uri.encodeQueryComponent(visitaId)}';
  static String visitaNueva({DateTime? fecha, String? clienteId}) {
    final q = <String, String>{
      if (fecha != null)
        'fecha': '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}',
      if (clienteId != null) 'cliente': clienteId,
    };
    return Uri(path: '$agenda/nueva', queryParameters: q.isEmpty ? null : q).toString();
  }
  static String visitaEditar(String id) => '$agenda/$id/editar';
  static const String trabajos = '/trabajos';
  static const String inventario = '/inventario';
  static const String cobros = '/herramientas/cobros';
  static String firma(String presupuestoId) => '/firma/$presupuestoId';
  static String cortes(String presupuestoId) => '/cortes/$presupuestoId';
  static const String puntos = '/puntos';
  static String puntosCliente(String clienteId) => '/clientes/$clienteId/puntos';

  // --- Ajustes ---
  static const String cuenta = '/mas/cuenta';

  // --- Solo administrador ---
  static const String catalogoEdicion = '/catalogo/editar';
  static String materialEditar(String id) => '$catalogoEdicion/material/$id';
  static String accesorioEditar(String id) => '$catalogoEdicion/accesorio/$id';
  static const String usuarios = '/mas/usuarios';
  static const String configuracion = '/mas/configuracion';
  static const String reportes = '/mas/reportes'; // Etapa 8
  static const String bitacora = '/mas/bitacora'; // Etapa 9
  static const String onboarding = '/onboarding'; // Etapa 9

  /// Metas, nivel y logros del negocio.
  static const String metas = '/metas';

  // ---- App del cliente (rol cliente): todo vive bajo este prefijo. ----
  static const String clienteInicio = '/mis-cotizaciones';
  static const String clienteCuenta = '/mis-cotizaciones/cuenta';
  static String clienteCotizacion(String id) => '$clienteInicio/$id';
  static String clienteFirma(String id) => '$clienteInicio/$id/firmar';

  static bool esDeCliente(String ruta) =>
      ruta == clienteInicio || ruta.startsWith('$clienteInicio/');

  /// Rutas a las que se puede entrar sin sesión.
  static const Set<String> publicas = {login, registro, invitacion, recuperar};

  /// Prefijos de rutas exclusivas del administrador.
  static const Set<String> soloAdmin = {
    catalogoEdicion,
    reportes,
    configuracion,
    usuarios,
    bitacora,
    onboarding,
  };

  /// Los documentos legales se leen con o sin sesión.
  static bool esLegal(String ruta) => ruta == legal || ruta.startsWith('$legal/');

  static bool esPublica(String ruta) => publicas.contains(ruta) || esLegal(ruta);

  static bool esSoloAdmin(String ruta) =>
      soloAdmin.any((r) => ruta == r || ruta.startsWith('$r/'));
}
