import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/dinero.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../../core/widgets/pieza.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../../herramientas/presentation/foto_herramienta.dart';
import '../data/servicio_ia.dart';
import '../domain/ia.dart';
import '../domain/voz.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../presupuestos/presentation/tarjeta_cotizacion.dart';
import 'vidrin_avatar.dart';

/// Leer la hoja de medidas con IA: el cliente trae sus medidas en papel, se
/// toma la foto y la IA las pasa a una lista que se revisa y se convierte en
/// cotización en un toque.
class LeerHojaIAPantalla extends ConsumerStatefulWidget {
  const LeerHojaIAPantalla({super.key});

  @override
  ConsumerState<LeerHojaIAPantalla> createState() => _LeerHojaState();
}

class _LeerHojaState extends ConsumerState<LeerHojaIAPantalla> {
  FotoHerramienta? _foto;
  List<MedidaLeida>? _medidas;

  /// Cliente, teléfono y vidrio que Vidrín leyó en la hoja (si venían).
  CotizacionVoz _datos = const CotizacionVoz();
  bool _leyendo = false;
  String? _error;

  Future<void> _elegir(ImageSource origen) async {
    final f = await FotoHerramienta.elegir(context, origen);
    if (!mounted || f == null) return;
    setState(() {
      _foto = f;
      _medidas = null;
      _error = null;
    });
    await _leer();
  }

  Future<void> _leer() async {
    final foto = _foto;
    if (foto == null) return;
    setState(() {
      _leyendo = true;
      _error = null;
    });
    try {
      final r = await ref.read(servicioIAProvider).cotizarPorFoto(foto.bytes);
      final m = r.medidas;
      if (!mounted) return;
      setState(() {
        _datos = r;
        _medidas = m;
        if (m.isEmpty) _error = 'No encontré medidas en la foto. Intenta con más luz y de frente.';
      });
    } catch (e) {
      if (mounted) setState(() => _error = ErroresIA.mensaje(e));
    } finally {
      if (mounted) setState(() => _leyendo = false);
    }
  }

  Future<void> _editar(int i) async {
    final m = _medidas![i];
    String f(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    final ancho = TextEditingController(text: f(m.anchoCm));
    final alto = TextEditingController(text: f(m.altoCm));
    final piezas = TextEditingController(text: '${m.piezas}');
    final r = await showDialog<MedidaLeida>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text('Medida ${i + 1} (cm)'),
        content: Row(
          children: [
            Expanded(
              child: TextField(
                controller: ancho,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Ancho'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: alto,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Alto'),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 64,
              child: TextField(
                controller: piezas,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pzas'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final a = Numero.desdeTexto(ancho.text);
              final h = Numero.desdeTexto(alto.text);
              final p = int.tryParse(piezas.text) ?? 1;
              if (a == null || h == null || a <= 0 || h <= 0) return;
              Navigator.pop(ctx, MedidaLeida(ancho: a, alto: h, piezas: p < 1 ? 1 : p, nota: m.nota));
            },
            child: const Text('Listo'),
          ),
        ],
      ),
    );
    // Sin dispose: el cuadro aún los usa mientras se cierra.
    if (r != null && mounted) setState(() => _medidas![i] = r);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = Showroom.of(context);
    final medidas = _medidas;
    final dudosas = medidas?.where((m) => m.dudosa).length ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Leer hoja con IA')),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
              children: [
                if (_foto == null) ...[
                  const _HojaEjemplo(),
                  const SizedBox(height: 24),
                  Text('Toma foto a la hoja del cliente', style: t.headlineLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Vidrín lee las medidas (cm, mm, metros o pulgadas, con fracciones), '
                    'las pasa a centímetros y te deja revisarlas antes de cotizar.',
                    style: t.bodyLarge?.copyWith(color: k.tenue),
                  ),
                  const SizedBox(height: 22),
                  BotonesFoto(alElegir: _elegir),
                ] else ...[
                  Container(
                    constraints: const BoxConstraints(maxHeight: 280),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: k.hoja,
                      borderRadius: BorderRadius.circular(AppTheme.radioGrande),
                      boxShadow: k.sombraHoja,
                    ),
                    child: Image.memory(_foto!.bytes, fit: BoxFit.contain, gaplessPlayback: true),
                  ),
                  const SizedBox(height: 18),
                  if (_leyendo)
                    Row(
                      children: [
                        const VidrinAvatar(tamano: 64, estado: EstadoVidrin.pensando),
                        const SizedBox(width: 18),
                        Expanded(child: Text('Vidrín está leyendo las medidas', style: t.headlineSmall)),
                      ],
                    ),
                  if (_error != null && !_leyendo)
                    Nota(
                      _error!,
                      tono: k.peligro,
                      icono: Iconos.alerta,
                      accion: Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(onPressed: _leer, child: const Text('Reintentar')),
                          TextButton(onPressed: () => setState(() => _foto = null), child: const Text('Otra foto')),
                        ],
                      ),
                    ),
                  if (medidas != null && medidas.isNotEmpty && !_leyendo) ...[
                    Column(
                      key: const Key('ia_medidas'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          medidas.length == 1 ? '1 medida en cm' : '${medidas.length} medidas en cm',
                          style: t.headlineMedium,
                        ),
                        if (_datos.cliente.isNotEmpty || _datos.telefono.isNotEmpty || _datos.material.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              [
                                if (_datos.cliente.isNotEmpty) _datos.cliente,
                                if (_datos.telefono.isNotEmpty) _datos.telefono,
                                if (_datos.material.isNotEmpty) _datos.material,
                              ].join(', '),
                              style: t.titleSmall,
                            ),
                          ),
                        if (dudosas > 0)
                          Nota(
                            'Revisa las marcadas: Vidrín no estaba seguro de leerlas bien.',
                            tono: k.advertencia,
                            icono: Iconos.alerta,
                            margen: const EdgeInsets.only(top: 12),
                          ),
                        const SizedBox(height: 14),
                        HojaFilas(
                          sangria: 84,
                          hijos: [
                            for (final (i, m) in medidas.indexed)
                              ListTile(
                                contentPadding: const EdgeInsets.fromLTRB(8, 2, 6, 2),
                                horizontalTitleGap: 8,
                                leading: MuestraPieza(
                                  PiezasCotizacion.vano(m.anchoCm, m.altoCm, TipoTrabajo.ventanas, nombre: m.nota),
                                  luz: m.dudosa ? k.advertencia.canto : k.tinta,
                                  ancho: 64,
                                  alto: 60,
                                ),
                                title: Text(
                                  '${m.textoCm} cm${m.piezas > 1 ? ', ${m.piezas} pzas' : ''}',
                                  style: t.titleMedium,
                                ),
                                subtitle: m.dudosa || m.unidad != 'cm' || m.nota.isNotEmpty
                                    ? Text(
                                        [
                                          if (m.dudosa) 'Revísala',
                                          if (m.unidad != 'cm') 'Escrito en ${m.unidad}',
                                          if (m.nota.isNotEmpty) m.nota,
                                        ].join(', '),
                                        style: m.dudosa ? TextStyle(color: k.advertencia.contenido) : null,
                                      )
                                    : null,
                                onTap: () => _editar(i),
                                trailing: IconButton(
                                  tooltip: 'Quitar',
                                  icon: const Icon(Iconos.borrar, size: 19),
                                  onPressed: () => setState(() => medidas.removeAt(i)),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() => medidas.add(const MedidaLeida(ancho: 100, alto: 100, dudosa: true)));
                              _editar(medidas.length - 1);
                            },
                            icon: const Icon(Iconos.mas),
                            label: const Text('Agregar medida'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      key: const Key('ia_cotizar'),
                      texto: 'Armar la cotización',
                      icono: Iconos.ia,
                      onPressed: medidas.isEmpty
                          ? null
                          : () {
                              // Con el cliente y el vidrio que se leyeron, la
                              // cotización se abre ya armada.
                              final vidrios = (ref.read(materialesActivosProvider).value ?? const [])
                                  .where((m) => m.esVidrio)
                                  .toList();
                              final material = CotizacionVoz.buscarMaterial(_datos.material, vidrios);
                              context.push(
                                Rutas.presupuestoDictado(
                                  medidas: medidas.map((m) => m.parametro).join(','),
                                  nombre: _datos.cliente,
                                  telefono: _datos.telefono,
                                  material: material?.id,
                                ),
                              );
                            },
                    ),
                    const SizedBox(height: 10),
                    SecondaryButton(
                      onPressed: () => setState(() {
                        _foto = null;
                        _medidas = null;
                        _datos = const CotizacionVoz();
                      }),
                      icono: Iconos.camara,
                      texto: 'Leer otra hoja',
                    ),
                  ],
                ],
                const SizedBox(height: 18),
                Text(
                  'La foto se envía a Gemini (Google) solo para leerla; no se guarda. '
                  'Revisa siempre las medidas antes de cortar.',
                  style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// De la hoja al vidrio: a la izquierda las medidas escritas a mano y a la
/// derecha las piezas a escala.
class _HojaEjemplo extends StatelessWidget {
  const _HojaEjemplo();

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return SizedBox(
      height: 224,
      child: Row(
        children: [
          Transform.rotate(
            angle: -0.05,
            child: Container(
              width: 122,
              padding: const EdgeInsets.fromLTRB(16, 16, 10, 6),
              decoration: BoxDecoration(
                color: k.hoja,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: k.linea),
                boxShadow: k.sombraHoja,
              ),
              // Es un dibujo de una hoja: su letra no crece con la del teléfono.
              child: MediaQuery.withNoTextScaling(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final x in const ['1.20 × 1.50', '90 × 60', '1.80 × 1.10'])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: Text(x, style: t.titleSmall?.copyWith(fontStyle: FontStyle.italic)),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: EscenaPiezas(
              luz: k.vidrio,
              vanos: const [Vano(120, 150, hojas: 2), Vano(90, 60), Vano(180, 110, hojas: 2)],
              margen: const EdgeInsets.fromLTRB(22, 14, 26, 20),
            ),
          ),
        ],
      ),
    );
  }
}
