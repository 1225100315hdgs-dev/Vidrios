import 'dart:async';

import 'package:flutter/foundation.dart' show compute;
import 'package:image_picker/image_picker.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/imagen.dart';
import '../../../core/utilidades/limites.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/importe.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/widgets/selector.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/medida_texto.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/barra_total.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/pieza.dart';
import '../../../core/widgets/primary_button.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../clientes/domain/cliente.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../configuracion/domain/configuracion_negocio.dart';
import '../../plantillas/presentation/plantilla_pantalla.dart';
import '../../ia/data/servicio_ia.dart';
import '../../ia/domain/ia.dart';
import '../../ia/domain/voz.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../data/fotos_medidas_repositorio.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/procesador_foto.dart';
import '../domain/presupuesto.dart';
import 'borrador.dart';
import 'elemento_form_pantalla.dart';
import 'fotos_medida.dart';
import 'resumen_cotizacion.dart';
import 'tarjeta_cotizacion.dart';
import 'total_animado.dart';

final _presupuestoProvider = StreamProvider.autoDispose.family<Presupuesto?, String>(
  (ref, id) => ref.watch(presupuestosRepositorioProvider).observar(id),
);

/// Ruta de edición: carga el presupuesto y abre la cotización.
class PresupuestoEditarPantalla extends ConsumerWidget {
  const PresupuestoEditarPantalla({super.key, required this.presupuestoId});
  final String presupuestoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(_presupuestoProvider(presupuestoId))
        .when(
          loading: () => Scaffold(appBar: AppBar(), body: const ListaEsqueleto()),
          error: (e, _) => Scaffold(
            appBar: AppBar(),
            body: EstadoVacio(icono: Iconos.alerta, titulo: Fallo.mensajeDe(e)),
          ),
          data: (p) {
            if (p == null || p.estado != EstadoPresupuesto.borrador) {
              return Scaffold(
                appBar: AppBar(),
                body: const EstadoVacio(
                  icono: Iconos.candado,
                  titulo: 'Esta cotización ya no se puede editar',
                  mensaje: 'Ábrela y toca el lápiz para corregirla, o duplícala.',
                ),
              );
            }
            return PresupuestoFlujoPantalla(existente: p);
          },
        );
  }
}

/// Abre una cotización nueva a partir de otra ([desdeId], "Duplicar") o
/// con un cliente ya elegido ([clienteId], desde su ficha).
class PresupuestoNuevoDesdePantalla extends ConsumerWidget {
  const PresupuestoNuevoDesdePantalla({super.key, this.desdeId, this.clienteId});
  final String? desdeId;
  final String? clienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget esperando() => Scaffold(appBar: AppBar(), body: const ListaEsqueleto());
    if (desdeId != null) {
      return ref
          .watch(_presupuestoProvider(desdeId!))
          .when(
            loading: esperando,
            error: (e, _) => Scaffold(
              appBar: AppBar(),
              body: EstadoVacio(icono: Iconos.alerta, titulo: Fallo.mensajeDe(e)),
            ),
            data: (p) => p == null ? const PresupuestoFlujoPantalla() : PresupuestoFlujoPantalla(copiaDe: p),
          );
    }
    final clientes = ref.watch(clientesProvider);
    if (!clientes.hasValue) return esperando();
    final c = clientes.value!.where((x) => x.id == clienteId).firstOrNull;
    return PresupuestoFlujoPantalla(clienteInicial: c);
  }
}

/// Cotización rápida en UNA pantalla:
///  1. Cliente: nombre y teléfono escritos ahí mismo (o uno guardado).
///  2. Piezas: vidrio + ancho × alto × piezas y "Agregar"; cada pieza muestra
///     cómo se cobra (medidas redondeadas, área mínima, desperdicio) y avisos
///     de posibles errores de captura.
///  3. Descuento, IVA y condiciones, plegados (casi nunca se tocan).
///  4. "Revisar y enviar": resumen con cada medida y precio antes de guardar.
/// Se guarda sola en el teléfono mientras se captura.
class PresupuestoFlujoPantalla extends ConsumerStatefulWidget {
  const PresupuestoFlujoPantalla({
    super.key,
    this.existente,
    this.copiaDe,
    this.clienteInicial,
    this.materialInicialId,
    this.medidasIniciales = const [],
    this.nombreClienteInicial,
    this.telefonoClienteInicial,
  });

  /// Cliente dictado por voz (aún no está en el catálogo de clientes).
  final String? nombreClienteInicial;
  final String? telefonoClienteInicial;
  final Presupuesto? existente;

  /// "Duplicar": nueva cotización con el cliente y las piezas de otra.
  final Presupuesto? copiaDe;

  /// "Nueva cotización" desde la ficha de un cliente.
  final Cliente? clienteInicial;

  /// Medidas en cm (ancho, alto, piezas) que llegan ya escritas, p. ej.
  /// desde "Medir con foto" o "Leer hoja con IA". Cada una ocupa una fila.
  final List<(double, double, int)> medidasIniciales;

  /// Producto elegido desde el catálogo ("Agregar a cotización").
  final String? materialInicialId;

  @override
  ConsumerState<PresupuestoFlujoPantalla> createState() => _CotizacionState();
}

class _CotizacionState extends ConsumerState<PresupuestoFlujoPantalla> {
  late BorradorPresupuesto _b;
  late final BorradorLocal _local;
  bool _guardando = false;
  Timer? _autoguardado;

  /// Lo que falta por guardar de un borrador que ya existe.
  VoidCallback? _porGuardar;

  /// Aviso con «Deshacer» de esta pantalla, para quitarlo al salir.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _avisoAbierto;

  // Cliente escrito a mano (si no se eligió uno guardado).
  final _nombreCliente = TextEditingController();
  final _telefonoCliente = TextEditingController();

  // Pieza rápida.
  final _donde = TextEditingController();
  final _tipoManual = TextEditingController();

  /// Precio por m² de las piezas que se van a agregar. Se llena con el del
  /// catálogo y se puede cambiar (precio especial solo para esta cotización).
  final _precioRapido = TextEditingController();

  /// Varias medidas a la vez: cada fila es ancho × alto × piezas.
  final List<_FilaMedida> _filas = [];

  /// Unidad en la que se escriben las medidas (se recuerda en el teléfono).
  /// Siempre se guardan y se cobran en centímetros.
  static const _unidades = {'cm': 'cm', 'm': 'm', 'mm': 'mm', 'in': 'pulg'};
  static const _claveUnidad = 'unidad_medidas';
  late String _unidad = ref.read(preferenciasProvider)?.getString(_claveUnidad) ?? 'cm';

  /// Medida escrita → cm. Si trae su propia unidad ("1.2m", "48\"") se
  /// respeta; si no, se usa la unidad elegida.
  double? _aCm(String texto) {
    final t = texto.trim();
    if (t.isEmpty) return null;
    if (MedidaTexto.tieneUnidad(t)) return MedidaTexto.aCm(t);
    return MedidaTexto.aCm('$t${_unidad == 'in' ? '"' : _unidad}');
  }

  void _cambiarUnidad(String u) {
    setState(() => _unidad = u);
    ref.read(preferenciasProvider)?.setString(_claveUnidad, u);
  }

  /// Vidrio elegido para la pieza rápida (null = precio manual).
  String? _materialId;
  bool _materialIniciado = false;

  final _descuento = TextEditingController();

  Sesion get _sesion => ref.read(sesionActualProvider);
  ConfiguracionNegocio get _config => ref.read(configuracionActualProvider);

  /// Los empleados tienen un descuento máximo; el administrador, no.
  double? get _maxDescuento => _sesion.esAdmin ? null : _config.descuentoMaximoEmpleadoPct;
  String get _claveUltimoVidrio => 'ultimo_vidrio_${_sesion.negocioId ?? ''}';

  @override
  void initState() {
    super.initState();
    final s = _sesion;
    _local = BorradorLocal(ref.read(preferenciasProvider), uid: s.uid ?? '', negocioId: s.negocioId ?? '');
    if (widget.existente != null) {
      _b = BorradorPresupuesto.desde(widget.existente!);
    } else if (widget.copiaDe != null) {
      _b = BorradorPresupuesto.copiaDe(widget.copiaDe!);
    } else if (widget.clienteInicial != null) {
      _b = BorradorPresupuesto.nuevo(_config).copyWith(cliente: widget.clienteInicial!.snapshot());
    } else {
      _b = BorradorPresupuesto.nuevo(_config);
      final guardado = _local.leer();
      if (guardado != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _ofrecerRecuperar(guardado));
      }
    }
    _ponerDescuento();
    if (widget.existente == null) {
      _nombreCliente.text = widget.nombreClienteInicial ?? '';
      _telefonoCliente.text = widget.telefonoClienteInicial ?? '';
    }
    for (final c in [_nombreCliente, _telefonoCliente]) {
      c.addListener(() => setState(() {}));
    }
    _nuevaFila();
    _ponerMedidasIniciales();
  }

  void _ponerDescuento() {
    _descuento.text = _b.tipoDescuento == TipoDescuento.porcentaje
        ? Numero.paraCampo(_b.descuentoPct == 0 ? null : _b.descuentoPct)
        : (_b.descuentoMontoCentavos == 0 ? '' : Dinero.aTextoPlano(_b.descuentoMontoCentavos));
  }

  /// Escribe en las filas las medidas que llegaron (en cm) y cambia la
  /// unidad a cm para que se interpreten igual que como se midieron.
  void _ponerMedidasIniciales() {
    final medidas = widget.medidasIniciales;
    if (medidas.isEmpty || widget.existente != null) return;
    _unidad = 'cm';
    String texto(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    for (var i = 0; i < medidas.length; i++) {
      final f = i == 0 ? _filas.first : _nuevaFila();
      f.ancho.text = texto(medidas[i].$1);
      f.alto.text = texto(medidas[i].$2);
      f.piezas.text = '${medidas[i].$3}';
    }
    _nuevaFila();
  }

  /// Agrega una fila de medida vacía (y la devuelve).
  _FilaMedida _nuevaFila() {
    final f = _FilaMedida();
    for (final c in [f.ancho, f.alto, f.piezas]) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }
    _filas.add(f);
    return f;
  }

  @override
  void dispose() {
    _autoguardado?.cancel();
    // Si salió antes de que tocara guardar, se guarda ahora: el último cambio
    // no se pierde.
    _porGuardar?.call();
    final aviso = _avisoAbierto;
    if (aviso != null) WidgetsBinding.instance.addPostFrameCallback((_) => aviso.close());
    for (final c in [_nombreCliente, _telefonoCliente, _donde, _tipoManual, _precioRapido, _descuento]) {
      c.dispose();
    }
    for (final f in _filas) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _ofrecerRecuperar(BorradorPresupuesto guardado) async {
    final usar = await Avisos.confirmar(
      context,
      titulo: 'Tienes una cotización sin terminar',
      mensaje:
          'Se guardó automáticamente'
          '${guardado.cliente != null ? ' para ${guardado.cliente!['nombre']}' : ''}'
          ' con ${guardado.elementos.length} pieza(s). ¿Quieres continuarla?',
      aceptar: 'Continuar',
    );
    if (!mounted) return;
    if (usar) {
      setState(() => _b = guardado);
      _ponerDescuento();
    } else {
      await _local.borrar();
    }
  }

  void _cambiar(BorradorPresupuesto nuevo) {
    setState(() => _b = nuevo);
    if (_b.presupuestoId == null) {
      _local.guardar(_b);
    } else {
      // Borrador ya guardado: actualiza Firestore 1.5 s después del último
      // cambio (o al salir de la pantalla).
      final repo = ref.read(presupuestosRepositorioProvider);
      final uid = _sesion.uid ?? '';
      final maximo = _maxDescuento;
      _porGuardar = () {
        _porGuardar = null;
        if (nuevo.errores(maximo).isNotEmpty) return;
        repo.actualizarBorrador(nuevo.aPresupuesto(creadoPor: uid)).catchError((Object _) {});
      };
      _autoguardado?.cancel();
      _autoguardado = Timer(const Duration(milliseconds: 1500), () => _porGuardar?.call());
    }
  }

  // ------------------------------------------------------------ Cliente

  /// Cliente guardado con el mismo teléfono que se está escribiendo.
  Cliente? _clienteConTelefono(List<Cliente> clientes) {
    final tel = Validadores.telefono10(_telefonoCliente.text);
    if (tel.length != 10) return null;
    for (final c in clientes) {
      if (c.telefono == tel) return c;
    }
    return null;
  }

  Future<void> _elegirClienteGuardado() async {
    final elegido = await showModalBottomSheet<Cliente>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _SelectorCliente(),
    );
    if (elegido != null && mounted) _cambiar(_b.copyWith(cliente: elegido.snapshot()));
  }

  /// Si el cliente se escribió a mano, lo da de alta (o usa el que ya tiene
  /// ese teléfono). Devuelve false si faltan datos.
  Future<bool> _asegurarCliente() async {
    if (_b.cliente != null) return true;
    final nombre = _nombreCliente.text.trim();
    final errorTel = Validadores.telefono(_telefonoCliente.text);
    if (nombre.isEmpty || errorTel != null) {
      Avisos.snack(context, nombre.isEmpty ? 'Escribe el nombre del cliente' : errorTel!, error: true);
      return false;
    }
    final existentes = ref.read(clientesProvider).value ?? const <Cliente>[];
    final mismo = _clienteConTelefono(existentes);
    if (mismo != null) {
      _cambiar(_b.copyWith(cliente: mismo.snapshot()));
      return true;
    }
    final repo = ref.read(clientesRepositorioProvider);
    final nuevo = Cliente(
      id: repo.nuevoId(),
      nombre: nombre,
      telefono: Validadores.telefono10(_telefonoCliente.text),
      creadoPor: _sesion.uid ?? '',
      creadoEn: DateTime.now(),
    );
    try {
      await repo.guardar(nuevo).timeout(const Duration(seconds: 6));
    } on TimeoutException {
      // Sin conexión: queda en el teléfono y se sube al reconectar.
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
      return false;
    }
    if (!mounted) return false;
    _cambiar(_b.copyWith(cliente: nuevo.snapshot()));
    return true;
  }

  // ------------------------------------------------------------ Piezas

  static List<MaterialCatalogo> _soloVidrios(List<MaterialCatalogo>? todos) =>
      (todos ?? const <MaterialCatalogo>[]).where((m) => m.esVidrio).toList();

  /// Elige el vidrio inicial: el del catálogo (si se llegó desde un producto)
  /// o el último que se usó en este teléfono.
  void _iniciarMaterial(List<MaterialCatalogo> vidrios) {
    if (_materialIniciado || vidrios.isEmpty) return;
    _materialIniciado = true;
    final preferido = widget.materialInicialId ?? ref.read(preferenciasProvider)?.getString(_claveUltimoVidrio);
    _materialId = vidrios.any((m) => m.id == preferido) ? preferido : vidrios.first.id;
    // Sin listener: se puede llenar durante build sin redibujar.
    _precioRapido.text = Dinero.aTextoPlano(_material(vidrios)?.precioCentavos ?? 0);
  }

  void _elegirVidrio(String? id, List<MaterialCatalogo> vidrios) {
    setState(() {
      _materialId = id;
      final m = _material(vidrios);
      _precioRapido.text = m == null ? '' : Dinero.aTextoPlano(m.precioCentavos);
    });
  }

  MaterialCatalogo? _material(List<MaterialCatalogo> vidrios) => vidrios.where((m) => m.id == _materialId).firstOrNull;

  /// Precio por m² escrito (null si no es válido).
  int? get _precioEscrito => Dinero.desdeTexto(_precioRapido.text);

  /// Pieza con lo escrito en una fila (puede ser inválida).
  ElementoPresupuesto _piezaDeFila(_FilaMedida f, List<MaterialCatalogo> vidrios, int numero, int deTotal) {
    final m = _material(vidrios);
    final donde = _donde.text.trim();
    final precio = _precioEscrito ?? -1;
    return ElementoPresupuesto(
      id: '${DateTime.now().microsecondsSinceEpoch}_$numero',
      nombre: donde.isEmpty ? 'Pieza ${_b.elementos.length + numero}' : (deTotal > 1 ? '$donde ($numero)' : donde),
      materialId: m?.id,
      materialNombre: m?.nombre ?? '',
      tipoVidrio: m == null ? _tipoManual.text.trim() : (m.tipoVidrio.isNotEmpty ? m.tipoVidrio : m.nombre),
      grosorMm: m?.grosorMm ?? 0,
      anchoCm: _aCm(f.ancho.text) ?? 0,
      altoCm: _aCm(f.alto.text) ?? 0,
      cantidad: int.tryParse(f.piezas.text.trim()) ?? 0,
      // El precio se COPIA: si después cambia el catálogo, esta pieza no cambia.
      precioM2Centavos: precio,
      precioEspecial: m != null && precio != m.precioCentavos,
      modoManoObra: ModoManoObra.porPieza,
    );
  }

  List<_FilaMedida> get _filasConDatos => _filas.where((f) => !f.vacia).toList();
  bool get _filasVacias => _filasConDatos.isEmpty;

  /// Al terminar una fila: pasa a la siguiente o crea una nueva.
  void _siguienteFila(int i) {
    if (i + 1 < _filas.length) {
      _filas[i + 1].focoAncho.requestFocus();
      return;
    }
    if (_filas[i].vacia) return;
    late _FilaMedida nueva;
    setState(() => nueva = _nuevaFila());
    WidgetsBinding.instance.addPostFrameCallback((_) => nueva.focoAncho.requestFocus());
  }

  void _quitarFila(int i) {
    final f = _filas.removeAt(i);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => f.dispose());
  }

  bool _leyendoHoja = false;

  /// Foto a la hoja de medidas: Vidrín la lee (medidas, cliente, teléfono y
  /// vidrio) y agrega las piezas solo. La foto se guarda con la cotización.
  Future<void> _cotizarConFoto() async {
    // Lo que ya está escrito a mano se agrega primero: la hoja llena las
    // mismas filas y se perdería.
    if (!_filasVacias) {
      _agregarRapida(_soloVidrios(ref.read(materialesActivosProvider).value));
      if (!_filasVacias) return; // Ya dijo qué medida corregir.
    }
    final origen = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const IconoSuave(Iconos.camara),
              title: const Text('Tomar foto a la hoja'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const IconoSuave(Iconos.galeria),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (origen == null || !mounted) return;
    final x = await elegirImagen(context, origen, calidad: 88);
    if (x == null || !mounted) return;
    setState(() => _leyendoHoja = true);
    try {
      final foto = await compute(ProcesadorFoto.preparar, await x.readAsBytes());
      if (foto == null) {
        if (mounted) Avisos.snack(context, 'No se pudo leer esa imagen. Prueba con otra.', error: true);
        return;
      }
      final r = await ref.read(servicioIAProvider).cotizarPorFoto(foto.completa);
      if (!mounted) return;
      // La foto queda guardada con la cotización (sirve si hay reclamación).
      if (_b.fotosHoja.length < 4) {
        try {
          final id = await ref.read(fotosMedidasRepositorioProvider).guardar(foto);
          if (mounted) _cambiar(_b.copyWith(fotosHoja: [..._b.fotosHoja, id]));
        } catch (_) {
          // Sin la foto también se puede cotizar.
        }
      }
      if (!mounted) return;
      final medidas = r.medidas.where((m) => m.valida).toList();
      if (medidas.isEmpty) {
        Avisos.snack(context, 'No encontré medidas en la foto. Intenta con más luz y de frente.', error: true);
        return;
      }
      if (_nombreCliente.text.trim().isEmpty && r.cliente.isNotEmpty) _nombreCliente.text = r.cliente;
      if (_telefonoCliente.text.trim().isEmpty && r.telefono.isNotEmpty) _telefonoCliente.text = r.telefono;
      final vidrios = _soloVidrios(ref.read(materialesActivosProvider).value);
      final material = CotizacionVoz.buscarMaterial(r.material, vidrios);
      if (material != null) _elegirVidrio(material.id, vidrios);
      // Las medidas llegan en cm: se escriben en las filas y se agregan juntas.
      _unidad = 'cm';
      String texto(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
      final viejas = [..._filas];
      _filas.clear();
      for (final m in medidas) {
        final f = _nuevaFila();
        f.ancho.text = texto(m.anchoCm);
        f.alto.text = texto(m.altoCm);
        f.piezas.text = '${m.piezas}';
      }
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final f in viejas) {
          f.dispose();
        }
      });
      final antes = _b.elementos.length;
      _agregarRapida(vidrios);
      final nuevas = _b.elementos.length - antes;
      final dudosas = medidas.where((m) => m.dudosa).length;
      if (nuevas > 0 && mounted) {
        Avisos.snack(
          context,
          'Vidrín armó la cotización con ${nuevas == 1 ? '1 pieza' : '$nuevas piezas'}'
          '${dudosas > 0 ? '; revisa ${dudosas == 1 ? '1 medida que no se leía' : '$dudosas medidas que no se leían'} bien' : ''}.',
        );
      }
    } catch (e) {
      if (mounted) Avisos.snack(context, ErroresIA.mensaje(e), error: true);
    } finally {
      if (mounted) setState(() => _leyendoHoja = false);
    }
  }

  /// Agrega TODAS las filas con medidas; si alguna tiene error, no agrega
  /// ninguna y dice cuál.
  void _agregarRapida(List<MaterialCatalogo> vidrios) {
    final filas = _filasConDatos;
    if (filas.isEmpty) {
      Avisos.snack(context, 'Escribe al menos una medida', error: true);
      return;
    }
    if (_material(vidrios) == null && _tipoManual.text.trim().isEmpty) {
      Avisos.snack(context, 'Escribe el tipo de vidrio', error: true);
      return;
    }
    if (_precioEscrito == null) {
      Avisos.snack(context, 'Escribe un precio por m² válido', error: true);
      return;
    }
    final piezas = <ElementoPresupuesto>[];
    for (var k = 0; k < filas.length; k++) {
      final pieza = _piezaDeFila(filas[k], vidrios, k + 1, filas.length);
      final errores = CalculadoraPresupuesto.validarElemento(pieza.calculo, _b.parametros);
      if (errores.isNotEmpty) {
        Avisos.snack(
          context,
          filas.length == 1 ? errores.first : 'Medida ${_filas.indexOf(filas[k]) + 1}: ${errores.first}',
          error: true,
        );
        return;
      }
      piezas.add(pieza);
    }
    _cambiar(_b.copyWith(elementos: [..._b.elementos, ...piezas]));
    if (_materialId != null) {
      ref.read(preferenciasProvider)?.setString(_claveUltimoVidrio, _materialId!);
    }
    Avisos.snack(context, piezas.length == 1 ? 'Pieza agregada' : '${piezas.length} piezas agregadas');
    // Listo para las siguientes: mismo vidrio y precio, medidas en blanco.
    _donde.clear();
    final viejas = [..._filas];
    _filas.clear();
    final primera = _nuevaFila();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final f in viejas) {
        f.dispose();
      }
      primera.focoAncho.requestFocus();
    });
  }

  /// Cambia el precio por m² de una pieza ya agregada.
  Future<void> _cambiarPrecioPieza(int i) async {
    final e = _b.elementos[i];
    final control = TextEditingController(text: Dinero.aTextoPlano(e.precioM2Centavos));
    final form = GlobalKey<FormState>();
    final nuevo = await showDialog<int>(
      context: context,
      builder: (ctx) => ConCampos(
        campos: [control],
        child: AlertDialog(
          scrollable: true,
          title: Text('Precio por m² de ${e.nombre}'),
          content: Form(
            key: form,
            child: TextFormField(
              key: const Key('pieza_precio_m2'),
              controller: control,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Precio por m²',
                prefixText: r'$ ',
                helperText: 'Solo cambia en esta cotización, no en el catálogo',
              ),
              validator: (v) => Validadores.dinero(v, 'El precio'),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(ctx, Dinero.desdeTexto(control.text));
                }
              },
              child: const Text('Cambiar'),
            ),
          ],
        ),
      ),
    );
    if (nuevo == null || nuevo == e.precioM2Centavos || !mounted) return;
    _cambiar(_b.copyWith(elementos: [..._b.elementos]..[i] = e.conPrecioM2(nuevo, especial: e.materialId != null)));
  }

  Future<void> _editarPieza(int i) async {
    final parametros = _b.parametros;
    final pieza = _b.elementos[i];
    final e = await Navigator.of(context).push<ElementoPresupuesto>(
      MaterialPageRoute(
        builder: (_) => ElementoFormPantalla(parametros: parametros, elemento: pieza),
      ),
    );
    if (e == null || !mounted) return;
    _cambiar(_b.copyWith(elementos: [..._b.elementos]..[i] = e));
  }

  void _duplicarPieza(int i) {
    final lista = [..._b.elementos];
    lista.insert(i + 1, lista[i].copyWith(id: DateTime.now().microsecondsSinceEpoch.toString()));
    _cambiar(_b.copyWith(elementos: lista));
    Avisos.snack(context, 'Pieza ${i + 1} duplicada');
  }

  /// Quita la pieza y deja deshacerlo unos segundos.
  void _quitarPieza(int i) {
    final quitada = _b.elementos[i];
    _cambiar(_b.copyWith(elementos: [..._b.elementos]..removeAt(i)));
    _avisoDeshacer('Se quitó "${quitada.nombre}"', () {
      final lista = [..._b.elementos]..insert(i.clamp(0, _b.elementos.length), quitada);
      _cambiar(_b.copyWith(elementos: lista));
    });
  }

  void _quitarAdicional(int i) {
    final quitado = _b.adicionales[i];
    _cambiar(_b.copyWith(adicionales: [..._b.adicionales]..removeAt(i)));
    _avisoDeshacer('Se quitó "${quitado.concepto}"', () {
      final lista = [..._b.adicionales]..insert(i.clamp(0, _b.adicionales.length), quitado);
      _cambiar(_b.copyWith(adicionales: lista));
    });
  }

  void _avisoDeshacer(String mensaje, VoidCallback deshacer) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    final aviso = _avisoAbierto = m.showSnackBar(
      SnackBar(
        content: Text(mensaje),
        duration: const Duration(seconds: 5),
        // Con botón, Flutter deja el aviso fijo; aquí se quita solo.
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () {
            if (mounted) deshacer();
          },
        ),
      ),
    );
    aviso.closed.then((_) {
      if (_avisoAbierto == aviso) _avisoAbierto = null;
    });
  }

  /// Edición rápida: nombre, medidas y piezas sin salir de la cotización.
  /// "Más opciones" abre el formulario completo (mano de obra, pulido…).
  Future<void> _editarRapido(int i) async {
    final e = _b.elementos[i];
    final res = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EdicionRapida(elemento: e, parametros: _b.parametros, numero: i + 1),
    );
    if (!mounted || res == null) return;
    if (res == _EdicionRapida.masOpciones) {
      await _editarPieza(i);
    } else if (res == _EdicionRapida.quitar) {
      _quitarPieza(i);
    } else if (res is ElementoPresupuesto) {
      _cambiar(_b.copyWith(elementos: [..._b.elementos]..[i] = res));
      Avisos.snack(context, 'Pieza ${i + 1} actualizada');
    }
  }

  Future<void> _piezaDetallada() async {
    final parametros = _b.parametros;
    final material = _material(_soloVidrios(ref.read(materialesActivosProvider).value));
    final e = await Navigator.of(context).push<ElementoPresupuesto>(
      MaterialPageRoute(
        builder: (_) => ElementoFormPantalla(parametros: parametros, materialInicial: material),
      ),
    );
    if (e != null && mounted) _cambiar(_b.copyWith(elementos: [..._b.elementos, e]));
  }

  Future<void> _usarPlantilla() async {
    final nuevos = await elegirPlantilla(context, _b.parametros);
    if (nuevos == null || nuevos.isEmpty || !mounted) return;
    _cambiar(_b.copyWith(elementos: [..._b.elementos, ...nuevos]));
    Avisos.snack(context, nuevos.length == 1 ? 'Pieza agregada' : '${nuevos.length} piezas agregadas');
  }

  // ------------------------------------------------------------ Extras

  /// Agrega un costo adicional, o lo edita si se da [indice].
  Future<void> _agregarAdicional([int? indice]) async {
    final actual = indice == null ? null : _b.adicionales[indice];
    final concepto = TextEditingController(text: actual?.concepto ?? '');
    final monto = TextEditingController(text: actual == null ? '' : Dinero.aTextoPlano(actual.montoCentavos));
    final form = GlobalKey<FormState>();
    final r = await showDialog<CostoAdicional>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(actual == null ? 'Costo adicional' : 'Editar costo adicional'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: concepto,
                inputFormatters: hasta(120),
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Concepto', hintText: 'Flete, instalación foránea…'),
                validator: (v) => Validadores.requerido(v, 'El concepto'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: monto,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Monto', prefixText: r'$ '),
                validator: (v) => Validadores.dinero(v, 'El monto'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(
                  ctx,
                  CostoAdicional(concepto: concepto.text.trim(), montoCentavos: Dinero.desdeTexto(monto.text)!),
                );
              }
            },
            child: Text(actual == null ? 'Agregar' : 'Guardar'),
          ),
        ],
      ),
    );
    if (r == null || !mounted) return;
    _cambiar(_b.copyWith(adicionales: indice == null ? [..._b.adicionales, r] : ([..._b.adicionales]..[indice] = r)));
  }

  void _aplicarDescuento(TipoDescuento tipo, String texto) {
    if (tipo == TipoDescuento.porcentaje) {
      _cambiar(
        _b.copyWith(
          tipoDescuento: tipo,
          descuentoPct: (Numero.desdeTexto(texto) ?? 0).clamp(0, 100).toDouble(),
          descuentoMontoCentavos: 0,
        ),
      );
    } else {
      _cambiar(
        _b.copyWith(
          tipoDescuento: tipo,
          descuentoPct: 0,
          descuentoMontoCentavos: (Dinero.desdeTexto(texto) ?? 0).clamp(0, 1 << 40),
        ),
      );
    }
  }

  // ------------------------------------------------------------ Revisar y guardar

  Future<void> _revisar() async {
    FocusScope.of(context).unfocus();
    if (_b.elementos.isEmpty) {
      Avisos.snack(
        context,
        _filasVacias ? 'Agrega al menos una pieza' : 'Toca "Agregar" para sumar las medidas que escribiste',
        error: true,
      );
      return;
    }
    if (!_filasVacias) {
      final seguir = await Avisos.confirmar(
        context,
        titulo: 'Hay medidas sin agregar',
        mensaje:
            'Escribiste medidas que todavía no están en la cotización. '
            '¿Revisar sin ellas?',
        aceptar: 'Revisar sin ellas',
      );
      if (!seguir || !mounted) return;
    }
    if (!await _asegurarCliente() || !mounted) return;
    final errores = _b.errores(_maxDescuento);
    if (errores.isNotEmpty) {
      Avisos.snack(context, errores.first, error: true);
      return;
    }
    final decision = await Navigator.of(context).push<DecisionResumen>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => ResumenCotizacionPantalla(borrador: _b)),
    );
    if (decision == null || !mounted) return;
    if (decision == DecisionResumen.actualizarPrecios) {
      _actualizarPrecios();
      return;
    }
    await _guardar(vistaPrevia: decision == DecisionResumen.enviar);
  }

  /// Pone en cada pieza el precio por m² que hoy tiene el catálogo.
  void _actualizarPrecios() {
    final catalogo = ref.read(materialesActivosProvider).value ?? const <MaterialCatalogo>[];
    final nuevos = preciosDistintosAlCatalogo(_b.elementos, catalogo);
    if (nuevos.isEmpty) return;
    _cambiar(
      _b.copyWith(
        elementos: [for (final e in _b.elementos) nuevos.containsKey(e.id) ? e.conPrecioM2(nuevos[e.id]!) : e],
      ),
    );
    Avisos.snack(context, 'Precios actualizados en ${nuevos.length} pieza(s)');
  }

  Future<void> _guardar({required bool vistaPrevia}) async {
    setState(() => _guardando = true);
    _autoguardado?.cancel();
    _porGuardar = null;
    final repo = ref.read(presupuestosRepositorioProvider);
    final p = _b.aPresupuesto(creadoPor: _sesion.uid ?? '', creadoPorNombre: _sesion.nombre ?? '');
    try {
      final String id;
      if (_b.presupuestoId == null) {
        final creado = await repo.crear(p, _config);
        id = creado.id;
        await _local.borrar();
        if (mounted && creado.folioTemporal) {
          Avisos.snack(
            context,
            'Sin conexión: se guardó con folio temporal y se asignará el '
            'definitivo al reconectar.',
          );
        }
      } else {
        await repo.actualizarBorrador(p);
        id = _b.presupuestoId!;
      }
      if (!mounted) return;
      context.pushReplacement(vistaPrevia ? Rutas.vistaPrevia(id) : Rutas.presupuesto(id));
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  // ------------------------------------------------------------ Pantalla

  @override
  Widget build(BuildContext context) {
    final r = _b.resultado;
    final vidrios = _soloVidrios(ref.watch(materialesActivosProvider).value);
    _iniciarMaterial(vidrios);
    final piezas = _b.elementos.fold<int>(0, (s, e) => s + e.cantidad);
    var m2Cobrados = 0.0;
    for (var i = 0; i < _b.elementos.length && i < r.elementos.length; i++) {
      m2Cobrados += r.elementos[i].areaConDesperdicioPiezaM2 * _b.elementos[i].cantidad;
    }

    // Lo agregado ya está en la sala; lo que se está escribiendo se ve
    // translúcido.
    final escritas = <Vano>[
      for (final f in _filasConDatos)
        if ((_aCm(f.ancho.text) ?? 0) > 0 && (_aCm(f.alto.text) ?? 0) > 0)
          for (var n = 0; n < (int.tryParse(f.piezas.text.trim()) ?? 1).clamp(1, 6); n++)
            PiezasCotizacion.vano(_aCm(f.ancho.text)!, _aCm(f.alto.text)!, _b.tipoTrabajo, nombre: _donde.text),
    ];
    final puestas = PiezasCotizacion.vanos(_b.elementos, _b.tipoTrabajo, maximo: escritas.isEmpty ? 9 : 6);
    final obra = [...puestas, ...escritas.take(9 - puestas.length)];
    Widget margen(Widget w, {double arriba = 28}) =>
        Padding(padding: EdgeInsets.fromLTRB(AppTheme.margen, arriba, AppTheme.margen, 0), child: w);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.copiaDe != null
                  ? 'Copia de ${widget.copiaDe!.folio}'
                  : widget.existente == null
                  ? 'Nueva cotización'
                  : 'Editar ${widget.existente!.folio}',
            ),
            const SizedBox(height: 3),
            // Pasos: cliente, medidas y enviar.
            _PasosFlujo(clienteListo: _b.cliente != null || _nombreCliente.text.trim().isNotEmpty, piezas: piezas),
          ],
        ),
      ),
      // Una sola columna (sin lista perezosa): los campos no se pierden al
      // desplazarse.
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            margen(_seccionCliente(), arriba: 8),
            margen(_seccionHoja(), arriba: AppTheme.hueco),
            const SizedBox(height: 14),
            _SalaObra(
              vanos: obra,
              puestas: puestas.length,
              tipo: _b.tipoTrabajo,
              pie: piezas == 0
                  ? (escritas.isEmpty ? 'Aquí ves tus piezas a escala' : 'Falta agregarla')
                  : '${piezas == 1 ? '1 pieza' : '$piezas piezas'}, ${Numero.area(m2Cobrados)} cobrados',
            ),
            margen(_filaRapida(vidrios), arriba: 10),
            if (_b.elementos.isNotEmpty) ...[
              margen(
                _EncabezadoAgregado(
                  piezas: piezas,
                  renglones: _b.elementos.length,
                  subtotalCentavos: r.elementos.fold<int>(0, (s, e) => s + e.subtotal),
                ),
              ),
              for (var i = 0; i < _b.elementos.length; i++)
                margen(
                  arriba: i == 0 ? 10 : AppTheme.hueco,
                  _FilaPieza(
                    key: ValueKey(_b.elementos[i].id),
                    numero: i + 1,
                    elemento: _b.elementos[i],
                    resultado: i < r.elementos.length ? r.elementos[i] : null,
                    parametros: _b.parametros,
                    tipo: _b.tipoTrabajo,
                    alEditar: () => _editarRapido(i),
                    alDuplicar: () => _duplicarPieza(i),
                    alQuitar: () => _quitarPieza(i),
                    alCambiarPrecio: _sesion.esAdmin ? () => _cambiarPrecioPieza(i) : null,
                  ),
                ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.margen, 24, AppTheme.margen, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          key: const Key('flujo_usar_plantilla'),
                          onPressed: _usarPlantilla,
                          icono: Iconos.ia,
                          texto: 'Plantilla',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SecondaryButton(
                          key: const Key('flujo_pieza_detallada'),
                          onPressed: _piezaDetallada,
                          icono: Iconos.ajustar,
                          texto: 'Con detalles',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '"Con detalles" agrega mano de obra, accesorios, pulido o fotos.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Showroom.of(context).tenue),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _seccionExtras(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BarraTotal(
        etiqueta: _b.parametros.aplicaIva ? 'Total con IVA' : 'Total',
        cifra: TotalAnimado(key: const Key('flujo_total'), centavos: r.total),
        boton: PrimaryButton(
          key: const Key('flujo_revisar'),
          expandido: false,
          cargando: _guardando,
          onPressed: _revisar,
          icono: Iconos.adelante,
          // En teléfonos muy angostos se acorta para que el total se lea.
          texto: _guardando
              ? 'Guardando'
              : MediaQuery.sizeOf(context).width < 350
              ? 'Revisar'
              : 'Revisar y enviar',
        ),
      ),
    );
  }

  Widget _seccionCliente() {
    final c = _b.cliente;
    if (c != null) {
      final t = Theme.of(context).textTheme;
      return Hoja(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            AvatarIniciales('${c['nombre']}', tamano: 44),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${c['nombre']}', style: t.titleMedium),
                  Text('${c['telefono']}', style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue)),
                ],
              ),
            ),
            TextButton(
              key: const Key('flujo_cambiar_cliente'),
              onPressed: () {
                _nombreCliente.text = '${c['nombre']}';
                _telefonoCliente.text = '${c['telefono']}';
                _cambiar(_b.sinCliente());
              },
              child: const Text('Cambiar'),
            ),
          ],
        ),
      );
    }
    final existentes = ref.watch(clientesProvider).value ?? const <Cliente>[];
    final mismo = _clienteConTelefono(existentes);
    return Seccion(
      titulo: 'Cliente',
      enHoja: true,
      accion: TextButton.icon(
        key: const Key('flujo_cliente_guardado'),
        onPressed: _elegirClienteGuardado,
        icon: const Icon(Iconos.contactos, size: 19),
        label: const Text('Guardados'),
      ),
      child: Column(
        children: [
          TextField(
            key: const Key('flujo_cliente_nombre'),
            controller: _nombreCliente,
            inputFormatters: hasta(150),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Iconos.persona)),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('flujo_cliente_telefono'),
            controller: _telefonoCliente,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _filas.first.focoAncho.requestFocus(),
            decoration: InputDecoration(
              labelText: 'Teléfono (10 dígitos)',
              prefixIcon: const Icon(Iconos.telefono),
              counterText: '${Validadores.telefono10(_telefonoCliente.text).length}/10',
            ),
          ),
          if (mismo != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ActionChip(
                key: const Key('flujo_cliente_existente'),
                avatar: const Icon(Iconos.buscarPersona, size: 18),
                label: Text('Ya está guardado: ${mismo.nombre}. Usarlo'),
                onPressed: () => _cambiar(_b.copyWith(cliente: mismo.snapshot())),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filaRapida(List<MaterialCatalogo> vidrios) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    final material = _material(vidrios);
    final precio = _precioEscrito;
    final especial = material != null && precio != null && precio != material.precioCentavos;
    final listas = _filasConDatos.length;
    final t = Theme.of(context).textTheme;

    return Seccion(
      titulo: 'Agregar medidas',
      enHoja: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String?>(
            borderRadius: BorderRadius.circular(18),
            key: ValueKey('rapida_vidrio_${vidrios.length}_$_materialId'),
            initialValue: material?.id,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Vidrio', prefixIcon: Icon(Iconos.ventana)),
            items: [
              for (final m in vidrios)
                DropdownMenuItem<String?>(
                  value: m.id,
                  child: Text(
                    '${m.etiqueta}, ${Dinero.formatear(m.precioCentavos)}/m²',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const DropdownMenuItem<String?>(value: null, child: Text('Otro (escribir tipo y precio)')),
            ],
            onChanged: (id) => _elegirVidrio(id, vidrios),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (material == null) ...[
                Expanded(
                  child: TextField(
                    key: const Key('rapida_tipo'),
                    controller: _tipoManual,
                    inputFormatters: hasta(60),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Tipo de vidrio'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: TextField(
                  key: const Key('rapida_precio'),
                  controller: _precioRapido,
                  // Los empleados usan el precio del catálogo; el administrador
                  // puede poner un precio especial.
                  readOnly: material != null && !_sesion.esAdmin,
                  keyboardType: decimal,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Precio por m²',
                    prefixText: r'$ ',
                    helperText: especial
                        ? 'Especial, en catálogo ${Dinero.formatear(material.precioCentavos)}'
                        : (material == null ? null : (_sesion.esAdmin ? 'Toca para cambiarlo' : 'Precio del catálogo')),
                    suffixIcon: especial
                        ? IconButton(
                            tooltip: 'Volver al precio del catálogo',
                            icon: const Icon(Iconos.deshacer),
                            onPressed: () =>
                                setState(() => _precioRapido.text = Dinero.aTextoPlano(material.precioCentavos)),
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Selector<String>(
            key: const Key('rapida_unidad'),
            opciones: _unidades,
            valor: _unidad,
            alCambiar: _cambiarUnidad,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _filas.length; i++) _filaMedida(i, vidrios),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('rapida_otra_medida'),
              onPressed: () {
                late _FilaMedida nueva;
                setState(() => nueva = _nuevaFila());
                WidgetsBinding.instance.addPostFrameCallback((_) => nueva.focoAncho.requestFocus());
              },
              icon: const Icon(Iconos.mas),
              label: const Text('Otra medida'),
            ),
          ),
          TextField(
            key: const Key('rapida_donde'),
            controller: _donde,
            inputFormatters: hasta(120),
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Dónde va (opcional)', hintText: 'Ventanas de la recámara'),
          ),
          const SizedBox(height: 8),
          Text(
            'En "Pzas" toca Siguiente y se abre otra medida.',
            style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            key: const Key('rapida_agregar'),
            onPressed: () => _agregarRapida(vidrios),
            icono: Iconos.mas,
            texto: listas > 1 ? 'Agregar $listas medidas' : 'Agregar',
          ),
        ],
      ),
    );
  }

  /// Una fila: ancho × alto × piezas, con su cálculo o sus avisos debajo.
  Widget _filaMedida(int i, List<MaterialCatalogo> vidrios) {
    // En pulgadas se usa el teclado de texto para poder escribir 47 1/2.
    final decimal = _unidad == 'in' ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true);
    final f = _filas[i];
    final p = _b.parametros;
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final pieza = _piezaDeFila(f, vidrios, i + 1, 1);
    // Sin precio todavía: se dice qué falta, no que «es negativo».
    final errores = f.vacia
        ? const <String>[]
        : _precioEscrito == null
        ? [if (i == 0) 'Escribe el precio por m² para ver el importe']
        : CalculadoraPresupuesto.validarElemento(pieza.calculo, p);
    final avisos = f.vacia ? const <String>[] : CalculadoraPresupuesto.advertencias(pieza.calculo, p);
    final res = errores.isEmpty && !f.vacia && _precioEscrito != null
        ? const CalculadoraPresupuesto().calcularElemento(pieza.calculo, p)
        : null;
    // Solo la primera fila conserva las claves usadas en las pruebas.
    String clave(String nombre) => i == 0 ? nombre : '${nombre}_$i';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Con varias, cada renglón lleva su número.
              if (_filas.length > 1)
                SizedBox(
                  width: 20,
                  child: Text('${i + 1}', style: t.titleSmall?.copyWith(color: k.tenue)),
                ),
              Expanded(
                child: TextField(
                  key: Key(clave('rapida_ancho')),
                  controller: f.ancho,
                  focusNode: f.focoAncho,
                  keyboardType: decimal,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => f.focoAlto.requestFocus(),
                  decoration: const InputDecoration(
                    labelText: 'Ancho',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text('×', style: t.titleMedium),
              ),
              Expanded(
                child: TextField(
                  key: Key(clave('rapida_alto')),
                  controller: f.alto,
                  focusNode: f.focoAlto,
                  keyboardType: decimal,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => f.focoPiezas.requestFocus(),
                  decoration: const InputDecoration(
                    labelText: 'Alto',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 70,
                child: TextField(
                  key: Key(clave('rapida_piezas')),
                  controller: f.piezas,
                  focusNode: f.focoPiezas,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _siguienteFila(i),
                  decoration: const InputDecoration(
                    labelText: 'Pzas',
                    floatingLabelAlignment: FloatingLabelAlignment.center,
                    contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                  ),
                ),
              ),
              if (_filas.length > 1)
                IconButton(
                  tooltip: 'Quitar medida ${i + 1}',
                  onPressed: () => _quitarFila(i),
                  icon: const Icon(Iconos.cerrar),
                ),
            ],
          ),
          // Conversión visible cuando se escribe en m, mm o pulgadas.
          if (!f.vacia &&
              pieza.anchoCm > 0 &&
              pieza.altoCm > 0 &&
              (_unidad != 'cm' || MedidaTexto.tieneUnidad(f.ancho.text) || MedidaTexto.tieneUnidad(f.alto.text)))
            Padding(
              padding: EdgeInsets.only(left: _filas.length > 1 ? 20 : 2, top: 6),
              child: Text(
                '= ${Numero.medida(pieza.anchoCm)} × ${Numero.medida(pieza.altoCm)} cm',
                key: Key(clave('rapida_conversion')),
                style: t.titleSmall,
              ),
            ),
          if (res != null)
            Padding(
              padding: EdgeInsets.only(left: _filas.length > 1 ? 20 : 2, top: 6),
              child: Text(
                '${res.explicacion(p)}, ${Dinero.formatear(res.subtotal)}',
                key: Key(clave('rapida_explicacion')),
                style: t.bodySmall?.copyWith(color: k.tenue),
              ),
            ),
          for (final e in errores)
            Nota(e, tono: k.peligro, icono: Iconos.alerta, margen: const EdgeInsets.only(top: 8)),
          for (final a in avisos)
            Nota(a, tono: k.advertencia, icono: Iconos.aviso, margen: const EdgeInsets.only(top: 8)),
        ],
      ),
    );
  }

  /// La hoja de medidas que trae el cliente: Vidrín la lee, o se guarda la
  /// foto como evidencia.
  Widget _seccionHoja() {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Hoja(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const Key('flujo_hoja_ia'),
            onTap: _leyendoHoja ? null : _cotizarConFoto,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
              child: Row(
                children: [
                  VidrinAvatar(
                    tamano: 50,
                    flotar: false,
                    estado: _leyendoHoja ? EstadoVidrin.pensando : EstadoVidrin.reposo,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _leyendoHoja ? 'Vidrín está leyendo la hoja' : '¿Trae sus medidas en papel?',
                          style: t.titleMedium,
                        ),
                        Text(
                          _leyendoHoja ? 'En un momento aparecen aquí.' : 'Tómale foto y Vidrín arma la cotización.',
                          style: t.bodySmall?.copyWith(color: k.tenue),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (_leyendoHoja)
                    const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                  else
                    const Icon(Iconos.leerHoja, size: 22),
                ],
              ),
            ),
          ),
          Divider(indent: 16, endIndent: 16, color: k.linea),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Foto de la hoja como evidencia', style: t.titleSmall)),
                    Text('${_b.fotosHoja.length} de 4', style: t.bodySmall?.copyWith(color: k.tenue)),
                  ],
                ),
                const SizedBox(height: 10),
                FotosMedida(
                  key: const Key('flujo_fotos_hoja'),
                  fotos: _b.fotosHoja,
                  maximo: 4,
                  titulo: 'Hoja de medidas del cliente',
                  onCambio: (l) => _cambiar(_b.copyWith(fotosHoja: l)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _seccionExtras() {
    final r = _b.resultado;
    final resumen = [
      if (r.descuento > 0) 'Descuento ${Dinero.formatear(r.descuento)}',
      _b.parametros.aplicaIva ? 'IVA ${Numero.corto(_b.parametros.ivaPct)}%' : 'Sin IVA',
      if (_b.adicionales.isNotEmpty) '${_b.adicionales.length} adicional(es)',
      'Vigencia ${_b.vigenciaDias} días',
    ].join(', ');
    return Hoja(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        key: const Key('flujo_extras'),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text('Descuento, IVA y condiciones', style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(resumen),
        tilePadding: const EdgeInsets.fromLTRB(18, 8, 16, 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Selector<TipoDescuento>(
            opciones: const {TipoDescuento.porcentaje: 'En porcentaje', TipoDescuento.monto: 'En pesos'},
            valor: _b.tipoDescuento,
            alCambiar: (tipo) {
              if (tipo == _b.tipoDescuento) return;
              _descuento.clear();
              _aplicarDescuento(tipo, '');
            },
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('flujo_descuento'),
            controller: _descuento,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Descuento',
              suffixText: _b.tipoDescuento == TipoDescuento.porcentaje ? '%' : null,
              prefixText: _b.tipoDescuento == TipoDescuento.monto ? r'$ ' : null,
              helperText: _maxDescuento == null ? null : 'Tu máximo: ${Numero.corto(_maxDescuento!)}%',
              errorText: _b.errorDescuento(_maxDescuento),
            ),
            onChanged: (v) => _aplicarDescuento(_b.tipoDescuento, v),
          ),
          SwitchListTile(
            key: const Key('flujo_iva'),
            contentPadding: EdgeInsets.zero,
            title: Text('Aplicar IVA (${Numero.corto(_b.parametros.ivaPct)}%)'),
            subtitle: _sesion.esAdmin ? null : const Text('Lo define el administrador'),
            value: _b.parametros.aplicaIva,
            onChanged: _sesion.esAdmin
                ? (v) => _cambiar(_b.copyWith(parametros: _b.parametros.copyWith(aplicaIva: v)))
                : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text('Costos adicionales', style: Theme.of(context).textTheme.titleMedium)),
              TextButton.icon(onPressed: _agregarAdicional, icon: const Icon(Iconos.mas), label: const Text('Agregar')),
            ],
          ),
          for (var i = 0; i < _b.adicionales.length; i++)
            ListTile(
              key: Key('adicional_$i'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(_b.adicionales[i].concepto),
              subtitle: Text(Dinero.formatear(_b.adicionales[i].montoCentavos)),
              onTap: () => _agregarAdicional(i),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Editar ${_b.adicionales[i].concepto}',
                    icon: const Icon(Iconos.editar),
                    onPressed: () => _agregarAdicional(i),
                  ),
                  IconButton(
                    tooltip: 'Quitar ${_b.adicionales[i].concepto}',
                    icon: const Icon(Iconos.borrar),
                    onPressed: () => _quitarAdicional(i),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Text('Tipo de trabajo', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in TipoTrabajo.values)
                ChoiceChip(
                  label: Text(t.etiqueta),
                  selected: _b.tipoTrabajo == t,
                  onSelected: (_) => _cambiar(_b.copyWith(tipoTrabajo: t)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _b.tiempoEntrega,
            decoration: const InputDecoration(labelText: 'Tiempo estimado de entrega'),
            onChanged: (v) => _cambiar(_b.copyWith(tiempoEntrega: v)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: '${_b.vigenciaDias}',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Vigencia (días)'),
            onChanged: (v) => _cambiar(_b.copyWith(vigenciaDias: int.tryParse(v) ?? 0)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _b.observaciones,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Observaciones'),
            onChanged: (v) => _cambiar(_b.copyWith(observaciones: v)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _b.condiciones,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Condiciones comerciales'),
            onChanged: (v) => _cambiar(_b.copyWith(condiciones: v)),
          ),
          const SizedBox(height: 8),
          Text('Reglas de cobro: ${_b.parametros.resumenReglas()}', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// La sala donde se va armando la cotización: las piezas agregadas y, un poco
/// transparentes, las que se están escribiendo; todas a la misma escala.
class _SalaObra extends StatelessWidget {
  const _SalaObra({required this.vanos, required this.puestas, required this.tipo, required this.pie});

  final List<Vano> vanos;
  final int puestas;
  final TipoTrabajo tipo;
  final String pie;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Container(
      height: 214,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [k.pagina, k.fondoAlto, k.pagina],
          stops: const [0, 0.5, 1],
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: EscenaPiezas(
              vanos: vanos.isEmpty ? [PiezasCotizacion.tipica(tipo)] : vanos,
              firmes: vanos.isEmpty ? 0 : puestas,
              luz: k.vidrio,
              medidas: vanos.isNotEmpty && vanos.length <= 3,
              margen: const EdgeInsets.fromLTRB(40, 8, 48, 14),
            ),
          ),
          Text(pie, style: t.bodySmall?.copyWith(color: k.tenue)),
        ],
      ),
    );
  }
}

/// Encabezado de lo que ya lleva la cotización.
class _EncabezadoAgregado extends StatelessWidget {
  const _EncabezadoAgregado({required this.piezas, required this.renglones, required this.subtotalCentavos});
  final int piezas;
  final int renglones;
  final int subtotalCentavos;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lo agregado', key: const Key('flujo_lo_agregado'), style: t.headlineSmall),
              Text(
                '${piezas == 1 ? '1 pieza' : '$piezas piezas'} en '
                '${renglones == 1 ? '1 renglón' : '$renglones renglones'}, toca para editar',
                style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(Dinero.formatear(subtotalCentavos), style: t.titleLarge),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// Pieza agregada: su muestra en 3D, sus datos y los botones a la vista para
/// editar, duplicar, cambiar precio o quitar. También se quita
/// deslizando.
class _FilaPieza extends StatelessWidget {
  const _FilaPieza({
    super.key,
    required this.numero,
    required this.elemento,
    required this.resultado,
    required this.parametros,
    required this.tipo,
    required this.alEditar,
    required this.alDuplicar,
    required this.alQuitar,
    this.alCambiarPrecio,
  });

  final int numero;
  final ElementoPresupuesto elemento;
  final ResultadoElemento? resultado;
  final ParametrosCalculo parametros;
  final TipoTrabajo tipo;
  final VoidCallback alEditar;
  final VoidCallback alDuplicar;
  final VoidCallback alQuitar;

  /// null = no puede cambiar el precio (solo el administrador).
  final VoidCallback? alCambiarPrecio;

  @override
  Widget build(BuildContext context) {
    final e = elemento;
    final r = resultado;
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final avisos = CalculadoraPresupuesto.advertencias(e.calculo, parametros);
    final extras = [
      if (e.accesorios.isNotEmpty) '${e.accesorios.length} accesorio(s)',
      if (e.tarifaManoObraCentavos > 0) 'mano de obra',
      if (e.pulirCantos) 'pulido',
      if (e.perforaciones > 0) '${e.perforaciones} perforación(es)',
      if (e.fotos.isNotEmpty) '${e.fotos.length} foto(s)',
    ];
    final suave = t.bodySmall?.copyWith(color: k.tenue);

    Widget boton(IconData icono, String texto, VoidCallback accion, {required Key key, Color? color}) => Expanded(
      child: InkWell(
        key: key,
        onTap: accion,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 19, color: color ?? k.tinta),
              const SizedBox(height: 4),
              Text(texto, style: t.labelMedium?.copyWith(color: color ?? k.tinta)),
            ],
          ),
        ),
      ),
    );

    return Dismissible(
      key: ValueKey('quitar_${e.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => alQuitar(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 28),
        decoration: BoxDecoration(color: k.peligro.fondo, borderRadius: BorderRadius.circular(AppTheme.radioGrande)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Quitar', style: t.titleMedium?.copyWith(color: k.peligro.contenido)),
            const SizedBox(width: 8),
            Icon(Iconos.borrar, color: k.peligro.contenido),
          ],
        ),
      ),
      child: Hoja(
        padding: const EdgeInsets.fromLTRB(6, 8, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tocar los datos de la pieza abre la edición.
            InkWell(
              key: Key('pieza_datos_$numero'),
              borderRadius: BorderRadius.circular(20),
              onTap: alEditar,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MuestraPieza(
                    PiezasCotizacion.vano(e.anchoCm, e.altoCm, tipo, nombre: '${e.nombre} ${e.materialNombre}'),
                    luz: k.tinta,
                    ancho: 92,
                    alto: 92,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 5),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: Text(e.nombre, style: t.titleMedium)),
                            const SizedBox(width: 8),
                            ImporteFila(r == null ? '—' : Dinero.formatear(r.subtotal), estilo: t.titleMedium),
                            const SizedBox(width: 8),
                          ],
                        ),
                        Text(
                          '${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)} cm, ${e.cantidad} pza',
                          style: t.bodyMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${e.descripcionMaterial}, ${Dinero.formatear(e.precioM2Centavos)}/m²'
                          '${e.precioEspecial ? ' (especial)' : ''}',
                          style: suave,
                        ),
                        if (r != null) Text(r.explicacion(parametros), style: suave),
                        if (extras.isNotEmpty) Text('Incluye ${extras.join(', ')}', style: suave),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (avisos.isNotEmpty)
              Nota(
                avisos.first,
                tono: k.advertencia,
                icono: Iconos.aviso,
                margen: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              ),
            const SizedBox(height: 6),
            Divider(indent: 10, endIndent: 8, color: k.linea),
            Row(
              children: [
                boton(Iconos.editar, 'Editar', alEditar, key: Key('pieza_editar_$numero')),
                boton(Iconos.copiar, 'Duplicar', alDuplicar, key: Key('pieza_duplicar_$numero')),
                if (alCambiarPrecio != null)
                  boton(Iconos.precio, 'Precio', alCambiarPrecio!, key: Key('pieza_precio_$numero')),
                boton(Iconos.borrar, 'Quitar', alQuitar, color: k.peligro.contenido, key: Key('pieza_quitar_$numero')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Hoja para corregir una pieza: nombre, medidas en cm y piezas, con el
/// precio recalculado al momento.
class _EdicionRapida extends StatefulWidget {
  const _EdicionRapida({required this.elemento, required this.parametros, required this.numero});
  final ElementoPresupuesto elemento;
  final ParametrosCalculo parametros;
  final int numero;

  static const masOpciones = 'mas_opciones';
  static const quitar = 'quitar';

  @override
  State<_EdicionRapida> createState() => _EdicionRapidaState();
}

class _EdicionRapidaState extends State<_EdicionRapida> {
  late final _nombre = TextEditingController(text: widget.elemento.nombre);
  late final _ancho = TextEditingController(text: Numero.corto(widget.elemento.anchoCm));
  late final _alto = TextEditingController(text: Numero.corto(widget.elemento.altoCm));
  late final _piezas = TextEditingController(text: '${widget.elemento.cantidad}');

  @override
  void dispose() {
    for (final c in [_nombre, _ancho, _alto, _piezas]) {
      c.dispose();
    }
    super.dispose();
  }

  ElementoPresupuesto? get _pieza {
    final ancho = MedidaTexto.aCm(_ancho.text);
    final alto = MedidaTexto.aCm(_alto.text);
    final piezas = int.tryParse(_piezas.text.trim());
    if (ancho == null || alto == null || piezas == null || piezas < 1) return null;
    final nombre = _nombre.text.trim();
    return widget.elemento.copyWith(
      nombre: nombre.isEmpty ? widget.elemento.nombre : nombre,
      anchoCm: ancho,
      altoCm: alto,
      cantidad: piezas,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final p = widget.parametros;
    final pieza = _pieza;
    final errores = pieza == null
        ? const ['Escribe ancho, alto y piezas válidos']
        : CalculadoraPresupuesto.validarElemento(pieza.calculo, p);
    final res = pieza != null && errores.isEmpty
        ? const CalculadoraPresupuesto().calcularElemento(pieza.calculo, p)
        : null;
    void cambio(String _) => setState(() {});

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TituloSeccion('Editar pieza ${widget.numero}'),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(widget.elemento.descripcionMaterial, style: t.bodySmall?.copyWith(color: k.tenue)),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('rapida_editar_nombre'),
              controller: _nombre,
              inputFormatters: hasta(120),
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Dónde va (ventana, baño…)'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('rapida_editar_ancho'),
                    controller: _ancho,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: cambio,
                    decoration: const InputDecoration(labelText: 'Ancho', suffixText: 'cm'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('×', style: t.titleMedium),
                ),
                Expanded(
                  child: TextField(
                    key: const Key('rapida_editar_alto'),
                    controller: _alto,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: cambio,
                    decoration: const InputDecoration(labelText: 'Alto', suffixText: 'cm'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 72,
                  child: TextField(
                    key: const Key('rapida_editar_piezas'),
                    controller: _piezas,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    onChanged: cambio,
                    decoration: const InputDecoration(labelText: 'Pzas'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (res != null) Text('${res.explicacion(p)}, ${Dinero.formatear(res.subtotal)}', style: t.titleSmall),
            for (final e in errores)
              Nota(e, tono: k.peligro, icono: Iconos.alerta, margen: const EdgeInsets.only(top: 6)),
            const SizedBox(height: 18),
            PrimaryButton(
              key: const Key('rapida_editar_guardar'),
              onPressed: res == null ? null : () => Navigator.pop(context, pieza),
              icono: Iconos.listo,
              texto: 'Guardar cambios',
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => Navigator.pop(context, _EdicionRapida.masOpciones),
                    icon: const Icon(Iconos.ajustar),
                    label: const Text('Más opciones'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    key: const Key('rapida_editar_quitar'),
                    style: TextButton.styleFrom(foregroundColor: k.peligro.contenido),
                    onPressed: () => Navigator.pop(context, _EdicionRapida.quitar),
                    icon: const Icon(Iconos.borrar),
                    label: const Text('Quitar pieza'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Buscador de clientes guardados (hoja inferior).
class _SelectorCliente extends ConsumerStatefulWidget {
  const _SelectorCliente();

  @override
  ConsumerState<_SelectorCliente> createState() => _SelectorClienteState();
}

class _SelectorClienteState extends ConsumerState<_SelectorCliente> {
  String _consulta = '';

  @override
  Widget build(BuildContext context) {
    final clientes = ref.watch(clientesProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            BarraBusqueda(
              autofocus: true,
              pista: 'Buscar por nombre o teléfono',
              onChanged: (v) => setState(() => _consulta = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: clientes.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(Fallo.mensajeDe(e))),
                data: (lista) {
                  final filtrados = lista.where((x) => x.coincide(_consulta)).toList();
                  if (filtrados.isEmpty) {
                    return const Center(child: Text('Sin clientes con ese dato.'));
                  }
                  return ListView.builder(
                    itemCount: filtrados.length,
                    itemBuilder: (context, i) {
                      final x = filtrados[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                        leading: AvatarIniciales(x.nombre, tamano: 42),
                        title: Text(x.nombre),
                        subtitle: Text(x.telefonoFormateado),
                        onTap: () => Navigator.of(context).pop(x),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Una fila de "varias medidas": ancho × alto × piezas.
class _FilaMedida {
  final ancho = TextEditingController();
  final alto = TextEditingController();
  final piezas = TextEditingController(text: '1');
  final focoAncho = FocusNode();
  final focoAlto = FocusNode();
  final focoPiezas = FocusNode();

  bool get vacia => ancho.text.trim().isEmpty && alto.text.trim().isEmpty;

  void dispose() {
    ancho.dispose();
    alto.dispose();
    piezas.dispose();
    focoAncho.dispose();
    focoAlto.dispose();
    focoPiezas.dispose();
  }
}

/// Los tres pasos de la cotización debajo del título: un punto por paso, que
/// toma color al completarse.
class _PasosFlujo extends StatelessWidget {
  const _PasosFlujo({required this.clienteListo, required this.piezas});
  final bool clienteListo;
  final int piezas;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    Widget paso(String texto, bool hecho) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PuntoEstado(hecho ? k.vidrio : k.marcado, tam: 7),
        const SizedBox(width: 6),
        Text(texto, style: t.labelMedium?.copyWith(color: hecho ? k.tinta : k.tenue)),
        const SizedBox(width: 14),
      ],
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          paso('Cliente', clienteListo),
          paso(
            piezas == 0
                ? 'Medidas'
                : piezas == 1
                ? '1 pieza'
                : '$piezas piezas',
            piezas > 0,
          ),
          paso('Enviar', false),
        ],
      ),
    );
  }
}
