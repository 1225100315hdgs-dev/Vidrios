import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/limites.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../data/clientes_repositorio.dart';
import '../domain/cliente.dart';

/// Alta y edición de cliente con detección de duplicados por teléfono.
/// Si se abre con [rapido] = true (desde el presupuesto), solo pide nombre y
/// teléfono y devuelve el cliente con Navigator.pop.
class ClienteFormPantalla extends ConsumerStatefulWidget {
  const ClienteFormPantalla({super.key, this.clienteId, this.rapido = false});

  final String? clienteId;
  final bool rapido;

  @override
  ConsumerState<ClienteFormPantalla> createState() => _ClienteFormPantallaState();
}

class _ClienteFormPantallaState extends ConsumerState<ClienteFormPantalla> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _correo = TextEditingController();
  final _direccion = TextEditingController();
  final _rfc = TextEditingController();
  final _notas = TextEditingController();
  Cliente? _original;
  bool _cargado = false;

  /// Por qué no se pudo abrir para editar (lo borraron, no hay internet).
  String? _problema;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    if (widget.clienteId == null) {
      _cargado = true;
    } else {
      ref
          .read(clientesRepositorioProvider)
          .observar(widget.clienteId!)
          .first
          .then(
            (c) {
              if (!mounted) return;
              if (c == null) {
                setState(() => _problema = 'Este cliente ya no existe');
                return;
              }
              setState(() {
                _original = c;
                _nombre.text = c.nombre;
                _telefono.text = c.telefono;
                _correo.text = c.correo ?? '';
                _direccion.text = c.direccion ?? '';
                _rfc.text = c.rfc ?? '';
                _notas.text = c.notas;
                _cargado = true;
              });
            },
            onError: (Object e) {
              if (mounted) setState(() => _problema = Fallo.mensajeDe(e));
            },
          );
    }
  }

  @override
  void dispose() {
    for (final c in [_nombre, _telefono, _correo, _direccion, _rfc, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final repo = ref.read(clientesRepositorioProvider);
    try {
      final duplicado = await repo.buscarPorTelefono(_telefono.text, excepto: _original?.id);
      if (duplicado != null && mounted) {
        final abrir = await Avisos.confirmar(
          context,
          titulo: 'Teléfono ya registrado',
          mensaje:
              '${duplicado.nombre} ya tiene el teléfono '
              '${duplicado.telefonoFormateado}. ¿Quieres usar ese cliente?',
          aceptar: widget.rapido ? 'Usar ese cliente' : 'Abrir cliente',
        );
        if (!mounted) return;
        setState(() => _guardando = false);
        if (abrir) {
          if (widget.rapido) {
            Navigator.of(context).pop(duplicado);
          } else {
            context.pushReplacement(Rutas.cliente(duplicado.id));
          }
        }
        return;
      }
      String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
      final c = Cliente(
        id: _original?.id ?? '',
        nombre: _nombre.text.trim(),
        telefono: _telefono.text,
        correo: opt(_correo),
        direccion: opt(_direccion),
        rfc: opt(_rfc),
        notas: _notas.text.trim(),
        archivado: _original?.archivado ?? false,
        creadoPor: _original?.creadoPor ?? '',
        creadoEn: _original?.creadoEn ?? DateTime.now(),
      );
      final guardado = await repo.guardar(c);
      if (!mounted) return;
      Avisos.snack(context, 'Cliente guardado');
      if (widget.rapido) {
        Navigator.of(context).pop(guardado);
      } else if (_original == null) {
        context.pushReplacement(Rutas.cliente(guardado.id));
      } else {
        context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final edicion = widget.clienteId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.rapido ? 'Alta rápida de cliente' : (edicion ? 'Editar cliente' : 'Nuevo cliente')),
      ),
      body: _problema != null
          ? EstadoVacio(icono: Iconos.sinPersona, titulo: _problema!)
          : !_cargado
          ? const ListaEsqueleto(filas: 4)
          : Form(
              key: _form,
              child: ListView(
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    child: Text(
                      'Los campos con * son obligatorios.',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                  TextFormField(
                    key: const Key('cliente_nombre'),
                    controller: _nombre,
                    inputFormatters: hasta(150),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Nombre completo *', prefixIcon: Icon(Iconos.persona)),
                    validator: (v) => Validadores.requerido(v, 'El nombre'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const Key('cliente_telefono'),
                    controller: _telefono,
                    keyboardType: TextInputType.phone,
                    textInputAction: widget.rapido ? TextInputAction.done : TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono (10 dígitos) *',
                      hintText: '418 123 4567',
                      prefixIcon: Icon(Iconos.telefono),
                    ),
                    validator: Validadores.telefono,
                  ),
                  if (!widget.rapido) ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _correo,
                      inputFormatters: hasta(200),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Correo (opcional)',
                        prefixIcon: Icon(Iconos.correo),
                      ),
                      validator: Validadores.correoOpcional,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _direccion,
                      inputFormatters: hasta(300),
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Dirección (opcional)',
                        prefixIcon: Icon(Iconos.lugar),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _rfc,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'RFC (opcional)',
                        prefixIcon: Icon(Iconos.credencial),
                      ),
                      validator: Validadores.rfcOpcional,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _notas,
                      inputFormatters: hasta(1000),
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Notas', prefixIcon: Icon(Iconos.notas)),
                    ),
                  ],
                  const SizedBox(height: 24),
                  PrimaryButton(
                    key: const Key('cliente_guardar'),
                    cargando: _guardando,
                    onPressed: _guardar,
                    icono: Iconos.guardar,
                    texto: _guardando ? 'Guardando' : 'Guardar cliente',
                  ),
                ],
              ),
            ),
    );
  }
}
