import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/moderno.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../data/visitas_repositorio.dart';
import '../domain/visita.dart';

/// Agenda de visitas técnicas: calendario del mes con puntos en los días
/// que tienen visitas, la lista del día elegido y las próximas visitas.
class AgendaPantalla extends ConsumerStatefulWidget {
  const AgendaPantalla({super.key, this.visitaId});

  /// Visita que se abre al entrar (p. ej. al tocar un recordatorio).
  final String? visitaId;

  @override
  ConsumerState<AgendaPantalla> createState() => _AgendaPantallaState();
}

class _AgendaPantallaState extends ConsumerState<AgendaPantalla> {
  late DateTime _dia = _hoy();
  late DateTime _mes = DateTime(_dia.year, _dia.month);
  bool _visitaAbierta = false;

  static DateTime _hoy() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static final _formatoMes = DateFormat("MMMM 'de' yyyy", 'es_MX');
  static final _formatoDia = DateFormat("EEEE d 'de' MMMM", 'es_MX');

  void _cambiarMes(int delta) =>
      setState(() => _mes = DateTime(_mes.year, _mes.month + delta));

  void _abrirInicial(List<Visita> visitas) {
    if (_visitaAbierta || widget.visitaId == null) return;
    for (final v in visitas) {
      if (v.id == widget.visitaId) {
        _visitaAbierta = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            _dia = DateTime(v.fecha.year, v.fecha.month, v.fecha.day);
            _mes = DateTime(v.fecha.year, v.fecha.month);
          });
          _detalle(v);
        });
        return;
      }
    }
  }

  Future<void> _detalle(Visita v) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _DetalleVisita(visita: v),
      );

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(visitasProvider);
    final visitas = asincrono.value ?? const <Visita>[];
    _abrirInicial(visitas);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final delDia = visitas.where((v) => v.esDelDia(_dia)).toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));
    final ahora = DateTime.now();
    final proximas = visitas
        .where((v) => v.programada && v.fecha.isAfter(ahora) && !v.esDelDia(_dia))
        .take(5)
        .toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          IconButton(
            tooltip: 'Hoy',
            onPressed: () => setState(() {
              _dia = _hoy();
              _mes = DateTime(_dia.year, _dia.month);
            }),
            icon: const Icon(Icons.today_rounded),
          ),
        ],
      ),
      floatingActionButton: BotonFlotante(
        heroTag: 'fab_agenda',
        icono: Icons.event_available_rounded,
        texto: 'Agendar visita',
        onPressed: () => context.push(Rutas.visitaNueva(fecha: _dia)),
      ),
      body: FondoCristal(
        child: SafeArea(
          child: LayoutBuilder(builder: (context, caja) {
            final ancho = caja.maxWidth >= 900;
            final calendario = GlassCard(
              desenfocar: true,
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
              child: _Calendario(
                mes: _mes,
                seleccionado: _dia,
                visitas: visitas,
                titulo: _formatoMes.format(_mes),
                alCambiarMes: _cambiarMes,
                alElegir: (d) => setState(() => _dia = d),
              ),
            );
            final hoy = _hoy();
            final deHoy = visitas.where((v) => v.programada && v.esDelDia(hoy)).length;
            final semana = visitas
                .where((v) => v.programada && !v.fecha.isBefore(hoy) && v.fecha.isBefore(hoy.add(const Duration(days: 7))))
                .length;
            final resumen = EncabezadoHero(
              icono: Icons.event_rounded,
              titulo: 'Agenda de visitas',
              subtitulo: 'Ve a medir con recordatorio una hora antes',
              datos: [
                DatoHero('$deHoy', 'Hoy', icono: Icons.today_rounded),
                DatoHero('$semana', 'Esta semana', icono: Icons.date_range_rounded),
                DatoHero('${visitas.where((v) => v.programada).length}', 'Programadas', icono: Icons.event_note_rounded),
              ],
            );
            final lista = <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Text(_capital(_formatoDia.format(_dia)), style: t.titleMedium),
              ),
              if (asincrono.hasError)
                Text(Fallo.mensajeDe(asincrono.error!), style: TextStyle(color: c.error))
              else if (delDia.isEmpty)
                GlassCard(
                  child: Row(children: [
                    Icon(Icons.event_busy_rounded, color: c.onSurfaceVariant),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Sin visitas este día.')),
                  ]),
                )
              else
                for (var i = 0; i < delDia.length; i++)
                  EntradaEscalonada(
                    indice: i,
                    child: _TarjetaVisita(visita: delDia[i], onTap: () => _detalle(delDia[i])),
                  ),
              if (proximas.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                  child: Text('Próximas visitas', style: t.titleMedium),
                ),
                for (final v in proximas)
                  _TarjetaVisita(visita: v, conFecha: true, onTap: () => _detalle(v)),
              ],
              const SizedBox(height: 88),
            ];
            if (ancho) {
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 420,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [resumen, const SizedBox(height: 12), calendario]),
                  ),
                ),
                Expanded(
                  child: ListView(padding: Espacios.lista(context, const EdgeInsets.all(16)), children: lista),
                ),
              ]);
            }
            return ListView(
              padding: Espacios.lista(context, const EdgeInsets.all(16)),
              children: [resumen, const SizedBox(height: 12), calendario, ...lista],
            );
          }),
        ),
      ),
    );
  }

  static String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _Calendario extends StatelessWidget {
  const _Calendario({
    required this.mes,
    required this.seleccionado,
    required this.visitas,
    required this.titulo,
    required this.alCambiarMes,
    required this.alElegir,
  });

  final DateTime mes;
  final DateTime seleccionado;
  final List<Visita> visitas;
  final String titulo;
  final ValueChanged<int> alCambiarMes;
  final ValueChanged<DateTime> alElegir;

  static const _semana = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    final hoy = DateTime.now();
    final dias = Calendario.diasDelMes(mes.year, mes.month);
    final porDia = <int, int>{};
    for (final v in visitas) {
      if (v.programada && v.fecha.year == mes.year && v.fecha.month == mes.month) {
        porDia[v.fecha.day] = (porDia[v.fecha.day] ?? 0) + 1;
      }
    }
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        IconButton(
          tooltip: 'Mes anterior',
          onPressed: () => alCambiarMes(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              titulo[0].toUpperCase() + titulo.substring(1),
              key: ValueKey(titulo),
              textAlign: TextAlign.center,
              style: t.titleMedium,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Mes siguiente',
          onPressed: () => alCambiarMes(1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ]),
      Row(children: [
        for (final d in _semana)
          Expanded(
            child: Center(
              child: Text(d, style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
            ),
          ),
      ]),
      const SizedBox(height: 4),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1,
        children: [
          for (final d in dias)
            if (d == null)
              const SizedBox.shrink()
            else
              Builder(builder: (context) {
                final sel = Calendario.mismoDia(d, seleccionado);
                final esHoy = Calendario.mismoDia(d, hoy);
                final n = porDia[d.day] ?? 0;
                return Semantics(
                  button: true,
                  selected: sel,
                  label: '${d.day}${n > 0 ? ', $n visitas' : ''}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => alElegir(d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: sel ? LinearGradient(colors: k.encabezado) : null,
                        border: esHoy && !sel ? Border.all(color: c.primary, width: 1.5) : null,
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('${d.day}',
                            style: t.bodyMedium?.copyWith(
                              color: sel ? sobre : null,
                              fontWeight: sel || esHoy ? FontWeight.w700 : null,
                            )),
                        const SizedBox(height: 2),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          for (var i = 0; i < n.clamp(0, 3); i++)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: sel ? sobre : k.accion.last,
                              ),
                            ),
                        ]),
                      ]),
                    ),
                  ),
                );
              }),
        ],
      ),
    ]);
  }
}

class _TarjetaVisita extends StatelessWidget {
  const _TarjetaVisita({required this.visita, required this.onTap, this.conFecha = false});
  final Visita visita;
  final VoidCallback onTap;
  final bool conFecha;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final v = visita;
    final tono = switch (v.estado) {
      EstadoVisita.programada => k.info,
      EstadoVisita.realizada => k.exito,
      EstadoVisita.cancelada => k.neutro,
    };
    final fecha = conFecha ? '${DateFormat('d MMM', 'es_MX').format(v.fecha)} · ' : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        key: Key('visita_${v.id}'),
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(PlanVisitas.hora(v.fecha),
                  style: t.titleSmall?.copyWith(color: tono.contenido)),
              Text('${v.duracionMin} min',
                  style: t.labelSmall?.copyWith(color: tono.contenido)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(v.clienteNombre,
                  style: t.titleSmall?.copyWith(
                      decoration:
                          v.estado == EstadoVisita.cancelada ? TextDecoration.lineThrough : null)),
              Text(
                '$fecha${v.direccion.isEmpty ? 'Sin dirección' : v.direccion}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
              ),
            ]),
          ),
          if (!v.programada)
            Text(v.estado.etiqueta, style: t.labelMedium?.copyWith(color: tono.contenido)),
        ]),
      ),
    );
  }
}

class _DetalleVisita extends ConsumerWidget {
  const _DetalleVisita({required this.visita});
  final Visita visita;

  Future<void> _estado(BuildContext context, WidgetRef ref, EstadoVisita e) async {
    try {
      await ref.read(visitasRepositorioProvider).cambiarEstado(visita, e);
      if (context.mounted) Navigator.pop(context);
    } catch (err) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(err), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = visita;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final fecha = DateFormat("EEEE d 'de' MMMM", 'es_MX').format(v.fecha);
    final tieneTel = v.telefono.length == 10;
    return SafeArea(
      child: SingleChildScrollView(
        padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 0, 20, 20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(v.clienteNombre, style: t.headlineSmall),
          const SizedBox(height: 4),
          Text('$fecha, ${PlanVisitas.hora(v.fecha)} a ${PlanVisitas.hora(v.fin)}',
              style: t.bodyLarge),
          if (v.direccion.isNotEmpty) Text(v.direccion, style: t.bodyMedium),
          if (v.notas.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(v.notas, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
          ],
          const SizedBox(height: 4),
          Text('Estado: ${v.estado.etiqueta}', style: t.labelLarge),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (tieneTel)
              FilledButton.icon(
                onPressed: () => Contacto.whatsApp(v.telefono,
                    mensaje: 'Hola ${v.clienteNombre.split(' ').first}, te confirmo la visita '
                        'de ${negocio.isEmpty ? 'la vidriería' : negocio} el $fecha a las '
                        '${PlanVisitas.hora(v.fecha)} para tomar medidas. ¿Sigue en pie?'),
                icon: const Icon(Icons.chat_rounded),
                label: const Text('Confirmar por WhatsApp'),
              ),
            if (tieneTel)
              OutlinedButton.icon(
                onPressed: () => Contacto.llamar(v.telefono),
                icon: const Icon(Icons.call_rounded),
                label: const Text('Llamar'),
              ),
            if (v.direccion.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => Contacto.mapa(v.direccion),
                icon: const Icon(Icons.map_rounded),
                label: const Text('Cómo llegar'),
              ),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                context.push(Rutas.medirFoto);
              },
              icon: const Icon(Icons.straighten_rounded),
              label: const Text('Medir con foto'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                context.push(Rutas.presupuestoNuevo);
              },
              icon: const Icon(Icons.request_quote_rounded),
              label: const Text('Cotizar'),
            ),
          ]),
          const Divider(height: 28),
          if (v.programada) ...[
            FilledButton.tonalIcon(
              key: const Key('visita_realizada'),
              onPressed: () => _estado(context, ref, EstadoVisita.realizada),
              icon: const Icon(Icons.task_alt_rounded),
              label: const Text('Marcar como realizada'),
            ),
            TextButton.icon(
              onPressed: () => _estado(context, ref, EstadoVisita.cancelada),
              icon: const Icon(Icons.event_busy_rounded),
              label: const Text('Cancelar visita'),
            ),
          ] else
            TextButton.icon(
              onPressed: () => _estado(context, ref, EstadoVisita.programada),
              icon: const Icon(Icons.undo_rounded),
              label: const Text('Volver a programada'),
            ),
          Row(children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.push(Rutas.visitaEditar(v.id));
                },
                icon: const Icon(Icons.edit_rounded),
                label: const Text('Editar'),
              ),
            ),
            Expanded(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: c.error),
                onPressed: () async {
                  final ok = await Avisos.confirmar(context,
                      titulo: 'Eliminar visita',
                      mensaje: 'Se borra la visita con ${v.clienteNombre}.',
                      aceptar: 'Eliminar',
                      destructivo: true);
                  if (!ok || !context.mounted) return;
                  try {
                    await ref.read(visitasRepositorioProvider).eliminar(v);
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Eliminar'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
