import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/validadores.dart';
import '../../../core/utilidades/limites.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/primary_button.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../clientes/domain/cliente.dart';
import '../data/visitas_repositorio.dart';
import '../domain/visita.dart';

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
      await ref
          .read(visitasRepositorioProvider)
          .guardar(
            Visita(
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
            ),
          );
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

    const hueco = SizedBox(height: 10);
    return Scaffold(
      appBar: AppBar(title: Text(editando ? 'Editar visita' : 'Agendar visita')),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _form,
              child: ListView(
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 0, 16, 24)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 18),
                    child: Text(
                      'Te recordamos una hora antes y la confirmas por WhatsApp.',
                      style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue),
                    ),
                  ),
                  Seccion(
                    titulo: 'Cliente',
                    enHoja: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!editando && activos.isNotEmpty) ...[
                          Autocomplete<Cliente>(
                            displayStringForOption: (c) => c.nombre,
                            optionsBuilder: (v) {
                              final q = v.text.trim().toLowerCase();
                              if (q.isEmpty) return const Iterable<Cliente>.empty();
                              return activos.where((c) => c.nombre.toLowerCase().contains(q) || c.telefono.contains(q));
                            },
                            onSelected: _usarCliente,
                            fieldViewBuilder: (context, ctrl, foco, _) => TextField(
                              controller: ctrl,
                              focusNode: foco,
                              decoration: const InputDecoration(
                                labelText: 'Buscar cliente guardado',
                                prefixIcon: Icon(Iconos.buscarPersona),
                              ),
                            ),
                          ),
                          hueco,
                        ],
                        TextFormField(
                          key: const Key('visita_nombre'),
                          controller: _nombre,
                          inputFormatters: hasta(150),
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Nombre *'),
                          onChanged: (_) => _clienteId = '',
                          validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el nombre del cliente' : null,
                        ),
                        hueco,
                        TextFormField(
                          controller: _telefono,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Teléfono (10 dígitos)'),
                          validator: (v) {
                            final d = Validadores.telefono10(v ?? '');
                            return d.isEmpty || d.length == 10 ? null : 'Deben ser 10 dígitos';
                          },
                        ),
                        hueco,
                        TextFormField(
                          controller: _direccion,
                          maxLength: 300,
                          decoration: const InputDecoration(labelText: 'Dirección', prefixIcon: Icon(Iconos.lugar)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Seccion(
                    titulo: 'Cuándo',
                    enHoja: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _Elegir(
                                clave: const Key('visita_dia'),
                                etiqueta: 'Día',
                                valor: DateFormat('EEE d MMM', 'es_MX').format(_dia),
                                onTap: () async {
                                  final hoy = DateTime.now();
                                  final d = await showDatePicker(
                                    context: context,
                                    initialDate: _dia,
                                    firstDate: DateTime(hoy.year - 1),
                                    lastDate: DateTime(hoy.year + 2),
                                  );
                                  if (d != null && mounted) setState(() => _dia = d);
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: _Elegir(
                                clave: const Key('visita_hora'),
                                etiqueta: 'Hora',
                                valor: _hora.format(context),
                                onTap: () async {
                                  final h = await showTimePicker(context: context, initialTime: _hora);
                                  if (h != null && mounted) setState(() => _hora = h);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text('Duración', style: t.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final d in Visita.duraciones)
                              ChoiceChip(
                                label: Text(d < 60 ? '$d min' : '${d / 60 == d ~/ 60 ? d ~/ 60 : d / 60} h'),
                                selected: _duracion == d,
                                onSelected: (_) => setState(() => _duracion = d),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _notas,
                    minLines: 2,
                    maxLines: 5,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'Notas',
                      hintText: 'Qué se va a medir, referencias para llegar…',
                    ),
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    key: const Key('visita_guardar'),
                    texto: editando ? 'Guardar cambios' : 'Agendar visita',
                    icono: Iconos.visitaLista,
                    cargando: _guardando,
                    onPressed: _guardar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dato que se elige al tocar: su nombre y el valor en grande.
class _Elegir extends StatelessWidget {
  const _Elegir({required this.clave, required this.etiqueta, required this.valor, required this.onTap});

  final Key clave;
  final String etiqueta;
  final String valor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Hoja(
      key: clave,
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 11),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(valor, maxLines: 1, style: t.titleMedium),
          ),
        ],
      ),
    );
  }
}
