import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/botones.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/portada.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../data/configuracion_repositorio.dart';
import '../domain/configuracion_negocio.dart';

/// Configuración del negocio (solo administrador): datos, IVA, descuentos,
/// reglas de cobro y PDF.
class ConfiguracionPantalla extends ConsumerStatefulWidget {
  const ConfiguracionPantalla({super.key});

  @override
  ConsumerState<ConfiguracionPantalla> createState() => _ConfiguracionState();
}

class _ConfiguracionState extends ConsumerState<ConfiguracionPantalla> {
  final _form = GlobalKey<FormState>();
  late ConfiguracionNegocio _original;
  late ConfiguracionNegocio _c;
  late final Map<String, TextEditingController> _t;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _original = ref.read(configuracionActualProvider);
    _c = _original;
    String n(num v) => Numero.paraCampo(v);
    _t = {
      'nombre': TextEditingController(text: _c.nombre),
      'direccion': TextEditingController(text: _c.direccion),
      'telefono': TextEditingController(text: _c.telefono),
      'correo': TextEditingController(text: _c.correo),
      'rfc': TextEditingController(text: _c.rfc),
      'iva': TextEditingController(text: n(_c.ivaPct)),
      'vigencia': TextEditingController(text: '${_c.vigenciaDias}'),
      'entrega': TextEditingController(text: _c.tiempoEntrega),
      'condiciones': TextEditingController(text: _c.condiciones),
      'prefijo': TextEditingController(text: _c.prefijoFolio),
      'desperdicio': TextEditingController(text: n(_c.desperdicioPct)),
      'areaMin': TextEditingController(text: n(_c.areaMinimaM2)),
      'margen': TextEditingController(text: n(_c.margenPct)),
      'descMax': TextEditingController(text: n(_c.descuentoMaximoEmpleadoPct)),
      'medidaMax': TextEditingController(text: n(_c.medidaMaximaCm)),
    };
    // El ejemplo de cobro se actualiza mientras se escriben las reglas.
    for (final k in ['desperdicio', 'areaMin', 'medidaMax']) {
      _t[k]!.addListener(() => setState(() {}));
    }
  }

  /// Opciones de redondeo de medidas (0 = medida exacta).
  static const _redondeos = <double>[0, 1, 5, 10];

  /// Ejemplo con las reglas que se están editando: una pieza de 92 × 57 cm.
  String _ejemploCobro() {
    final p = ParametrosCalculo(
      desperdicioPct: _num('desperdicio'),
      areaMinimaM2: _num('areaMin'),
      medidaMaximaCm: _num('medidaMax') <= 0 ? 400 : _num('medidaMax'),
      redondeoCm: _c.redondeoCm,
    );
    const e = ElementoCalculo(altoCm: 92, anchoCm: 57, cantidad: 1, precioM2Centavos: 100000);
    if (CalculadoraPresupuesto.validarParametros(p).isNotEmpty ||
        CalculadoraPresupuesto.validarElemento(e, p).isNotEmpty) {
      return 'Revisa los valores para ver el ejemplo.';
    }
    final r = const CalculadoraPresupuesto().calcularElemento(e, p);
    return 'Ejemplo: una pieza de 92 × 57 cm a ${Dinero.formatear(100000)}/m². '
        '${r.explicacion(p)} → vidrio ${Dinero.formatear(r.vidrio)}.';
  }

  @override
  void dispose() {
    for (final c in _t.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(String k) => Numero.desdeTexto(_t[k]!.text) ?? 0;

  Future<void> _elegirLogo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 400, imageQuality: 70);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > ConfiguracionNegocio.maxLogoBytes) {
      if (mounted) {
        Avisos.snack(context, 'La imagen pesa más de 200 KB. Elige una más ligera.', error: true);
      }
      return;
    }
    setState(() => _c = _c.copyWith(logoBase64: base64Encode(bytes)));
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final nueva = _c.copyWith(
      nombre: _t['nombre']!.text,
      direccion: _t['direccion']!.text,
      telefono: _t['telefono']!.text,
      correo: _t['correo']!.text,
      rfc: _t['rfc']!.text,
      ivaPct: _num('iva'),
      vigenciaDias: int.tryParse(_t['vigencia']!.text.trim()) ?? 15,
      tiempoEntrega: _t['entrega']!.text,
      condiciones: _t['condiciones']!.text,
      prefijoFolio: _t['prefijo']!.text,
      desperdicioPct: _num('desperdicio'),
      areaMinimaM2: _num('areaMin'),
      margenPct: _num('margen'),
      medidaMaximaCm: _num('medidaMax'),
      descuentoMaximoEmpleadoPct: _num('descMax'),
    );
    try {
      await ref.read(configuracionRepositorioProvider).guardar(_original, nueva);
      if (!mounted) return;
      Avisos.snack(context, 'Configuración guardada');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Widget _campo(
    String k,
    String etiqueta, {
    String? sufijo,
    TextInputType? teclado,
    int lineas = 1,
    String? Function(String?)? validador,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: _t[k],
      keyboardType: teclado,
      maxLines: lineas,
      decoration: InputDecoration(labelText: etiqueta, suffixText: sufijo),
      validator: validador,
    ),
  );

  @override
  Widget build(BuildContext context) {
    const dec = TextInputType.numberWithOptions(decimal: true);
    final logo = _c.logoBase64;
    return Scaffold(
      appBar: AppBar(title: const Text('Negocio')),
      body: Form(
        key: _form,
        child: ListView(
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 4, 20, 24)),
          children: [
            Portada(
              icono: Icons.storefront_rounded,
              titulo: _c.nombre.isEmpty ? 'Tu negocio' : _c.nombre,
              subtitulo: 'Lo que aparece en tus cotizaciones y en el PDF',
              datos: [
                DatoPortada(
                  _c.aplicaIva ? '${Numero.corto(_c.ivaPct)} %' : 'Sin IVA',
                  'IVA',
                  icono: Icons.percent_rounded,
                ),
                DatoPortada('${_c.vigenciaDias} días', 'Vigencia', icono: Icons.event_available_rounded),
                DatoPortada(_c.prefijoFolio.isEmpty ? '—' : _c.prefijoFolio, 'Folio', icono: Icons.tag_rounded),
              ],
            ),
            const SizedBox(height: 34),
            Seccion(
              titulo: 'Datos del negocio',
              child: Column(
                children: [
                  Row(
                    children: [
                      // El logotipo, en su marco de ventana.
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppPalette.cal,
                          border: Border.all(color: Theme.of(context).colorScheme.onSurface, width: 4),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: logo == null
                            ? const Icon(Icons.image_rounded, size: 36, color: AppPalette.tinta)
                            : Image.memory(base64Decode(logo), fit: BoxFit.contain),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FilledButton(onPressed: _elegirLogo, child: const Text('Elegir logotipo')),
                            if (logo != null)
                              TextButton(
                                onPressed: () => setState(() => _c = _c.copyWith(quitarLogo: true)),
                                child: const Text('Quitar'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _campo('nombre', 'Nombre de la vidriería *', validador: (v) => Validadores.requerido(v, 'El nombre')),
                  _campo('direccion', 'Dirección', lineas: 2),
                  _campo('telefono', 'Teléfono', teclado: TextInputType.phone),
                  _campo(
                    'correo',
                    'Correo',
                    teclado: TextInputType.emailAddress,
                    validador: Validadores.correoOpcional,
                  ),
                  _campo('rfc', 'RFC', validador: Validadores.rfcOpcional),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'IVA y descuentos',
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Aplicar IVA en presupuestos nuevos'),
                    value: _c.aplicaIva,
                    onChanged: (v) => setState(() => _c = _c.copyWith(aplicaIva: v)),
                  ),
                  _campo('iva', 'IVA', sufijo: '%', teclado: dec, validador: (v) => Validadores.porcentaje(v)),
                  _campo(
                    'descMax',
                    'Descuento máximo para empleados',
                    sufijo: '%',
                    teclado: dec,
                    validador: (v) => Validadores.porcentaje(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'Reglas de cobro',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: DropdownButtonFormField<double>(
                      borderRadius: BorderRadius.circular(22),
                      key: const Key('config_redondeo'),
                      initialValue: _redondeos.contains(_c.redondeoCm) ? _c.redondeoCm : 0,
                      decoration: const InputDecoration(labelText: 'Cobrar medidas redondeadas hacia arriba'),
                      items: [
                        for (final r in _redondeos)
                          DropdownMenuItem(
                            value: r,
                            child: Text(
                              r == 0 ? 'No, cobrar la medida exacta' : 'Al múltiplo de ${Numero.corto(r)} cm',
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _c = _c.copyWith(redondeoCm: v ?? 0)),
                    ),
                  ),
                  _campo(
                    'desperdicio',
                    'Desperdicio de vidrio',
                    sufijo: '%',
                    teclado: dec,
                    validador: (v) => Validadores.porcentaje(v),
                  ),
                  _campo(
                    'areaMin',
                    'Área mínima cobrable por pieza',
                    sufijo: 'm²',
                    teclado: dec,
                    validador: (v) => Validadores.porcentaje(v, maximo: 10),
                  ),
                  _campo(
                    'margen',
                    'Margen adicional',
                    sufijo: '%',
                    teclado: dec,
                    validador: (v) => Validadores.porcentaje(v, maximo: 500),
                  ),
                  _campo(
                    'medidaMax',
                    'Medida máxima permitida',
                    sufijo: 'cm',
                    teclado: dec,
                    validador: (v) => (Numero.desdeTexto(v) ?? 0) > 0 ? null : 'Debe ser mayor que 0',
                  ),
                  Bloque(key: const Key('config_ejemplo'), child: Text(_ejemploCobro())),
                  const SizedBox(height: 10),
                  Text(
                    'Se copian a cada cotización nueva; las ya hechas conservan sus '
                    'precios y reglas.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 34),
            Seccion(
              titulo: 'Presupuestos y PDF',
              child: Column(
                children: [
                  _campo(
                    'prefijo',
                    'Prefijo del folio (VP-2026-0001)',
                    validador: (v) => RegExp(r'^[A-Za-z]{1,5}$').hasMatch(v?.trim() ?? '') ? null : 'De 1 a 5 letras',
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: DropdownButtonFormField<String>(
                      borderRadius: BorderRadius.circular(22),
                      initialValue: Moneda.desdeCodigo(_c.moneda).codigo,
                      decoration: const InputDecoration(labelText: 'Moneda'),
                      items: [
                        for (final m in Moneda.values)
                          DropdownMenuItem(value: m.codigo, child: Text('${m.codigo}, ${m.nombre}')),
                      ],
                      onChanged: (v) => setState(() => _c = _c.copyWith(moneda: v ?? _c.moneda)),
                    ),
                  ),
                  _campo(
                    'vigencia',
                    'Vigencia predeterminada',
                    sufijo: 'días',
                    teclado: TextInputType.number,
                    validador: (v) => Validadores.enteroPositivo(v, 'La vigencia'),
                  ),
                  _campo('entrega', 'Tiempo de entrega predeterminado'),
                  _campo('condiciones', 'Condiciones comerciales', lineas: 4),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              cargando: _guardando,
              onPressed: _guardar,
              icono: Icons.save_rounded,
              texto: _guardando ? 'Guardando' : 'Guardar configuración',
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              onPressed: () async {
                try {
                  await ref.read(catalogoRepositorioProvider).cargarEjemplo();
                  if (context.mounted) Avisos.snack(context, 'Catálogo de ejemplo cargado');
                } catch (e) {
                  if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                }
              },
              icono: Icons.playlist_add_rounded,
              texto: 'Cargar catálogo de ejemplo',
            ),
          ],
        ),
      ),
    );
  }
}
