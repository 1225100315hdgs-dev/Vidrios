import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/limites.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../data/catalogo_repositorio.dart';
import '../domain/catalogo.dart';
import 'muestra_vidrio.dart';

/// Alta y edición de material (solo administrador; la ruta está protegida).
class MaterialFormPantalla extends ConsumerStatefulWidget {
  const MaterialFormPantalla({super.key, required this.materialId});

  /// "nuevo" o el id del material.
  final String materialId;

  @override
  ConsumerState<MaterialFormPantalla> createState() => _MaterialFormState();
}

class _MaterialFormState extends ConsumerState<MaterialFormPantalla> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _tipo = TextEditingController();
  final _grosor = TextEditingController();
  final _precio = TextEditingController();
  final _costo = TextEditingController();
  final _descripcion = TextEditingController();
  final _hojaAlto = TextEditingController();
  final _hojaAncho = TextEditingController();
  final _tramo = TextEditingController();
  String _categoria = CategoriasMaterial.todas.first;
  UnidadMedida _unidad = UnidadMedida.m2;
  bool _activo = true;
  MaterialCatalogo? _original;
  bool _cargado = false;

  /// Por qué no se pudo abrir (lo borraron, no hay internet).
  String? _problema;

  /// Sin internet no se puede leer el costo: el resto sí se puede editar.
  bool _sinCosto = false;
  bool _guardando = false;

  bool get _nuevo => widget.materialId == 'nuevo';

  @override
  void initState() {
    super.initState();
    if (_nuevo) {
      _cargado = true;
      return;
    }
    _cargar();
  }

  Future<void> _cargar() async {
    final repo = ref.read(catalogoRepositorioProvider);
    final MaterialCatalogo? m;
    try {
      m = (await repo.materiales().first).where((x) => x.id == widget.materialId).firstOrNull;
    } catch (e) {
      if (mounted) setState(() => _problema = Fallo.mensajeDe(e));
      return;
    }
    int? costo;
    try {
      if (m != null) costo = await repo.costoMaterial(m.id);
    } catch (_) {
      _sinCosto = true;
    }
    if (!mounted) return;
    setState(() {
      _original = m;
      if (m == null) {
        _problema = 'Este producto ya no está en el catálogo';
      } else {
        _nombre.text = m.nombre;
        _tipo.text = m.tipoVidrio;
        _grosor.text = Numero.paraCampo(m.grosorMm == 0 ? null : m.grosorMm);
        _precio.text = Dinero.aTextoPlano(m.precioCentavos);
        _costo.text = costo == null ? '' : Dinero.aTextoPlano(costo);
        _descripcion.text = m.descripcion;
        _hojaAlto.text = Numero.paraCampo(m.hojaAltoCm);
        _hojaAncho.text = Numero.paraCampo(m.hojaAnchoCm);
        _tramo.text = Numero.paraCampo(m.largoTramoCm);
        _categoria = m.categoria;
        _unidad = m.unidad;
        _activo = m.activo;
      }
      _cargado = true;
    });
  }

  @override
  void dispose() {
    for (final c in [_nombre, _tipo, _grosor, _precio, _costo, _descripcion, _hojaAlto, _hojaAncho, _tramo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final repo = ref.read(catalogoRepositorioProvider);
    final esVidrio = CategoriasMaterial.esVidrio(_categoria);
    try {
      final m = MaterialCatalogo(
        id: _original?.id ?? repo.nuevoIdMaterial(),
        nombre: _nombre.text,
        categoria: _categoria,
        tipoVidrio: _tipo.text,
        grosorMm: Numero.desdeTexto(_grosor.text) ?? 0,
        precioCentavos: Dinero.desdeTexto(_precio.text)!,
        unidad: _unidad,
        descripcion: _descripcion.text,
        activo: _activo,
        hojaAltoCm: esVidrio ? Numero.desdeTexto(_hojaAlto.text) : null,
        hojaAnchoCm: esVidrio ? Numero.desdeTexto(_hojaAncho.text) : null,
        largoTramoCm: _categoria == 'Aluminio' ? Numero.desdeTexto(_tramo.text) : null,
        actualizadoEn: DateTime.now(),
      );
      await repo.guardarMaterial(
        m,
        costoCentavos: Dinero.desdeTexto(_costo.text),
        precioAnteriorCentavos: _original?.precioCentavos,
      );
      if (!mounted) return;
      Avisos.snack(context, 'Material guardado');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esVidrio = CategoriasMaterial.esVidrio(_categoria);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return Scaffold(
      appBar: AppBar(title: Text(_nuevo ? 'Nuevo material' : 'Editar material')),
      body: _problema != null
          ? EstadoVacio(icono: Iconos.sinResultados, titulo: _problema!)
          : !_cargado
          ? const ListaEsqueleto(filas: 5)
          : Form(
              key: _form,
              child: ListView(
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 0, 16, 24)),
                children: [
                  // Cambia al escribir el nombre: así se verá en el catálogo.
                  ListenableBuilder(
                    listenable: Listenable.merge([_nombre, _tipo]),
                    builder: (_, _) => SizedBox(
                      height: 190,
                      child: MuestraVidrio(
                        hero: false,
                        material: MaterialCatalogo(
                          id: 'muestra',
                          nombre: _nombre.text,
                          categoria: _categoria,
                          tipoVidrio: _tipo.text,
                          precioCentavos: 0,
                          actualizadoEn: DateTime(2026),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nombre,
                    inputFormatters: hasta(120),
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Nombre *'),
                    validator: (v) => Validadores.requerido(v, 'El nombre'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(18),
                    initialValue: CategoriasMaterial.todas.contains(_categoria) ? _categoria : 'Otros',
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: [for (final c in CategoriasMaterial.todas) DropdownMenuItem(value: c, child: Text(c))],
                    onChanged: (v) => setState(() {
                      _categoria = v!;
                      if (CategoriasMaterial.esVidrio(_categoria)) {
                        _unidad = UnidadMedida.m2;
                      }
                    }),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _tipo,
                          inputFormatters: hasta(60),
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(labelText: esVidrio ? 'Tipo de vidrio *' : 'Tipo o modelo'),
                          validator: esVidrio ? (v) => Validadores.requerido(v, 'El tipo') : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 120,
                        child: TextFormField(
                          controller: _grosor,
                          keyboardType: decimal,
                          decoration: const InputDecoration(labelText: 'Grosor', suffixText: 'mm'),
                          validator: (v) {
                            if (!esVidrio && (v == null || v.trim().isEmpty)) return null;
                            final n = Numero.desdeTexto(v);
                            return (n == null || n <= 0) ? 'Mayor que 0' : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<UnidadMedida>(
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(22),
                    key: ValueKey('unidad_${_unidad.valor}'),
                    initialValue: _unidad,
                    decoration: const InputDecoration(labelText: 'Unidad de medida'),
                    items: [for (final u in UnidadMedida.values) DropdownMenuItem(value: u, child: Text(u.etiqueta))],
                    onChanged: esVidrio ? null : (v) => setState(() => _unidad = v!),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _precio,
                    keyboardType: decimal,
                    decoration: InputDecoration(
                      labelText: 'Precio de venta por ${_unidad.etiqueta} *',
                      prefixText: r'$ ',
                    ),
                    validator: (v) => Validadores.dinero(v, 'El precio'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _costo,
                    keyboardType: decimal,
                    decoration: InputDecoration(
                      labelText: 'Costo de compra (solo lo ve el administrador)',
                      prefixText: r'$ ',
                      prefixIcon: const Icon(Iconos.candado),
                      helperText: _sinCosto ? 'Sin internet no se ve el que ya tenías; en blanco se queda igual' : null,
                      helperMaxLines: 2,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? null : Validadores.dinero(v, 'El costo'),
                  ),
                  if (esVidrio) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Hoja comercial (para el optimizador de cortes)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _hojaAlto,
                            keyboardType: decimal,
                            decoration: const InputDecoration(labelText: 'Alto', suffixText: 'cm'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _hojaAncho,
                            keyboardType: decimal,
                            decoration: const InputDecoration(labelText: 'Ancho', suffixText: 'cm'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_categoria == 'Aluminio') ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _tramo,
                      keyboardType: decimal,
                      decoration: const InputDecoration(labelText: 'Largo del tramo', suffixText: 'cm'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _descripcion,
                    inputFormatters: hasta(1000),
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Activo'),
                    subtitle: const Text('Los inactivos no aparecen al cotizar'),
                    value: _activo,
                    onChanged: (v) => setState(() => _activo = v),
                  ),
                  if (!_nuevo)
                    Text(
                      'Cambiar el precio no modifica los presupuestos ya hechos: '
                      'cada uno guarda una copia. El cambio queda en el historial '
                      'de precios y en la bitácora.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    cargando: _guardando,
                    onPressed: _guardar,
                    icono: Iconos.guardar,
                    texto: _guardando ? 'Guardando' : 'Guardar material',
                  ),
                ],
              ),
            ),
    );
  }
}

/// Alta y edición de accesorio (solo administrador).
class AccesorioFormPantalla extends ConsumerStatefulWidget {
  const AccesorioFormPantalla({super.key, required this.accesorioId});
  final String accesorioId;

  @override
  ConsumerState<AccesorioFormPantalla> createState() => _AccesorioFormState();
}

class _AccesorioFormState extends ConsumerState<AccesorioFormPantalla> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _precio = TextEditingController();
  String _categoria = CategoriasAccesorio.todas.first;
  UnidadMedida _unidad = UnidadMedida.pieza;
  bool _activo = true;
  Accesorio? _original;
  bool _cargado = false;

  /// Por qué no se pudo abrir (lo borraron, no hay internet).
  String? _problema;
  bool _guardando = false;

  bool get _nuevo => widget.accesorioId == 'nuevo';

  @override
  void initState() {
    super.initState();
    if (_nuevo) {
      _cargado = true;
      return;
    }
    ref
        .read(catalogoRepositorioProvider)
        .accesorios()
        .first
        .then(
          (lista) {
            if (!mounted) return;
            final a = lista.where((x) => x.id == widget.accesorioId).firstOrNull;
            setState(() {
              _original = a;
              if (a == null) {
                _problema = 'Este accesorio ya no está en el catálogo';
              } else {
                _nombre.text = a.nombre;
                _precio.text = Dinero.aTextoPlano(a.precioCentavos);
                _categoria = a.categoria;
                _unidad = a.unidad;
                _activo = a.activo;
              }
              _cargado = true;
            });
          },
          onError: (Object e) {
            if (mounted) setState(() => _problema = Fallo.mensajeDe(e));
          },
        );
  }

  @override
  void dispose() {
    _nombre.dispose();
    _precio.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final repo = ref.read(catalogoRepositorioProvider);
    try {
      await repo.guardarAccesorio(
        Accesorio(
          id: _original?.id ?? repo.nuevoIdAccesorio(),
          nombre: _nombre.text,
          categoria: _categoria,
          precioCentavos: Dinero.desdeTexto(_precio.text)!,
          unidad: _unidad,
          activo: _activo,
          actualizadoEn: DateTime.now(),
        ),
        precioAnteriorCentavos: _original?.precioCentavos,
      );
      if (!mounted) return;
      Avisos.snack(context, 'Accesorio guardado');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_nuevo ? 'Nuevo accesorio' : 'Editar accesorio')),
      body: _problema != null
          ? EstadoVacio(icono: Iconos.sinResultados, titulo: _problema!)
          : !_cargado
          ? const ListaEsqueleto(filas: 3)
          : Form(
              key: _form,
              child: ListView(
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 0, 16, 24)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    child: Text(
                      'Herrajes, perfiles y lo que se cobra por pieza.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Showroom.of(context).tenue),
                    ),
                  ),
                  TextFormField(
                    controller: _nombre,
                    inputFormatters: hasta(120),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Nombre *'),
                    validator: (v) => Validadores.requerido(v, 'El nombre'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(18),
                    initialValue: CategoriasAccesorio.todas.contains(_categoria) ? _categoria : 'Otros',
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: [for (final c in CategoriasAccesorio.todas) DropdownMenuItem(value: c, child: Text(c))],
                    onChanged: (v) => setState(() => _categoria = v!),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _precio,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Precio *', prefixText: r'$ '),
                          validator: (v) => Validadores.dinero(v, 'El precio'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<UnidadMedida>(
                          isExpanded: true,
                          borderRadius: BorderRadius.circular(18),
                          initialValue: _unidad,
                          decoration: const InputDecoration(labelText: 'Unidad'),
                          items: [
                            for (final u in UnidadMedida.values) DropdownMenuItem(value: u, child: Text(u.etiqueta)),
                          ],
                          onChanged: (v) => setState(() => _unidad = v!),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Activo'),
                    value: _activo,
                    onChanged: (v) => setState(() => _activo = v),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    cargando: _guardando,
                    onPressed: _guardar,
                    icono: Iconos.guardar,
                    texto: _guardando ? 'Guardando' : 'Guardar accesorio',
                  ),
                ],
              ),
            ),
    );
  }
}
