import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/limites.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/selector.dart';
import '../../../core/widgets/barra_total.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../../catalogo/presentation/producto_rapido.dart';
import '../domain/presupuesto.dart';
import 'fotos_medida.dart';
import 'medida_visual.dart';

/// Captura de un elemento con cálculo en tiempo real. Devuelve el
/// ElementoPresupuesto con Navigator.pop.
class ElementoFormPantalla extends ConsumerStatefulWidget {
  const ElementoFormPantalla({super.key, required this.parametros, this.elemento, this.materialInicial});

  final ParametrosCalculo parametros;
  final ElementoPresupuesto? elemento;

  /// Producto del catálogo ya elegido (desde el detalle del producto).
  final MaterialCatalogo? materialInicial;

  @override
  ConsumerState<ElementoFormPantalla> createState() => _ElementoFormState();
}

class _ElementoFormState extends ConsumerState<ElementoFormPantalla> {
  static const _sugerencias = [
    'Ventana fija',
    'Ventana corrediza',
    'Cancel de baño',
    'Puerta de vidrio',
    'Espejo',
    'Domo',
    'Vitrina',
    'División',
  ];

  final _form = GlobalKey<FormState>();
  ElementoPresupuesto? get _e => widget.elemento;
  late final _nombre = TextEditingController(text: _e?.nombre);
  late final _tipo = TextEditingController(text: _e?.tipoVidrio);
  late final _grosor = TextEditingController(text: Numero.paraCampo(_e?.grosorMm));
  late final _alto = TextEditingController(text: Numero.paraCampo(_e?.altoCm));
  late final _ancho = TextEditingController(text: Numero.paraCampo(_e?.anchoCm));
  late final _cantidad = TextEditingController(text: '${_e?.cantidad ?? 1}');
  late final _precio = TextEditingController(text: _e == null ? '' : Dinero.aTextoPlano(_e!.precioM2Centavos));
  late final _tarifa = TextEditingController(text: Dinero.aTextoPlano(_e?.tarifaManoObraCentavos ?? 0));
  late final _precioPulido = TextEditingController(text: Dinero.aTextoPlano(_e?.precioPulidoMlCentavos ?? 0));
  late final _perforaciones = TextEditingController(text: '${_e?.perforaciones ?? 0}');
  late final _precioPerforacion = TextEditingController(text: Dinero.aTextoPlano(_e?.precioPerforacionCentavos ?? 0));
  late final _observaciones = TextEditingController(text: _e?.observaciones);

  late String? _materialId = _e?.materialId;
  late String _materialNombre = _e?.materialNombre ?? '';
  late List<AccesorioElemento> _accesorios = List.of(_e?.accesorios ?? const []);
  late ModoManoObra _modo = _e?.modoManoObra ?? ModoManoObra.porPieza;
  late bool _pulir = _e?.pulirCantos ?? false;
  late List<String> _fotos = List.of(_e?.fotos ?? const []);

  /// Precio del catálogo con el que se compara para saber si el precio por
  /// m² se cambió a mano (precio especial). null = no se conoce.
  late int? _precioCatalogo = (_e == null || _e!.precioEspecial) ? null : _e!.precioM2Centavos;
  late bool _especialPrevio = _e?.precioEspecial ?? false;

  bool get _precioEspecial {
    final precio = Dinero.desdeTexto(_precio.text);
    if (_materialId == null || precio == null) return false;
    if (_precioCatalogo == null) return _especialPrevio;
    return precio != _precioCatalogo;
  }

  final _focoAlto = FocusNode();
  final _focoCantidad = FocusNode();

  @override
  void initState() {
    super.initState();
    for (final c in [_alto, _ancho, _cantidad, _precio, _tarifa, _precioPulido, _perforaciones, _precioPerforacion]) {
      c.addListener(() => setState(() {}));
    }
    final m = widget.materialInicial;
    if (m != null && _e == null) {
      _materialId = m.id;
      _materialNombre = m.nombre;
      _tipo.text = m.tipoVidrio.isNotEmpty ? m.tipoVidrio : m.nombre;
      _grosor.text = Numero.paraCampo(m.grosorMm == 0 ? null : m.grosorMm);
      _precio.text = Dinero.aTextoPlano(m.precioCentavos);
      _precioCatalogo = m.precioCentavos;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nombre,
      _tipo,
      _grosor,
      _alto,
      _ancho,
      _cantidad,
      _precio,
      _tarifa,
      _precioPulido,
      _perforaciones,
      _precioPerforacion,
      _observaciones,
    ]) {
      c.dispose();
    }
    _focoAlto.dispose();
    _focoCantidad.dispose();
    super.dispose();
  }

  /// Construye el elemento con lo capturado (puede ser inválido: los
  /// valores no numéricos se convierten en -1 para que la validación falle).
  ElementoPresupuesto _construir() => ElementoPresupuesto(
    id: _e?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
    nombre: _nombre.text.trim(),
    materialId: _materialId,
    materialNombre: _materialNombre,
    tipoVidrio: _tipo.text.trim(),
    grosorMm: Numero.desdeTexto(_grosor.text) ?? 0,
    altoCm: Numero.desdeTexto(_alto.text) ?? 0,
    anchoCm: Numero.desdeTexto(_ancho.text) ?? 0,
    cantidad: int.tryParse(_cantidad.text.trim()) ?? 0,
    precioM2Centavos: Dinero.desdeTexto(_precio.text) ?? -1,
    accesorios: List.of(_accesorios),
    modoManoObra: _modo,
    tarifaManoObraCentavos: Dinero.desdeTexto(_tarifa.text) ?? -1,
    pulirCantos: _pulir,
    precioPulidoMlCentavos: _pulir ? (Dinero.desdeTexto(_precioPulido.text) ?? -1) : 0,
    perforaciones: int.tryParse(_perforaciones.text.trim()) ?? -1,
    precioPerforacionCentavos: Dinero.desdeTexto(_precioPerforacion.text) ?? -1,
    observaciones: _observaciones.text.trim(),
    fotos: List.of(_fotos),
    precioEspecial: _precioEspecial,
  );

  ResultadoElemento? _resultado() {
    final e = _construir().calculo;
    if (CalculadoraPresupuesto.validarElemento(e, widget.parametros).isNotEmpty) {
      return null;
    }
    return const CalculadoraPresupuesto().calcularElemento(e, widget.parametros);
  }

  void _elegirMaterial(MaterialCatalogo m) {
    setState(() {
      _materialId = m.id;
      _materialNombre = m.nombre;
      _tipo.text = m.tipoVidrio.isNotEmpty ? m.tipoVidrio : m.nombre;
      _grosor.text = Numero.paraCampo(m.grosorMm == 0 ? null : m.grosorMm);
      _precio.text = Dinero.aTextoPlano(m.precioCentavos);
      _precioCatalogo = m.precioCentavos;
      _especialPrevio = false;
    });
  }

  /// Producto que no está en el catálogo: se da de alta sin salir.
  Future<void> _nuevoProducto() async {
    final r = await altaRapidaVidrio(context);
    if (r == null || !mounted) return;
    final m = r.material;
    if (r.enCatalogo) {
      _elegirMaterial(m);
    } else {
      setState(() {
        _materialId = null;
        _materialNombre = m.nombre;
        _tipo.text = m.nombre;
        _grosor.text = Numero.paraCampo(m.grosorMm);
        _precio.text = Dinero.aTextoPlano(m.precioCentavos);
      });
    }
  }

  void _cambiarCantidad(int delta) {
    final n = (int.tryParse(_cantidad.text) ?? 1) + delta;
    if (n >= 1) _cantidad.text = '$n';
  }

  Future<void> _agregarAccesorio(List<Accesorio> catalogo) async {
    final linea = await showModalBottomSheet<AccesorioElemento>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SelectorAccesorio(catalogo: catalogo),
    );
    if (linea != null && mounted) setState(() => _accesorios = [..._accesorios, linea]);
  }

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    final e = _construir();
    final errores = CalculadoraPresupuesto.validarElemento(e.calculo, widget.parametros);
    if (errores.isNotEmpty) {
      Avisos.snack(context, errores.first, error: true);
      return;
    }
    Navigator.of(context).pop(e);
  }

  @override
  Widget build(BuildContext context) {
    final r = _resultado();
    final p = widget.parametros;
    final maxCm = p.medidaMaximaCm;
    const decimal = TextInputType.numberWithOptions(decimal: true);
    final vidrios = (ref.watch(materialesActivosProvider).value ?? const []).where((m) => m.esVidrio).toList();
    final accesoriosCat = ref.watch(accesoriosActivosProvider).value ?? const [];
    final seleccion = vidrios.any((m) => m.id == _materialId) ? _materialId : null;

    return Scaffold(
      appBar: AppBar(title: Text(_e == null ? 'Pieza con detalles' : 'Editar pieza')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          children: [
            // La pieza a escala con sus m²; cambia al escribir.
            MedidaVisual(
              key: const Key('elemento_medida_visual'),
              anchoCm: Numero.desdeTexto(_ancho.text),
              altoCm: Numero.desdeTexto(_alto.text),
              cantidad: int.tryParse(_cantidad.text.trim()) ?? 1,
              maximoCm: maxCm,
            ),
            const SizedBox(height: 16),
            Hoja(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const Key('elemento_nombre'),
                    controller: _nombre,
                    inputFormatters: hasta(120),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre o descripción *',
                      hintText: 'Ventana de la recámara',
                    ),
                    validator: (v) => Validadores.requerido(v, 'El nombre'),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final s in _sugerencias)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(label: Text(s), onPressed: () => setState(() => _nombre.text = s)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    borderRadius: BorderRadius.circular(18),
                    key: ValueKey('material_${vidrios.length}_$seleccion'),
                    initialValue: seleccion,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Vidrio del catálogo',
                      prefixIcon: Icon(Iconos.ventana),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Captura manual')),
                      for (final m in vidrios)
                        DropdownMenuItem<String?>(
                          value: m.id,
                          child: Text(
                            '${m.etiqueta}, ${Dinero.formatear(m.precioCentavos)}/m²',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      if (id == null) {
                        setState(() {
                          _materialId = null;
                          _materialNombre = '';
                        });
                      } else {
                        _elegirMaterial(vidrios.firstWhere((m) => m.id == id));
                      }
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('elemento_nuevo_producto'),
                      onPressed: _nuevoProducto,
                      icon: const Icon(Iconos.agregar),
                      label: const Text('¿No está? Agregar producto nuevo'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('elemento_tipo'),
                          controller: _tipo,
                          inputFormatters: hasta(60),
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(labelText: 'Tipo de vidrio *'),
                          validator: (v) => Validadores.requerido(v, 'El tipo'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 110,
                        child: TextFormField(
                          key: const Key('elemento_grosor'),
                          controller: _grosor,
                          keyboardType: decimal,
                          decoration: const InputDecoration(labelText: 'Grosor *', suffixText: 'mm'),
                          validator: (v) {
                            final n = Numero.desdeTexto(v);
                            return (n == null || n <= 0) ? 'Mayor que 0' : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Mismo orden en toda la app: ANCHO × ALTO.
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('elemento_ancho'),
                          controller: _ancho,
                          keyboardType: decimal,
                          textInputAction: TextInputAction.next,
                          onFieldSubmitted: (_) => _focoAlto.requestFocus(),
                          decoration: const InputDecoration(labelText: 'Ancho *', suffixText: 'cm'),
                          validator: (v) => Validadores.medida(v, campo: 'El ancho', maximoCm: maxCm),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text('×', style: Theme.of(context).textTheme.titleMedium),
                      ),
                      Expanded(
                        child: TextFormField(
                          key: const Key('elemento_alto'),
                          controller: _alto,
                          focusNode: _focoAlto,
                          keyboardType: decimal,
                          textInputAction: TextInputAction.next,
                          onFieldSubmitted: (_) => _focoCantidad.requestFocus(),
                          decoration: const InputDecoration(labelText: 'Alto *', suffixText: 'cm'),
                          validator: (v) => Validadores.medida(v, campo: 'El alto', maximoCm: maxCm),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      BotonIcono(
                        tooltip: 'Una pieza menos',
                        onPressed: () => _cambiarCantidad(-1),
                        icono: Iconos.menos,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          key: const Key('elemento_cantidad'),
                          controller: _cantidad,
                          focusNode: _focoCantidad,
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Piezas *'),
                          validator: (v) => Validadores.enteroPositivo(v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      BotonIcono(tooltip: 'Una pieza más', onPressed: () => _cambiarCantidad(1), icono: Iconos.mas),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('elemento_precio'),
                    controller: _precio,
                    keyboardType: decimal,
                    decoration: InputDecoration(
                      labelText: 'Precio por m² *',
                      prefixText: r'$ ',
                      helperText: _precioEspecial
                          ? (_precioCatalogo == null
                                ? 'Precio especial'
                                : 'Precio especial (catálogo: '
                                      '${Dinero.formatear(_precioCatalogo!)})')
                          : 'Puedes cambiarlo solo para esta pieza',
                    ),
                    validator: (v) => Validadores.dinero(v, 'El precio'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'Accesorios',
              enHoja: true,
              accion: TextButton.icon(
                onPressed: () => _agregarAccesorio(accesoriosCat),
                icon: const Icon(Iconos.mas),
                label: const Text('Agregar'),
              ),
              child: _accesorios.isEmpty
                  ? Text('Sin accesorios', style: TextStyle(color: Showroom.of(context).tenue))
                  : Column(
                      children: [
                        for (var k = 0; k < _accesorios.length; k++)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(_accesorios[k].nombre),
                            subtitle: Text(
                              '${_accesorios[k].cantidad} × '
                              '${Dinero.formatear(_accesorios[k].precioCentavos)}',
                            ),
                            trailing: IconButton(
                              tooltip: 'Quitar ${_accesorios[k].nombre}',
                              icon: const Icon(Iconos.cerrar),
                              onPressed: () => setState(() => _accesorios = [..._accesorios]..removeAt(k)),
                            ),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'Mano de obra',
              enHoja: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Selector<ModoManoObra>(
                    opciones: {for (final m in ModoManoObra.values) m: m.etiqueta},
                    valor: _modo,
                    alCambiar: (m) => setState(() => _modo = m),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('elemento_tarifa'),
                    controller: _tarifa,
                    keyboardType: decimal,
                    decoration: InputDecoration(
                      labelText: switch (_modo) {
                        ModoManoObra.porPieza => 'Tarifa por pieza',
                        ModoManoObra.porM2 => 'Tarifa por m²',
                        ModoManoObra.fijo => 'Importe fijo',
                      },
                      prefixText: r'$ ',
                    ),
                    validator: (v) => Validadores.dinero(v, 'La mano de obra'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Hoja(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                tilePadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                title: Text('Procesados (pulido y perforaciones)', style: Theme.of(context).textTheme.titleMedium),
                initiallyExpanded: _pulir || (_e?.perforaciones ?? 0) > 0,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pulir cantos o biselar'),
                    subtitle: const Text('Se cobra por metro lineal de perímetro'),
                    value: _pulir,
                    onChanged: (v) => setState(() => _pulir = v),
                  ),
                  if (_pulir)
                    TextFormField(
                      controller: _precioPulido,
                      keyboardType: decimal,
                      decoration: const InputDecoration(labelText: 'Precio por metro lineal', prefixText: r'$ '),
                      validator: (v) => Validadores.dinero(v, 'El precio'),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _perforaciones,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Perforaciones y destajes (total)'),
                          validator: (v) => Validadores.enteroNoNegativo(v, 'Las perforaciones'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _precioPerforacion,
                          keyboardType: decimal,
                          decoration: const InputDecoration(labelText: 'Precio c/u', prefixText: r'$ '),
                          validator: (v) => Validadores.dinero(v, 'El precio'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _observaciones,
              inputFormatters: hasta(500),
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Observaciones'),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'Fotos de la medida',
              enHoja: true,
              accion: Text('${_fotos.length} de 6', style: Theme.of(context).textTheme.bodySmall),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Toma el hueco con la cinta métrica o tu croquis para no '
                    'perder ningún dato.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  FotosMedida(
                    key: const Key('elemento_fotos'),
                    fotos: _fotos,
                    onCambio: (l) => setState(() => _fotos = l),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            _Desglose(
              resultado: r,
              parametros: p,
              avisos: CalculadoraPresupuesto.advertencias(_construir().calculo, p),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BarraTotal(
        etiqueta: 'Subtotal de la pieza',
        valor: r == null ? '—' : Dinero.formatear(r.subtotal),
        claveValor: const Key('elemento_subtotal'),
        boton: PrimaryButton(
          key: const Key('elemento_guardar'),
          expandido: false,
          onPressed: _guardar,
          icono: Iconos.listo,
          texto: _e == null ? 'Agregar' : 'Actualizar',
        ),
      ),
    );
  }
}

class _Desglose extends StatelessWidget {
  const _Desglose({required this.resultado, required this.parametros, this.avisos = const []});
  final ResultadoElemento? resultado;
  final ParametrosCalculo parametros;

  /// Posibles errores de captura (no impiden guardar).
  final List<String> avisos;

  @override
  Widget build(BuildContext context) {
    final r = resultado;
    if (r == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          'Escribe alto, ancho, piezas y precios válidos para ver el cálculo.',
          style: TextStyle(color: Showroom.of(context).tenue),
        ),
      );
    }
    return Seccion(
      titulo: 'Cálculo',
      enHoja: true,
      child: Column(
        children: [
          FilaImporte('Área por pieza', Numero.area(r.areaPiezaM2)),
          if (parametros.redondeoCm > 0)
            FilaImporte(
              'Se cobra como',
              '${Numero.medida(r.anchoCobrableCm)} × '
                  '${Numero.medida(r.altoCobrableCm)} cm',
            ),
          if (r.areaCobrablePiezaM2 > r.areaPiezaM2)
            FilaImporte('Área mínima cobrable', Numero.area(r.areaCobrablePiezaM2)),
          if (parametros.desperdicioPct > 0)
            FilaImporte(
              'Con ${Numero.corto(parametros.desperdicioPct)}% de desperdicio',
              Numero.area(r.areaConDesperdicioPiezaM2),
            ),
          FilaImporte('Área total', Numero.area(r.areaTotalM2)),
          const SizedBox(height: 14),
          FilaImporte('Vidrio', Dinero.formatear(r.vidrio)),
          if (r.procesados > 0) FilaImporte('Procesados', Dinero.formatear(r.procesados)),
          FilaImporte('Accesorios', Dinero.formatear(r.accesorios)),
          FilaImporte('Mano de obra', Dinero.formatear(r.manoObra)),
          FilaImporte('Subtotal', Dinero.formatear(r.subtotal), resaltar: true),
          for (final a in avisos)
            Nota(a, tono: Showroom.of(context).advertencia, icono: Iconos.aviso, margen: const EdgeInsets.only(top: 8)),
        ],
      ),
    );
  }
}

class _SelectorAccesorio extends ConsumerStatefulWidget {
  const _SelectorAccesorio({required this.catalogo});
  final List<Accesorio> catalogo;

  @override
  ConsumerState<_SelectorAccesorio> createState() => _SelectorAccesorioState();
}

class _SelectorAccesorioState extends ConsumerState<_SelectorAccesorio> {
  final _form = GlobalKey<FormState>();
  Accesorio? _sel;
  final _nombre = TextEditingController();
  final _precio = TextEditingController();
  final _cantidad = TextEditingController(text: '1');
  bool _guardarEnCatalogo = false;
  String _categoria = CategoriasAccesorio.todas.first;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _precio.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  Future<void> _aceptar() async {
    if (!_form.currentState!.validate()) return;
    final precio = Dinero.desdeTexto(_precio.text)!;
    var id = _sel?.id;
    if (_sel == null && _guardarEnCatalogo) {
      setState(() => _guardando = true);
      final repo = ref.read(catalogoRepositorioProvider);
      final nuevo = Accesorio(
        id: repo.nuevoIdAccesorio(),
        nombre: _nombre.text.trim(),
        categoria: _categoria,
        precioCentavos: precio,
        actualizadoEn: DateTime.now(),
      );
      try {
        await repo.guardarAccesorio(nuevo).timeout(const Duration(seconds: 8));
      } on TimeoutException {
        // Sin conexión: queda en el teléfono y se sube después.
      } catch (e) {
        if (!mounted) return;
        setState(() => _guardando = false);
        Avisos.snack(context, Fallo.mensajeDe(e), error: true);
        return;
      }
      id = nuevo.id;
    }
    if (!mounted) return;
    Navigator.of(context).pop(
      AccesorioElemento(
        accesorioId: id,
        nombre: _nombre.text.trim(),
        precioCentavos: precio,
        cantidad: int.parse(_cantidad.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TituloSeccion('Agregar accesorio'),
            const SizedBox(height: 12),
            DropdownButtonFormField<Accesorio?>(
              borderRadius: BorderRadius.circular(18),
              initialValue: _sel,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Del catálogo'),
              items: [
                const DropdownMenuItem<Accesorio?>(value: null, child: Text('Personalizado')),
                for (final a in widget.catalogo)
                  DropdownMenuItem<Accesorio?>(
                    value: a,
                    child: Text('${a.nombre}, ${Dinero.formatear(a.precioCentavos)}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (a) => setState(() {
                _sel = a;
                _nombre.text = a?.nombre ?? '';
                _precio.text = a == null ? '' : Dinero.aTextoPlano(a.precioCentavos);
              }),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nombre,
              inputFormatters: hasta(120),
              decoration: const InputDecoration(labelText: 'Nombre *'),
              validator: (v) => Validadores.requerido(v, 'El nombre'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _precio,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Precio unitario *', prefixText: r'$ '),
                    validator: (v) => Validadores.dinero(v, 'El precio'),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: TextFormField(
                    controller: _cantidad,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Cantidad *'),
                    validator: (v) => Validadores.enteroPositivo(v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Cantidad total para esta pieza.', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            if (_sel == null && ref.watch(sesionActualProvider).esAdmin) ...[
              SwitchListTile(
                key: const Key('accesorio_guardar_catalogo'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Guardar como producto nuevo en el catálogo'),
                value: _guardarEnCatalogo,
                onChanged: (v) => setState(() => _guardarEnCatalogo = v),
              ),
              if (_guardarEnCatalogo)
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(18),
                  initialValue: _categoria,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: [for (final c in CategoriasAccesorio.todas) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (c) => setState(() => _categoria = c ?? _categoria),
                ),
              const SizedBox(height: 12),
            ],
            PrimaryButton(
              cargando: _guardando,
              onPressed: _aceptar,
              icono: Iconos.mas,
              texto: _guardando ? 'Guardando' : 'Agregar accesorio',
            ),
          ],
        ),
      ),
    );
  }
}
