import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../../catalogo/presentation/producto_rapido.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/plantilla.dart';
import '../../../core/widgets/moderno.dart';

/// Icono de cada plantilla (solo interfaz).
IconData iconoPlantilla(PlantillaTrabajo p) => switch (p.tipo) {
      TipoTrabajo.ventanas => Icons.window_outlined,
      TipoTrabajo.canceles => Icons.shower_outlined,
      TipoTrabajo.puertas => Icons.door_front_door_outlined,
      TipoTrabajo.espejos => Icons.crop_portrait,
      TipoTrabajo.divisiones => Icons.view_column_outlined,
      _ => Icons.category_outlined,
    };

/// Hoja inferior para elegir una plantilla. Devuelve los elementos ya
/// armados o null si se cancela.
Future<List<ElementoPresupuesto>?> elegirPlantilla(
    BuildContext context, ParametrosCalculo parametros) async {
  final p = await showModalBottomSheet<PlantillaTrabajo>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text('Usar una plantilla', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text('Escribe las medidas del hueco y la app calcula los cortes.'),
          const SizedBox(height: 12),
          for (final pl in Plantillas.todas)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                key: Key('plantilla_${pl.id}'),
                leading: CircleAvatar(child: Icon(iconoPlantilla(pl))),
                title: Text(pl.nombre),
                subtitle: Text(pl.descripcion),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(ctx).pop(pl),
              ),
            ),
        ],
      ),
    ),
  );
  if (p == null || !context.mounted) return null;
  return Navigator.of(context).push<List<ElementoPresupuesto>>(
    MaterialPageRoute(
        builder: (_) => PlantillaPantalla(plantilla: p, parametros: parametros)),
  );
}

/// Formulario de la plantilla: medidas, vidrio, mano de obra y accesorios,
/// con las piezas de corte y el importe calculados en vivo.
class PlantillaPantalla extends ConsumerStatefulWidget {
  const PlantillaPantalla(
      {super.key, required this.plantilla, required this.parametros});

  final PlantillaTrabajo plantilla;
  final ParametrosCalculo parametros;

  @override
  ConsumerState<PlantillaPantalla> createState() => _PlantillaState();
}

class _PlantillaState extends ConsumerState<PlantillaPantalla> {
  late final Map<String, TextEditingController> _valores = {
    for (final p in widget.plantilla.parametros)
      p.clave: TextEditingController(text: Numero.paraCampo(p.defecto)),
  };
  final _precioM2 = TextEditingController(text: '0');
  final _tarifa = TextEditingController(text: '0');
  final _precioPulido = TextEditingController(text: '0');
  final _precioPerforacion = TextEditingController(text: '0');
  ModoManoObra _modo = ModoManoObra.porPieza;
  MaterialCatalogo? _material;

  /// Producto nuevo que no se guardó en el catálogo (solo este presupuesto).
  MaterialCatalogo? _vidrioManual;

  /// Accesorio elegido por rol; null = sin accesorio. Se sugiere el primero
  /// de la categoría la primera vez que llega el catálogo.
  final Map<String, Accesorio?> _accesorios = {};
  bool _sugeridos = false;

  PlantillaTrabajo get _p => widget.plantilla;

  @override
  void dispose() {
    for (final c in [
      ..._valores.values,
      _precioM2,
      _tarifa,
      _precioPulido,
      _precioPerforacion
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, double> get _v => {
        for (final e in _valores.entries)
          if (Numero.desdeTexto(e.value.text) case final x?) e.key: x,
      };

  bool get _usaPulido => _piezasSeguras.any((x) => x.pulirCantos);
  bool get _usaPerforaciones => _piezasSeguras.any((x) => x.perforaciones > 0);

  List<PiezaPlantilla> get _piezasSeguras {
    try {
      return _p.generar(_v);
    } on ErrorPlantilla {
      return const [];
    }
  }

  void _sugerirAccesorios(List<Accesorio> catalogo) {
    if (_sugeridos || catalogo.isEmpty) return;
    _sugeridos = true;
    for (final rol in _p.accesorios) {
      _accesorios[rol.clave] =
          catalogo.where((a) => a.categoria == rol.categoria).firstOrNull;
    }
  }

  /// Arma los elementos del presupuesto. Los accesorios del conjunto van en
  /// el primer elemento.
  (List<ElementoPresupuesto>, List<String>) _armar() {
    final errores = <String>[];
    List<PiezaPlantilla> piezas = const [];
    try {
      piezas = _p.generar(_v);
    } on ErrorPlantilla catch (e) {
      errores.addAll(e.errores);
    }
    final precio = Dinero.desdeTexto(_precioM2.text);
    final tarifa = Dinero.desdeTexto(_tarifa.text);
    final pulido = Dinero.desdeTexto(_precioPulido.text);
    final perf = Dinero.desdeTexto(_precioPerforacion.text);
    if (precio == null || precio <= 0) errores.add('Escribe el precio del vidrio por m²');
    if (tarifa == null) errores.add('Revisa la mano de obra');
    if (pulido == null || perf == null) errores.add('Revisa los precios de procesados');
    if (errores.isNotEmpty) return (const [], errores);

    final cantidades = _p.cantidadesAccesorios(_v);
    final accesorios = [
      for (final rol in _p.accesorios)
        if (_accesorios[rol.clave] case final a? when (cantidades[rol.clave] ?? 0) > 0)
          AccesorioElemento(
            accesorioId: a.id,
            nombre: a.nombre,
            precioCentavos: a.precioCentavos,
            cantidad: cantidades[rol.clave]!,
          ),
    ];
    final base = DateTime.now().microsecondsSinceEpoch;
    final elementos = <ElementoPresupuesto>[];
    for (var i = 0; i < piezas.length; i++) {
      final pz = piezas[i];
      final e = ElementoPresupuesto(
        id: '${base + i}',
        nombre: piezas.length == 1 ? _p.nombre : '${_p.nombre} · ${pz.nombre}',
        materialId: _material?.id,
        materialNombre: (_material ?? _vidrioManual)?.nombre ?? '',
        tipoVidrio: (_material ?? _vidrioManual)?.tipoVidrio ?? '',
        grosorMm: (_material ?? _vidrioManual)?.grosorMm ?? 0.0,
        altoCm: pz.altoCm,
        anchoCm: pz.anchoCm,
        cantidad: pz.cantidad,
        precioM2Centavos: precio!,
        accesorios: i == 0 ? accesorios : const [],
        modoManoObra: _modo,
        // Importe fijo: se cobra una vez por el conjunto (en el primero).
        tarifaManoObraCentavos: _modo == ModoManoObra.fijo && i > 0 ? 0 : tarifa!,
        pulirCantos: pz.pulirCantos,
        precioPulidoMlCentavos: pz.pulirCantos ? pulido! : 0,
        perforaciones: pz.perforaciones * pz.cantidad,
        precioPerforacionCentavos: pz.perforaciones > 0 ? perf! : 0,
        observaciones: 'Plantilla: ${_p.nombre}',
      );
      errores.addAll(CalculadoraPresupuesto.validarElemento(e.calculo, widget.parametros)
          .map((x) => '${pz.nombre}: $x'));
      elementos.add(e);
    }
    return (elementos, errores);
  }

  Widget _numero(TextEditingController c, String etiqueta,
          {String? sufijo, String? prefijo, String? ayuda, Key? key}) =>
      TextField(
        key: key,
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
            labelText: etiqueta,
            suffixText: sufijo,
            prefixText: prefijo,
            helperText: ayuda),
        onChanged: (_) => setState(() {}),
      );

  @override
  Widget build(BuildContext context) {
    final vidrios = (ref.watch(materialesActivosProvider).value ?? const [])
        .where((m) => m.esVidrio)
        .toList();
    final catalogo = ref.watch(accesoriosActivosProvider).value ?? const <Accesorio>[];
    _sugerirAccesorios(catalogo);

    final (elementos, errores) = _armar();
    const calc = CalculadoraPresupuesto();
    final subtotal = errores.isEmpty
        ? elementos.fold<int>(
            0, (s, e) => s + calc.calcularElemento(e.calculo, widget.parametros).subtotal)
        : null;
    final piezas = _piezasSeguras;
    final esquema = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_p.nombre)),
      body: ListView(
        padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 120)),
        children: [
          EncabezadoHero(
            icono: Icons.auto_awesome_motion_rounded,
            titulo: _p.nombre,
            subtitulo: _p.descripcion,
          ),
          const SizedBox(height: 16),
          Seccion(
            titulo: 'Medidas',
            icono: Icons.straighten_rounded,
            child: Column(children: [
              for (final prm in _p.parametros)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _numero(_valores[prm.clave]!, prm.etiqueta,
                      key: Key('plantilla_param_${prm.clave}'),
                      sufijo: prm.sufijo.isEmpty ? null : prm.sufijo,
                      ayuda: prm.ayuda),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Seccion(
            titulo: 'Cortes de vidrio',
            icono: Icons.content_cut_rounded,
            child: piezas.isEmpty
                ? Text('Revisa las medidas para ver los cortes.',
                    style: TextStyle(color: esquema.error))
                : Column(children: [
                    for (final pz in piezas)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const IconoTintado(Icons.straighten),
                        title: Text(pz.nombre),
                        subtitle: Text([
                          if (pz.pulirCantos) 'canto pulido',
                          if (pz.perforaciones > 0) '${pz.perforaciones} perforaciones c/u',
                        ].join(' · ')),
                        trailing: Text(
                          '${pz.cantidad} × ${Numero.corto(pz.anchoCm)} × '
                          '${Numero.corto(pz.altoCm)} cm',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ]),
          ),
          const SizedBox(height: 12),
          Seccion(
            titulo: 'Vidrio y mano de obra',
            icono: Icons.window_rounded,
            child: Column(children: [
              DropdownButtonFormField<String?>(
                key: ValueKey('plantilla_material_${vidrios.length}_${_material?.id}'),
                initialValue:
                    vidrios.any((m) => m.id == _material?.id) ? _material?.id : null,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Vidrio del catálogo',
                    prefixIcon: Icon(Icons.window_outlined)),
                items: [
                  const DropdownMenuItem<String?>(
                      value: null, child: Text('Captura manual')),
                  for (final m in vidrios)
                    DropdownMenuItem<String?>(
                      value: m.id,
                      child: Text('${m.etiqueta} · ${Dinero.formatear(m.precioCentavos)}/m²',
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) => setState(() {
                  _vidrioManual = null;
                  _material = id == null ? null : vidrios.firstWhere((m) => m.id == id);
                  if (_material != null) {
                    _precioM2.text = Dinero.aTextoPlano(_material!.precioCentavos);
                  }
                }),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const Key('plantilla_nuevo_producto'),
                  onPressed: () async {
                    final r = await altaRapidaVidrio(context);
                    if (r == null || !mounted) return;
                    setState(() {
                      _material = r.enCatalogo ? r.material : null;
                      _vidrioManual = r.enCatalogo ? null : r.material;
                      _precioM2.text = Dinero.aTextoPlano(r.material.precioCentavos);
                    });
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('¿No está? Agregar producto nuevo'),
                ),
              ),
              _numero(_precioM2, 'Precio del vidrio por m²',
                  prefijo: r'$ ', key: const Key('plantilla_precio')),
              const SizedBox(height: 12),
              SegmentedButton<ModoManoObra>(
                segments: [
                  for (final m in ModoManoObra.values)
                    ButtonSegment(value: m, label: Text(m.etiqueta)),
                ],
                selected: {_modo},
                onSelectionChanged: (s) => setState(() => _modo = s.first),
              ),
              const SizedBox(height: 12),
              _numero(_tarifa, 'Mano de obra', prefijo: r'$ ',
                  ayuda: _modo == ModoManoObra.fijo
                      ? 'Se cobra una sola vez por todo el trabajo'
                      : null),
              if (_usaPulido) ...[
                const SizedBox(height: 12),
                _numero(_precioPulido, 'Pulido por metro lineal', prefijo: r'$ '),
              ],
              if (_usaPerforaciones) ...[
                const SizedBox(height: 12),
                _numero(_precioPerforacion, 'Precio por perforación', prefijo: r'$ '),
              ],
            ]),
          ),
          if (_p.accesorios.isNotEmpty) ...[
            const SizedBox(height: 12),
            Seccion(
              titulo: 'Accesorios',
              icono: Icons.hardware_rounded,
              child: Column(children: [
                if (catalogo.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('No hay accesorios en el catálogo; puedes agregarlos '
                        'después en cada pieza.'),
                  ),
                for (final rol in _p.accesorios)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('rol_${rol.clave}_${catalogo.length}'),
                      initialValue: _accesorios[rol.clave]?.id,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: rol.etiqueta,
                        suffixText: '× ${_p.cantidadesAccesorios(_v)[rol.clave] ?? 0}',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                            value: null, child: Text('Sin accesorio')),
                        for (final a in catalogo)
                          DropdownMenuItem<String?>(
                            value: a.id,
                            child: Text('${a.nombre} · ${Dinero.formatear(a.precioCentavos)}',
                                overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (id) => setState(() => _accesorios[rol.clave] =
                          id == null ? null : catalogo.firstWhere((a) => a.id == id)),
                    ),
                  ),
              ]),
            ),
          ],
          if (errores.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: esquema.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(errores.join('\n'),
                    style: TextStyle(color: esquema.onErrorContainer)),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: esquema.surfaceContainer,
            border: Border(top: BorderSide(color: esquema.outlineVariant)),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Subtotal antes de ajustes',
                      style: Theme.of(context).textTheme.labelSmall),
                  Text(
                    subtotal == null ? '—' : Dinero.formatear(subtotal),
                    key: const Key('plantilla_subtotal'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            PrimaryButton(
              key: const Key('plantilla_agregar'),
              expandido: false,
              onPressed: errores.isEmpty
                  ? () => Navigator.of(context).pop(elementos)
                  : null,
              icono: Icons.add_rounded,
              texto: 'Agregar ${elementos.length} '
                  '${elementos.length == 1 ? 'pieza' : 'piezas'}',
            ),
          ]),
        ),
      ),
    );
  }
}
