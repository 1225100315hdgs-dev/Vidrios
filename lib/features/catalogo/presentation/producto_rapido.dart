import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/limites.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/selector.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../data/catalogo_repositorio.dart';
import '../domain/catalogo.dart';

/// Resultado del alta rápida: el producto y si quedó en el catálogo.
class ProductoNuevo {
  const ProductoNuevo(this.material, {required this.enCatalogo});
  final MaterialCatalogo material;

  /// false = solo para este presupuesto (empleado, o el admin no quiso
  /// guardarlo). En ese caso material.id viene vacío.
  final bool enCatalogo;
}

/// Hoja inferior para dar de alta un vidrio o espejo nuevo sin salir del
/// presupuesto. El administrador lo guarda en el catálogo; el empleado lo usa
/// solo en este presupuesto (las reglas no le permiten escribir el catálogo).
Future<ProductoNuevo?> altaRapidaVidrio(BuildContext context, {String nombre = ''}) =>
    showModalBottomSheet<ProductoNuevo>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AltaRapidaVidrio(nombreInicial: nombre),
    );

class _AltaRapidaVidrio extends ConsumerStatefulWidget {
  const _AltaRapidaVidrio({required this.nombreInicial});
  final String nombreInicial;

  @override
  ConsumerState<_AltaRapidaVidrio> createState() => _AltaRapidaVidrioState();
}

class _AltaRapidaVidrioState extends ConsumerState<_AltaRapidaVidrio> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.nombreInicial);
  final _grosor = TextEditingController();
  final _precio = TextEditingController();
  final _costo = TextEditingController();
  String _categoria = 'Vidrio';
  bool _guardarEnCatalogo = true;
  bool _guardando = false;

  @override
  void dispose() {
    for (final c in [_nombre, _grosor, _precio, _costo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _aceptar(bool esAdmin) async {
    if (_guardando || !_form.currentState!.validate()) return;
    final enCatalogo = esAdmin && _guardarEnCatalogo;
    final repo = ref.read(catalogoRepositorioProvider);
    final m = MaterialCatalogo(
      id: enCatalogo ? repo.nuevoIdMaterial() : '',
      nombre: _nombre.text.trim(),
      categoria: _categoria,
      tipoVidrio: _nombre.text.trim(),
      grosorMm: Numero.desdeTexto(_grosor.text)!,
      precioCentavos: Dinero.desdeTexto(_precio.text)!,
      actualizadoEn: DateTime.now(),
    );
    if (!enCatalogo) {
      Navigator.of(context).pop(ProductoNuevo(m, enCatalogo: false));
      return;
    }
    setState(() => _guardando = true);
    var sinConexion = false;
    try {
      // Sin internet, Firestore guarda el cambio en el teléfono y lo sube
      // después; no se espera más de 8 segundos la confirmación.
      await repo.guardarMaterial(m, costoCentavos: Dinero.desdeTexto(_costo.text)).timeout(const Duration(seconds: 8));
    } on TimeoutException {
      sinConexion = true;
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      Avisos.snack(context, Fallo.mensajeDe(e), error: true);
      return;
    }
    if (!mounted) return;
    Avisos.snack(
      context,
      sinConexion ? 'Se agregará al catálogo cuando vuelva la conexión' : '${m.nombre} agregado al catálogo',
    );
    Navigator.of(context).pop(ProductoNuevo(m, enCatalogo: true));
  }

  @override
  Widget build(BuildContext context) {
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TituloSeccion('Nuevo producto'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  esAdmin
                      ? 'Se usa en esta pieza y, si quieres, queda en tu catálogo.'
                      : 'Se usa solo en este presupuesto. Pide al administrador que '
                            'lo agregue al catálogo.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Showroom.of(context).tenue),
                ),
              ),
              const SizedBox(height: 12),
              Selector<String>(
                opciones: const {'Vidrio': 'Vidrio', 'Espejo': 'Espejo'},
                valor: _categoria,
                alCambiar: (v) => setState(() => _categoria = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('producto_nombre'),
                controller: _nombre,
                inputFormatters: hasta(120),
                autofocus: widget.nombreInicial.isEmpty,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nombre *', hintText: 'Filtrasol bronce'),
                validator: (v) => Validadores.requerido(v, 'El nombre'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: TextFormField(
                      key: const Key('producto_grosor'),
                      controller: _grosor,
                      keyboardType: decimal,
                      decoration: const InputDecoration(labelText: 'Grosor *', suffixText: 'mm'),
                      validator: (v) {
                        final n = Numero.desdeTexto(v);
                        return (n == null || n <= 0 || n > 50) ? 'De 1 a 50' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('producto_precio'),
                      controller: _precio,
                      keyboardType: decimal,
                      decoration: const InputDecoration(labelText: 'Precio de venta por m² *', prefixText: r'$ '),
                      validator: (v) {
                        final c = Dinero.desdeTexto(v);
                        return (c == null || c <= 0) ? 'Escribe un precio válido' : null;
                      },
                    ),
                  ),
                ],
              ),
              if (esAdmin) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _costo,
                  keyboardType: decimal,
                  decoration: const InputDecoration(
                    labelText: 'Costo de compra por m² (opcional)',
                    helperText: 'Solo lo ves tú',
                    prefixText: r'$ ',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty ? null : Validadores.dinero(v, 'El costo'),
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  key: const Key('producto_guardar_catalogo'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Guardar en el catálogo'),
                  subtitle: const Text('Para usarlo en otros presupuestos'),
                  value: _guardarEnCatalogo,
                  onChanged: (v) => setState(() => _guardarEnCatalogo = v),
                ),
              ],
              const SizedBox(height: 12),
              PrimaryButton(
                key: const Key('producto_aceptar'),
                cargando: _guardando,
                onPressed: () => _aceptar(esAdmin),
                icono: Iconos.listo,
                texto: _guardando ? 'Guardando' : 'Usar este producto',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
