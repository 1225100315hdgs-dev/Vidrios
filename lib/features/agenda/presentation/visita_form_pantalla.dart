import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../clientes/domain/cliente.dart';
import '../data/visitas_repositorio.dart';
import '../domain/visita.dart';
import '../../../core/widgets/moderno.dart';

/// Agendar o editar una visita técnica.
class VisitaFormPantalla extends ConsumerStatefulWidget {
  const VisitaFormPantalla({super.key, this.visitaId, this.fechaInicial, this.clienteId});

  final String? visitaId;
  final DateTime? fechaInicial;
  final String? clienteId;

  @override
  ConsumerState<VisitaFormPantalla> createState() => _VisitaFormState();
}

class _VisitaFormState extends ConsumerState<VisitaFormPantalla> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _notas = TextEditingController();
  String _clienteId = '';
  late DateTime _dia;
  TimeOfDay _hora = const TimeOfDay(hour: 10, minute: 0);
  int _duracion = 60;
  Visita? _original;
  bool _cargado = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final f = widget.fechaInicial ?? DateTime.now();
    _dia = DateTime(f.year, f.month, f.day);
  }

  @override
  void dispose() {
    for (final c in [_nombre, _telefono, _direccion, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  void _usarCliente(Cliente c) {
    setState(() {
      _clienteId = c.id;
      _nombre.text = c.nombre;
      _telefono.text = c.telefono;
      if ((c.direccion ?? '').isNotEmpty) _direccion.text = c.direccion!;
    });
  }

  /// Carga la visita a editar o el cliente elegido, una sola vez.
  void _cargar(List<Visita> visitas, List<Cliente> clientes) {
    if (_cargado) return;
    if (widget.visitaId != null) {
      final v = visitas.where((v) => v.id == widget.visitaId).firstOrNull;
      if (v == null) return;
      _original = v;
      _clienteId = v.clienteId;
      _nombre.text = v.clienteNombre;
      _telefono.text = v.telefono;
      _direccion.text = v.direccion;
      _notas.text = v.notas;
      _dia = DateTime(v.fecha.year, v.fecha.month, v.fecha.day);
      _hora = TimeOfDay(hour: v.fecha.hour, minute: v.fecha.minute);
      _duracion = v.duracionMin;
    } else if (widget.clienteId != null) {
      final c = clientes.where((c) => c.id == widget.clienteId).firstOrNull;
      if (c == null) return;
      _clienteId = c.id;
      _nombre.text = c.nombre;
      _telefono.text = c.telefono;
      _direccion.text = c.direccion ?? '';
    }
    _cargado = true;
  }

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _guardando = true);
    final fecha = DateTime(_dia.year, _dia.month, _dia.day, _hora.hour, _hora.minute);
    final o = _original;
    try {
      await ref.read(visitasRepositorioProvider).guardar(Visita(
            id: o?.id ?? '',
            clienteId: _clienteId,
            clienteNombre: _nombre.text,
            telefono: _telefono.text,
            direccion: _direccion.text,
            fecha: fecha,
            duracionMin: _duracion,
            notas: _notas.text,
            estado: o?.estado ?? EstadoVisita.programada,
            creadoPor: o?.creadoPor ?? '',
            creadoPorNombre: o?.creadoPorNombre ?? '',
          ));
      if (!mounted) return;
      Avisos.snack(context, 'Visita guardada. Te recordamos una hora antes.');
      context.pop();
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visitas = ref.watch(visitasProvider).value ?? const <Visita>[];
    final clientes = ref.watch(clientesProvider).value ?? const <Cliente>[];
    _cargar(visitas, clientes);
    final activos = clientes.where((c) => !c.archivado).toList();
    final t = Theme.of(context).textTheme;
    final editando = widget.visitaId != null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(editando ? 'Editar visita' : 'Agendar visita')),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _form,
                child: ListView(padding: Espacios.lista(context, const EdgeInsets.all(16)), children: [
                  EncabezadoHero(
                    icono: Icons.event_available_rounded,
                    titulo: editando ? 'Editar visita' : 'Agendar visita',
                    subtitulo: 'Te recordamos una hora antes y la confirmas por WhatsApp.',
                  ),
                  const SizedBox(height: 16),
                  GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('Cliente', style: t.titleMedium),
                      const SizedBox(height: 8),
                      if (!editando && activos.isNotEmpty)
                        Autocomplete<Cliente>(
                          displayStringForOption: (c) => c.nombre,
                          optionsBuilder: (v) {
                            final q = v.text.trim().toLowerCase();
                            if (q.isEmpty) return const Iterable<Cliente>.empty();
                            return activos.where((c) =>
                                c.nombre.toLowerCase().contains(q) || c.telefono.contains(q));
                          },
                          onSelected: _usarCliente,
                          fieldViewBuilder: (context, ctrl, foco, _) => TextField(
                            controller: ctrl,
                            focusNode: foco,
                            decoration: const InputDecoration(
                              labelText: 'Buscar cliente guardado',
                              prefixIcon: Icon(Icons.person_search_rounded),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('visita_nombre'),
                        controller: _nombre,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Nombre *'),
                        onChanged: (_) => _clienteId = '',
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Escribe el nombre del cliente' : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _telefono,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Teléfono (10 dígitos)'),
                        validator: (v) {
                          final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                          return d.isEmpty || d.length == 10 ? null : 'Deben ser 10 dígitos';
                        },
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _direccion,
                        maxLength: 300,
                        decoration: const InputDecoration(
                          labelText: 'Dirección',
                          prefixIcon: Icon(Icons.place_rounded),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('Cuándo', style: t.titleMedium),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('visita_dia'),
                            onPressed: () async {
                              final hoy = DateTime.now();
                              final d = await showDatePicker(
                                context: context,
                                initialDate: _dia,
                                firstDate: DateTime(hoy.year - 1),
                                lastDate: DateTime(hoy.year + 2),
                              );
                              if (d != null) setState(() => _dia = d);
                            },
                            icon: const Icon(Icons.calendar_month_rounded),
                            label: Text(DateFormat('EEE d MMM yyyy', 'es_MX').format(_dia)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('visita_hora'),
                            onPressed: () async {
                              final h = await showTimePicker(context: context, initialTime: _hora);
                              if (h != null) setState(() => _hora = h);
                            },
                            icon: const Icon(Icons.schedule_rounded),
                            label: Text(_hora.format(context)),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Text('Duración', style: t.labelLarge),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, children: [
                        for (final d in Visita.duraciones)
                          ChoiceChip(
                            label: Text(d < 60 ? '$d min' : '${d / 60 == d ~/ 60 ? d ~/ 60 : d / 60} h'),
                            selected: _duracion == d,
                            onSelected: (_) => setState(() => _duracion = d),
                          ),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: TextFormField(
                      controller: _notas,
                      minLines: 2,
                      maxLines: 5,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                        labelText: 'Notas',
                        hintText: 'Qué se va a medir, referencias para llegar…',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    key: const Key('visita_guardar'),
                    texto: editando ? 'Guardar cambios' : 'Agendar visita',
                    icono: Icons.event_available_rounded,
                    cargando: _guardando,
                    onPressed: _guardar,
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
