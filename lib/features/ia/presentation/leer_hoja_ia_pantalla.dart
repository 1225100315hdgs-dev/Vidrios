import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../herramientas/presentation/foto_herramienta.dart';
import '../data/servicio_ia.dart';
import '../domain/ia.dart';
import '../domain/voz.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import 'vidrin_avatar.dart';
import '../../../core/widgets/moderno.dart';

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
    final f = await FotoHerramienta.elegir(origen);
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
        title: Text('Medida ${i + 1} (cm)'),
        content: Row(children: [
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
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final a = double.tryParse(ancho.text.replaceAll(',', '.'));
              final h = double.tryParse(alto.text.replaceAll(',', '.'));
              final p = int.tryParse(piezas.text) ?? 1;
              if (a == null || h == null || a <= 0 || h <= 0) return;
              Navigator.pop(
                ctx,
                MedidaLeida(ancho: a, alto: h, piezas: p < 1 ? 1 : p, nota: m.nota),
              );
            },
            child: const Text('Listo'),
          ),
        ],
      ),
    );
    // Sin dispose: el cuadro aún los usa mientras se cierra.
    if (r != null) setState(() => _medidas![i] = r);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final medidas = _medidas;
    final dudosas = medidas?.where((m) => m.dudosa).length ?? 0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Leer hoja con IA')),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(padding: Espacios.lista(context, const EdgeInsets.all(16)), children: [
                EncabezadoHero(
                  icono: Icons.document_scanner_rounded,
                  titulo: 'Leer hoja con IA',
                  subtitulo: 'Toma foto a la hoja de medidas y Vidrín arma la lista para cotizar.',
                ),
                const SizedBox(height: 16),
                if (_foto == null)
                  GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(children: [
                      const VidrinAvatar(tamano: 72),
                      const SizedBox(height: 10),
                      Text('Toma foto a la hoja del cliente', style: t.titleLarge, textAlign: TextAlign.center),
                      const SizedBox(height: 6),
                      Text(
                        'Vidrín lee las medidas (cm, mm, metros o pulgadas, con fracciones), '
                        'las pasa a centímetros y te deja revisarlas antes de cotizar.',
                        textAlign: TextAlign.center,
                        style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      BotonesFoto(alElegir: _elegir),
                    ]),
                  )
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: Image.memory(_foto!.bytes, fit: BoxFit.contain, gaplessPlayback: true),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_leyendo)
                    GlassCard(
                      child: Row(children: [
                        const VidrinAvatar(tamano: 44, estado: EstadoVidrin.pensando),
                        const SizedBox(width: 14),
                        Expanded(child: Text('Vidrín está leyendo las medidas…', style: t.bodyLarge)),
                      ]),
                    ),
                  if (_error != null && !_leyendo)
                    GlassCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(_error!, style: TextStyle(color: k.peligro.contenido)),
                        const SizedBox(height: 8),
                        Row(children: [
                          TextButton.icon(
                            onPressed: _leer,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Reintentar'),
                          ),
                          TextButton.icon(
                            onPressed: () => setState(() => _foto = null),
                            icon: const Icon(Icons.add_a_photo_rounded),
                            label: const Text('Otra foto'),
                          ),
                        ]),
                      ]),
                    ),
                  if (medidas != null && medidas.isNotEmpty && !_leyendo) ...[
                    GlassCard(
                      key: const Key('ia_medidas'),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text('${medidas.length} medida(s) en cm', style: t.titleMedium),
                        if (_datos.cliente.isNotEmpty || _datos.telefono.isNotEmpty || _datos.material.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Wrap(spacing: 6, runSpacing: 6, children: [
                              if (_datos.cliente.isNotEmpty)
                                Chip(avatar: const Icon(Icons.person_rounded, size: 16), label: Text(_datos.cliente)),
                              if (_datos.telefono.isNotEmpty)
                                Chip(avatar: const Icon(Icons.phone_rounded, size: 16), label: Text(_datos.telefono)),
                              if (_datos.material.isNotEmpty)
                                Chip(avatar: const Icon(Icons.window_rounded, size: 16), label: Text(_datos.material)),
                            ]),
                          ),
                        if (dudosas > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Revisa las marcadas: Vidrín no estaba seguro de leerlas bien.',
                              style: t.bodySmall?.copyWith(color: k.advertencia.contenido),
                            ),
                          ),
                        const SizedBox(height: 6),
                        for (var i = 0; i < medidas.length; i++)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: medidas[i].dudosa ? k.advertencia.fondo : c.primaryContainer,
                              child: medidas[i].dudosa
                                  ? Icon(Icons.priority_high_rounded, color: k.advertencia.contenido)
                                  : Text('${i + 1}'),
                            ),
                            title: Text(
                                '${medidas[i].textoCm} cm'
                                '${medidas[i].piezas > 1 ? '  ·  ${medidas[i].piezas} pzas' : ''}'),
                            subtitle: Text([
                              if (medidas[i].unidad != 'cm') 'Escrito en ${medidas[i].unidad}',
                              if (medidas[i].nota.isNotEmpty) medidas[i].nota,
                            ].join(' · ')),
                            onTap: () => _editar(i),
                            trailing: IconButton(
                              tooltip: 'Quitar',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => setState(() => medidas.removeAt(i)),
                            ),
                          ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() => medidas.add(const MedidaLeida(ancho: 100, alto: 100, dudosa: true)));
                            _editar(medidas.length - 1);
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Agregar medida'),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      key: const Key('ia_cotizar'),
                      texto: 'Armar la cotización (${medidas.length} medida(s))',
                      icono: Icons.auto_awesome_rounded,
                      onPressed: medidas.isEmpty
                          ? null
                          : () {
                              // Con el cliente y el vidrio que se leyeron, la
                              // cotización se abre ya armada.
                              final vidrios = (ref.read(materialesActivosProvider).value ?? const [])
                                  .where((m) => m.esVidrio)
                                  .toList();
                              final material = CotizacionVoz.buscarMaterial(_datos.material, vidrios);
                              context.push(Rutas.presupuestoDictado(
                                medidas: medidas.map((m) => m.parametro).join(','),
                                nombre: _datos.cliente,
                                telefono: _datos.telefono,
                                material: material?.id,
                              ));
                            },
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _foto = null;
                        _medidas = null;
                        _datos = const CotizacionVoz();
                      }),
                      icon: const Icon(Icons.add_a_photo_rounded),
                      label: const Text('Leer otra hoja'),
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                Text(
                  'La foto se envía a Gemini (Google) solo para leerla; no se guarda. '
                  'Revisa siempre las medidas antes de cortar.',
                  textAlign: TextAlign.center,
                  style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
