import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/prisma.dart';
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

/// Formulario de la plantilla: el hueco dibujado a escala, medidas, vidrio,
/// mano de obra y accesorios, con los cortes y el importe calculados en vivo.
///
/// - Ancho y alto van juntos (siempre ANCHO × ALTO) y el dibujo cambia al
///   escribir: hojas, flechas de corredera y cotas.
/// - Los números enteros chicos (hojas) se eligen con un toque.
/// - Las holguras del marco (traslape, descuento) van plegadas y se recuerdan
///   para la próxima vez, porque dependen de la línea de aluminio del taller.
/// - «Cuántas iguales» multiplica vidrios y accesorios de una sola vez.
class PlantillaPantalla extends ConsumerStatefulWidget {
  const PlantillaPantalla(
      {super.key, required this.plantilla, required this.parametros});

  final PlantillaTrabajo plantilla;
  final ParametrosCalculo parametros;

  @override
  ConsumerState<PlantillaPantalla> createState() => _PlantillaState();
}

class _PlantillaState extends ConsumerState<PlantillaPantalla> {
  static const _medidasHueco = {'ancho', 'alto'};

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

  /// Cuántos trabajos iguales (por ejemplo 3 ventanas del mismo tamaño).
  int _iguales = 1;

  /// Producto nuevo que no se guardó en el catálogo (solo este presupuesto).
  MaterialCatalogo? _vidrioManual;

  /// Accesorio elegido por rol; null = sin accesorio. Se sugiere el primero
  /// de la categoría la primera vez que llega el catálogo.
  final Map<String, Accesorio?> _accesorios = {};
  bool _sugeridos = false;

  PlantillaTrabajo get _p => widget.plantilla;

  String _clavePref(String clave) => 'plantilla_${_p.id}_$clave';

  /// Parámetros que no son el hueco ni un selector: holguras del marco.
  List<ParametroPlantilla> get _holguras => [
        for (final prm in _p.parametros)
          if (!_medidasHueco.contains(prm.clave) && !_esSelector(prm)) prm,
      ];

  static bool _esSelector(ParametroPlantilla p) =>
      p.entero && p.maximo - p.minimo <= 4 && p.minimo >= 1;

  @override
  void initState() {
    super.initState();
    // Holguras y selectores que el taller usó la última vez.
    final prefs = ref.read(preferenciasProvider);
    if (prefs != null) {
      for (final prm in _p.parametros) {
        if (_medidasHueco.contains(prm.clave)) continue;
        final guardado = prefs.getDouble(_clavePref(prm.clave));
        if (guardado != null && guardado >= prm.minimo && guardado <= prm.maximo) {
          _valores[prm.clave]!.text = Numero.paraCampo(guardado);
        }
      }
    }
  }

  Future<void> _recordarHolguras() async {
    final prefs = ref.read(preferenciasProvider);
    if (prefs == null) return;
    for (final prm in _p.parametros) {
      if (_medidasHueco.contains(prm.clave)) continue;
      final x = Numero.desdeTexto(_valores[prm.clave]!.text);
      if (x != null) await prefs.setDouble(_clavePref(prm.clave), x);
    }
  }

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

  /// Nota con el hueco y las holguras, para la cotización y la orden de trabajo.
  String get _nota {
    final v = _v;
    final partes = <String>['Plantilla: ${_p.nombre}'];
    if (v['ancho'] case final a?) {
      if (v['alto'] case final h?) partes.add('Hueco ${Numero.corto(a)} × ${Numero.corto(h)} cm');
    }
    for (final prm in _p.parametros) {
      if (_medidasHueco.contains(prm.clave)) continue;
      final x = v[prm.clave];
      if (x == null) continue;
      partes.add('${prm.etiqueta.toLowerCase()} ${Numero.corto(x)}${prm.sufijo.isEmpty ? '' : ' ${prm.sufijo}'}');
    }
    if (_iguales > 1) partes.add('$_iguales iguales');
    return partes.join(' · ');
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
            cantidad: cantidades[rol.clave]! * _iguales,
          ),
    ];
    final base = DateTime.now().microsecondsSinceEpoch;
    final elementos = <ElementoPresupuesto>[];
    for (var i = 0; i < piezas.length; i++) {
      final pz = piezas[i];
      final cantidad = pz.cantidad * _iguales;
      final e = ElementoPresupuesto(
        id: '${base + i}',
        nombre: piezas.length == 1 ? _p.nombre : '${_p.nombre} · ${pz.nombre}',
        materialId: _material?.id,
        materialNombre: (_material ?? _vidrioManual)?.nombre ?? '',
        tipoVidrio: (_material ?? _vidrioManual)?.tipoVidrio ?? '',
        grosorMm: (_material ?? _vidrioManual)?.grosorMm ?? 0.0,
        altoCm: pz.altoCm,
        anchoCm: pz.anchoCm,
        cantidad: cantidad,
        precioM2Centavos: precio!,
        accesorios: i == 0 ? accesorios : const [],
        modoManoObra: _modo,
        // Importe fijo: se cobra una vez por el conjunto (en el primero).
        tarifaManoObraCentavos: _modo == ModoManoObra.fijo && i > 0 ? 0 : tarifa!,
        pulirCantos: pz.pulirCantos,
        precioPulidoMlCentavos: pz.pulirCantos ? pulido! : 0,
        perforaciones: pz.perforaciones * cantidad,
        precioPerforacionCentavos: pz.perforaciones > 0 ? perf! : 0,
        observaciones: _nota,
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

  Widget _campoParametro(ParametroPlantilla prm) => _numero(
        _valores[prm.clave]!,
        prm.etiqueta,
        key: Key('plantilla_param_${prm.clave}'),
        sufijo: prm.sufijo.isEmpty ? null : prm.sufijo,
        ayuda: prm.ayuda,
      );

  /// Número entero chico (hojas): se elige con un toque.
  Widget _selector(ParametroPlantilla prm) {
    final actual = Numero.desdeTexto(_valores[prm.clave]!.text)?.round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(prm.etiqueta, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (var n = prm.minimo.round(); n <= prm.maximo.round(); n++)
            ChoiceChip(
              key: Key('plantilla_${prm.clave}_$n'),
              label: Text('$n'),
              selected: actual == n,
              onSelected: (_) => setState(() => _valores[prm.clave]!.text = '$n'),
            ),
        ]),
      ],
    );
  }

  Widget _contadorIguales() {
    final t = Theme.of(context).textTheme;
    return Row(children: [
      const IconoTintado(Icons.copy_all_rounded),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('¿Cuántas iguales?', style: t.titleSmall),
          Text('Multiplica vidrios y accesorios', style: t.bodySmall),
        ]),
      ),
      IconButton.filledTonal(
        key: const Key('plantilla_iguales_menos'),
        tooltip: 'Una menos',
        onPressed: _iguales > 1 ? () => setState(() => _iguales--) : null,
        icon: const Icon(Icons.remove_rounded),
      ),
      SizedBox(
        width: 40,
        child: Text('$_iguales',
            key: const Key('plantilla_iguales'),
            textAlign: TextAlign.center,
            style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      ),
      IconButton.filledTonal(
        key: const Key('plantilla_iguales_mas'),
        tooltip: 'Una más',
        onPressed: _iguales < 99 ? () => setState(() => _iguales++) : null,
        icon: const Icon(Icons.add_rounded),
      ),
    ]);
  }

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
    final v = _v;
    final hojas = v['hojas']?.round() ??
        piezas.fold<int>(0, (s, pz) => s + pz.cantidad).clamp(1, 6);
    final m2 = piezas.fold<double>(0, (s, pz) => s + pz.anchoCm * pz.altoCm / 10000 * pz.cantidad) * _iguales;
    final vidriosTotal = piezas.fold<int>(0, (s, pz) => s + pz.cantidad) * _iguales;
    final selectores = [for (final prm in _p.parametros) if (_esSelector(prm)) prm];
    final holguras = _holguras;
    final hueco = [for (final prm in _p.parametros) if (_medidasHueco.contains(prm.clave)) prm];

    return Scaffold(
      appBar: AppBar(title: Text(_p.nombre)),
      body: ListView(
        padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 140)),
        children: [
          EncabezadoHero(
            icono: iconoPlantilla(_p),
            titulo: _p.nombre,
            subtitulo: _p.descripcion,
            datos: [
              DatoHero('$vidriosTotal', vidriosTotal == 1 ? 'vidrio' : 'vidrios'),
              DatoHero(Numero.corto(double.parse(m2.toStringAsFixed(2))), 'm²'),
              DatoHero(subtotal == null ? '—' : Dinero.formatear(subtotal), 'subtotal'),
            ],
          ),
          const SizedBox(height: 16),
          // El hueco a escala: cambia con cada medida.
          GlassCard(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: VistaHueco(
              key: const Key('plantilla_vista'),
              anchoCm: v['ancho'],
              altoCm: v['alto'],
              hojas: hojas,
              corrediza: _p.id.contains('corrediz'),
              cortes: [
                for (final pz in piezas)
                  '${pz.cantidad * _iguales} × ${Numero.corto(pz.anchoCm)} × ${Numero.corto(pz.altoCm)} cm',
              ],
            ),
          ),
          const SizedBox(height: 16),
          Seccion(
            titulo: 'Medidas del hueco',
            icono: Icons.straighten_rounded,
            child: Column(children: [
              if (hueco.length == 2)
                Row(children: [
                  Expanded(child: _campoParametro(hueco.firstWhere((p) => p.clave == 'ancho'))),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.close, size: 18),
                  ),
                  Expanded(child: _campoParametro(hueco.firstWhere((p) => p.clave == 'alto'))),
                ])
              else
                for (final prm in hueco)
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: _campoParametro(prm)),
              for (final prm in selectores) ...[
                const SizedBox(height: 14),
                _selector(prm),
              ],
              const SizedBox(height: 14),
              _contadorIguales(),
              if (holguras.isNotEmpty) ...[
                const SizedBox(height: 6),
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    key: const Key('plantilla_holguras'),
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    leading: const IconoTintado(Icons.tune_rounded),
                    title: const Text('Holguras del marco'),
                    subtitle: Text(
                      [
                        for (final prm in holguras)
                          '${prm.etiqueta} ${_valores[prm.clave]!.text}${prm.sufijo.isEmpty ? '' : ' ${prm.sufijo}'}',
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    children: [
                      for (final prm in holguras)
                        Padding(padding: const EdgeInsets.only(bottom: 12), child: _campoParametro(prm)),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Se recuerdan para la próxima vez.',
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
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
                          '${pz.cantidad * _iguales} × ${Numero.corto(pz.anchoCm)} × '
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
                        suffixText: '× ${(_p.cantidadesAccesorios(_v)[rol.clave] ?? 0) * _iguales}',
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
            GlassCard(
              key: const Key('plantilla_errores'),
              degradado: [esquema.errorContainer, esquema.errorContainer],
              child: Row(children: [
                Icon(Icons.info_outline_rounded, color: esquema.onErrorContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(errores.join('\n'),
                      style: TextStyle(color: esquema.onErrorContainer)),
                ),
              ]),
            ),
          ],
        ],
      ),
      // Barra flotante redondeada con el total, como en Nueva cotización.
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: GlassCard(
          desenfocar: true,
          radio: 22,
          padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
          child: Row(children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$vidriosTotal ${vidriosTotal == 1 ? 'vidrio' : 'vidrios'} · '
                    '${Numero.corto(double.parse(m2.toStringAsFixed(2)))} m²',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  Text(
                    subtotal == null ? '—' : Dinero.formatear(subtotal),
                    key: const Key('plantilla_subtotal'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            PrimaryButton(
              key: const Key('plantilla_agregar'),
              expandido: false,
              onPressed: errores.isEmpty
                  ? () async {
                      final nav = Navigator.of(context);
                      await _recordarHolguras();
                      nav.pop(elementos);
                    }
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

/// El hueco dibujado a escala con sus hojas: flechas en las corredizas, cotas
/// de ancho y alto, y los cortes debajo.
class VistaHueco extends StatelessWidget {
  const VistaHueco({
    super.key,
    required this.anchoCm,
    required this.altoCm,
    this.hojas = 1,
    this.corrediza = false,
    this.cortes = const [],
  });

  final double? anchoCm;
  final double? altoCm;
  final int hojas;
  final bool corrediza;
  final List<String> cortes;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final valido = (anchoCm ?? 0) > 0 && (altoCm ?? 0) > 0;
    return Semantics(
      label: valido
          ? 'Hueco de ${Numero.corto(anchoCm!)} por ${Numero.corto(altoCm!)} centímetros, '
              '$hojas ${hojas == 1 ? 'hoja' : 'hojas'}'
          : 'Escribe ancho y alto del hueco',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 170,
            child: valido
                ? CustomPaint(
                    painter: _PintorHueco(
                      ancho: anchoCm!,
                      alto: altoCm!,
                      hojas: hojas.clamp(1, 6),
                      corrediza: corrediza,
                      marco: c.onSurfaceVariant,
                      vidrio: k.vidrio,
                      texto: c.onSurface,
                      estiloTexto: t.labelSmall ?? const TextStyle(fontSize: 11),
                    ),
                  )
                : Center(child: Text('Escribe ancho y alto del hueco', style: t.bodyMedium)),
          ),
          if (cortes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final x in cortes)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: degradadoPrisma(opacidad: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.content_cut_rounded, size: 14, color: c.primary),
                      const SizedBox(width: 4),
                      Text(x, style: t.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PintorHueco extends CustomPainter {
  _PintorHueco({
    required this.ancho,
    required this.alto,
    required this.hojas,
    required this.corrediza,
    required this.marco,
    required this.vidrio,
    required this.texto,
    required this.estiloTexto,
  });

  final double ancho;
  final double alto;
  final int hojas;
  final bool corrediza;
  final Color marco;
  final Color vidrio;
  final Color texto;
  final TextStyle estiloTexto;

  @override
  void paint(Canvas canvas, Size size) {
    // Espacio para las cotas: abajo y a la derecha.
    const margenCota = 22.0;
    final disponible = Size(size.width - margenCota - 8, size.height - margenCota);
    final escala = math.min(disponible.width / ancho, disponible.height / alto);
    final w = ancho * escala;
    final h = alto * escala;
    final origen = Offset((size.width - margenCota - w) / 2, (disponible.height - h) / 2);
    final rect = origen & Size(w, h);

    // Marco.
    final r = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.drawRRect(
        r,
        Paint()
          ..color = marco.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);

    // Hojas: vidrio con reflejo y canto de prisma.
    final interior = rect.deflate(4);
    final anchoHoja = interior.width / hojas;
    for (var i = 0; i < hojas; i++) {
      final hoja = Rect.fromLTWH(interior.left + i * anchoHoja, interior.top, anchoHoja, interior.height)
          .deflate(1.5);
      canvas.drawRect(
          hoja,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                prismaColores[0].withValues(alpha: 0.30),
                vidrio,
                prismaColores[2].withValues(alpha: 0.18),
              ],
            ).createShader(hoja));
      canvas.drawRect(
          hoja,
          Paint()
            ..color = marco.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2);
      // Reflejo diagonal.
      final reflejo = Path()
        ..moveTo(hoja.left + hoja.width * 0.2, hoja.top)
        ..lineTo(hoja.left + hoja.width * 0.38, hoja.top)
        ..lineTo(hoja.left, hoja.top + hoja.height * 0.45)
        ..lineTo(hoja.left, hoja.top + hoja.height * 0.25)
        ..close();
      canvas.drawPath(reflejo, Paint()..color = Colors.white.withValues(alpha: 0.10));
      if (corrediza && hojas > 1) {
        _flecha(canvas, hoja.center, math.min(hoja.width * 0.32, 22), i.isEven);
      }
    }

    // Cotas.
    final cota = Paint()
      ..color = texto.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    final yCota = rect.bottom + 10;
    canvas.drawLine(Offset(rect.left, yCota), Offset(rect.right, yCota), cota);
    canvas.drawLine(Offset(rect.left, yCota - 4), Offset(rect.left, yCota + 4), cota);
    canvas.drawLine(Offset(rect.right, yCota - 4), Offset(rect.right, yCota + 4), cota);
    _texto(canvas, '${Numero.corto(ancho)} cm', Offset(rect.center.dx, yCota + 7), centrado: true);
    final xCota = rect.right + 10;
    canvas.drawLine(Offset(xCota, rect.top), Offset(xCota, rect.bottom), cota);
    canvas.drawLine(Offset(xCota - 4, rect.top), Offset(xCota + 4, rect.top), cota);
    canvas.drawLine(Offset(xCota - 4, rect.bottom), Offset(xCota + 4, rect.bottom), cota);
    canvas.save();
    canvas.translate(xCota + 6, rect.center.dy);
    canvas.rotate(-math.pi / 2);
    _texto(canvas, '${Numero.corto(alto)} cm', Offset.zero, centrado: true);
    canvas.restore();
  }

  void _flecha(Canvas canvas, Offset centro, double largo, bool derecha) {
    final p = Paint()
      ..color = texto.withValues(alpha: 0.75)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final dir = derecha ? 1.0 : -1.0;
    final a = centro.translate(-largo / 2 * dir, 0);
    final b = centro.translate(largo / 2 * dir, 0);
    canvas.drawLine(a, b, p);
    canvas.drawLine(b, b.translate(-6 * dir, -5), p);
    canvas.drawLine(b, b.translate(-6 * dir, 5), p);
  }

  void _texto(Canvas canvas, String s, Offset pos, {bool centrado = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: estiloTexto.copyWith(color: texto, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centrado ? pos.translate(-tp.width / 2, 0) : pos);
  }

  @override
  bool shouldRepaint(_PintorHueco old) =>
      old.ancho != ancho ||
      old.alto != alto ||
      old.hojas != hojas ||
      old.corrediza != corrediza ||
      old.marco != marco ||
      old.vidrio != vidrio ||
      old.texto != texto;
}
