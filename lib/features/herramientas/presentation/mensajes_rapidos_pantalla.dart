import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/acciones.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../clientes/domain/cliente.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../ia/data/servicio_ia.dart';
import '../../ia/domain/ia.dart';
import '../domain/mensajes_rapidos.dart';

/// Mensajes rápidos por WhatsApp: se elige el cliente (o se escribe un
/// teléfono), luego la plantilla; el texto se puede ajustar antes de enviar.
class MensajesRapidosPantalla extends ConsumerStatefulWidget {
  const MensajesRapidosPantalla({super.key, this.clienteId});

  /// Cliente ya elegido (al abrir desde su ficha).
  final String? clienteId;

  @override
  ConsumerState<MensajesRapidosPantalla> createState() => _MensajesState();
}

class _MensajesState extends ConsumerState<MensajesRapidosPantalla> {
  Cliente? _cliente;
  bool _clienteIniciado = false;
  final _telefono = TextEditingController();
  final _nombre = TextEditingController();
  String? _categoria;
  bool _mejorando = false;

  @override
  void dispose() {
    _telefono.dispose();
    _nombre.dispose();
    super.dispose();
  }

  String get _nombreDestino => _cliente?.nombre ?? _nombre.text.trim();
  String get _telefonoDestino => _cliente?.telefono ?? _telefono.text.trim();

  Future<void> _abrir(PlantillaMensaje p) async {
    final negocio = ref.read(configuracionActualProvider).nombre;
    final texto = TextEditingController(
      text: p.rellenar(cliente: _nombreDestino, negocio: negocio),
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => ConCampos(
        campos: [texto],
        child: StatefulBuilder(
          builder: (ctx, setSheet) {
            final t = Theme.of(ctx).textTheme;
            final tel = _telefonoDestino.replaceAll(RegExp(r'\D'), '');
            Future<void> mejorar(String tono) async {
              setSheet(() => _mejorando = true);
              try {
                final nuevo = await ref
                    .read(servicioIAProvider)
                    .texto(PromptsIA.mejorarMensaje(texto.text, tono: tono));
                // Si cerró la hoja mientras Vidrín escribía, ya no hay dónde ponerlo.
                if (nuevo.isNotEmpty && ctx.mounted) texto.text = nuevo;
              } catch (e) {
                if (ctx.mounted) Avisos.snack(ctx, ErroresIA.mensaje(e), error: true);
              } finally {
                _mejorando = false;
                if (ctx.mounted) setSheet(() {});
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(p.titulo, style: t.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      tel.length >= 10
                          ? 'Para ${_nombreDestino.isEmpty ? tel : _nombreDestino}'
                          : 'Sin teléfono: se puede compartir por otra app.',
                      style: t.bodySmall?.copyWith(color: Showroom.of(ctx).tenue),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('mensaje_texto'),
                      controller: texto,
                      minLines: 4,
                      maxLines: 10,
                      decoration: const InputDecoration(labelText: 'Mensaje (puedes editarlo)'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        VidrinAvatar(
                          tamano: 34,
                          flotar: false,
                          estado: _mejorando ? EstadoVidrin.pensando : EstadoVidrin.reposo,
                        ),
                        const SizedBox(width: 10),
                        Text(_mejorando ? 'Vidrín lo está mejorando' : 'Que Vidrín lo mejore', style: t.titleSmall),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final tono in const ['Más amable', 'Más formal', 'Más corto'])
                          ActionChip(
                            label: Text(tono),
                            onPressed: _mejorando ? null : () => mejorar(tono.toLowerCase()),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      key: const Key('mensaje_whatsapp'),
                      texto: 'Enviar por WhatsApp',
                      icono: Iconos.mensaje,
                      onPressed: tel.length < 10
                          ? null
                          : () async {
                              final ok = await Contacto.whatsApp(tel, mensaje: texto.text.trim());
                              if (!ok && ctx.mounted) {
                                Avisos.snack(ctx, 'No se pudo abrir WhatsApp.', error: true);
                              } else if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                            },
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () {
                        final mensaje = texto.text.trim();
                        if (mensaje.isEmpty) {
                          Avisos.snack(ctx, 'Escribe el mensaje primero.', error: true);
                          return;
                        }
                        SharePlus.instance.share(ShareParams(text: mensaje));
                      },
                      icon: const Icon(Iconos.compartir),
                      label: const Text('Compartir por otra app'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clientes = ref.watch(clientesProvider).value ?? const <Cliente>[];
    if (!_clienteIniciado && widget.clienteId != null && clientes.isNotEmpty) {
      _clienteIniciado = true;
      for (final c in clientes) {
        if (c.id == widget.clienteId) _cliente = c;
      }
    }
    final activos = clientes.where((c) => !c.archivado).toList()
      ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final lista = MensajesRapidos.plantillas.where((p) => _categoria == null || p.categoria == _categoria).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mensajes rápidos')),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.only(bottom: 24)),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Seccion(
                    titulo: '¿A quién?',
                    enHoja: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Autocomplete<Cliente>(
                          key: const Key('mensaje_cliente'),
                          initialValue: TextEditingValue(text: _cliente?.nombre ?? ''),
                          displayStringForOption: (c) => c.nombre,
                          optionsBuilder: (v) {
                            final q = v.text.trim().toLowerCase();
                            if (q.isEmpty) return activos.take(8);
                            return activos.where((c) => c.nombre.toLowerCase().contains(q) || c.telefono.contains(q));
                          },
                          onSelected: (c) => setState(() => _cliente = c),
                          fieldViewBuilder: (context, ctrl, foco, enviar) => TextField(
                            controller: ctrl,
                            focusNode: foco,
                            decoration: InputDecoration(
                              labelText: 'Cliente guardado',
                              prefixIcon: const Icon(Iconos.buscarPersona),
                              suffixIcon: _cliente == null
                                  ? null
                                  : IconButton(
                                      tooltip: 'Quitar',
                                      icon: const Icon(Iconos.cerrar),
                                      onPressed: () {
                                        ctrl.clear();
                                        setState(() => _cliente = null);
                                      },
                                    ),
                            ),
                            onChanged: (_) {
                              if (_cliente != null) setState(() => _cliente = null);
                            },
                          ),
                        ),
                        if (_cliente == null) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _nombre,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(labelText: 'O su nombre'),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  key: const Key('mensaje_telefono'),
                                  controller: _telefono,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(labelText: 'Teléfono', hintText: '10 dígitos'),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          Text('WhatsApp: ${_cliente!.telefono}', style: t.bodySmall?.copyWith(color: k.tenue)),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: TituloSeccion('¿Qué le dices?')),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('Todos'),
                          selected: _categoria == null,
                          onSelected: (_) => setState(() => _categoria = null),
                        ),
                      ),
                      for (final cat in MensajesRapidos.categorias)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: _categoria == cat,
                            onSelected: (_) => setState(() => _categoria = cat),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: HojaFilas(
                    sangria: 18,
                    hijos: [
                      for (final p in lista)
                        InkWell(
                          key: Key('plantilla_${p.id}'),
                          onTap: () => _abrir(p),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 13, 14, 14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.titulo, style: t.titleSmall),
                                      const SizedBox(height: 2),
                                      // El mensaje como lo va a recibir el cliente.
                                      Text(
                                        p.rellenar(cliente: _nombreDestino, negocio: negocio),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.bodySmall?.copyWith(color: k.tenue),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(Iconos.mensaje, size: 19, color: k.tenue),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
