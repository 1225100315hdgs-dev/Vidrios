import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/widgets/azulejos.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fachada.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../data/visitas_repositorio.dart';
import '../domain/visita.dart';

/// Agenda de visitas técnicas. El mes es una fachada: cada día es una ventana
/// y las que tienen visita están encendidas. Debajo, la lista del día elegido
/// y las próximas visitas.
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

  void _cambiarMes(int delta) => setState(() => _mes = DateTime(_mes.year, _mes.month + delta));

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
    final delDia = visitas.where((v) => v.esDelDia(_dia)).toList()..sort((a, b) => a.fecha.compareTo(b.fecha));
    final ahora = DateTime.now();
    final proximas = visitas.where((v) => v.programada && v.fecha.isAfter(ahora) && !v.esDelDia(_dia)).take(5).toList();

    final hoy = _hoy();
    final deHoy = visitas.where((v) => v.programada && v.esDelDia(hoy)).length;
    final semana = visitas
        .where((v) => v.programada && !v.fecha.isBefore(hoy) && v.fecha.isBefore(hoy.add(const Duration(days: 7))))
        .length;
    // Cada mes tiene su pintura.
    final pintura = Pintura.calle[_mes.month % Pintura.calle.length];

    return Scaffold(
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
      body: FondoApp(
        child: LayoutBuilder(
          builder: (context, caja) {
            final ancho = caja.maxWidth >= 900;
            final calendario = _FachadaMes(
              pintura: pintura,
              mes: _mes,
              seleccionado: _dia,
              visitas: visitas,
              titulo: _capital(_formatoMes.format(_mes)),
              alCambiarMes: _cambiarMes,
              alElegir: (d) => setState(() => _dia = d),
              datos: [
                ('$deHoy', 'Hoy'),
                ('$semana', 'Esta semana'),
                ('${visitas.where((v) => v.programada).length}', 'Programadas'),
              ],
            );
            final lista = <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 8),
                child: Text(_capital(_formatoDia.format(_dia)), style: t.headlineMedium),
              ),
              if (asincrono.hasError)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(Fallo.mensajeDe(asincrono.error!), style: TextStyle(color: c.error)),
                )
              else if (delDia.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text('Sin visitas este día.', style: t.bodyLarge?.copyWith(color: c.onSurfaceVariant)),
                )
              else
                for (final v in delDia) _FilaVisita(visita: v, onTap: () => _detalle(v)),
              if (proximas.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 8),
                  child: Text('Próximas visitas', style: t.headlineMedium),
                ),
                for (final v in proximas) _FilaVisita(visita: v, conFecha: true, onTap: () => _detalle(v)),
              ],
            ];
            if (ancho) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 440,
                    child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: calendario),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 96)),
                      children: lista,
                    ),
                  ),
                ],
              );
            }
            return ListView(
              padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 96)),
              children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: calendario),
                ...lista,
              ],
            );
          },
        ),
      ),
    );
  }

  static String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// El mes pintado como fachada: siete ventanas por piso.
class _FachadaMes extends StatelessWidget {
  const _FachadaMes({
    required this.pintura,
    required this.mes,
    required this.seleccionado,
    required this.visitas,
    required this.titulo,
    required this.alCambiarMes,
    required this.alElegir,
    required this.datos,
  });

  final Pintura pintura;
  final DateTime mes;
  final DateTime seleccionado;
  final List<Visita> visitas;
  final String titulo;
  final ValueChanged<int> alCambiarMes;
  final ValueChanged<DateTime> alElegir;
  final List<(String, String)> datos;

  static const _semana = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final tinta = pintura.tinta(b);
    final hoy = DateTime.now();
    final dias = Calendario.diasDelMes(mes.year, mes.month);
    final porDia = <int, int>{};
    for (final v in visitas) {
      if (v.programada && v.fecha.year == mes.year && v.fecha.month == mes.month) {
        porDia[v.fecha.day] = (porDia[v.fecha.day] ?? 0) + 1;
      }
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            color: pintura.muro(b),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(titulo, style: t.headlineLarge?.copyWith(color: tinta)),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mes anterior',
                      onPressed: () => alCambiarMes(-1),
                      icon: Icon(Icons.chevron_left_rounded, color: tinta),
                    ),
                    IconButton(
                      tooltip: 'Mes siguiente',
                      onPressed: () => alCambiarMes(1),
                      icon: Icon(Icons.chevron_right_rounded, color: tinta),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (final d in _semana)
                      Expanded(
                        child: Center(
                          child: Text(d, style: t.labelLarge?.copyWith(color: tinta)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 0.95,
                  children: [
                    for (final d in dias)
                      if (d == null)
                        const SizedBox.shrink()
                      else
                        _VentanaDia(
                          dia: d.day,
                          pintura: pintura,
                          visitas: porDia[d.day] ?? 0,
                          elegido: Calendario.mismoDia(d, seleccionado),
                          hoy: Calendario.mismoDia(d, hoy),
                          onTap: () => alElegir(d),
                        ),
                  ],
                ),
              ],
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            color: pintura.zoclo(b),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              children: [
                for (final (valor, etiqueta) in datos)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(valor, style: t.headlineMedium?.copyWith(color: pintura.tintaZoclo(b))),
                        Text(etiqueta, style: t.bodySmall?.copyWith(color: pintura.tintaZoclo(b))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Un día: ventana apagada, o encendida si hay visita. El marco de tinta es
/// el día elegido; la repisa marca hoy.
class _VentanaDia extends StatelessWidget {
  const _VentanaDia({
    required this.dia,
    required this.pintura,
    required this.visitas,
    required this.elegido,
    required this.hoy,
    required this.onTap,
  });

  final int dia;
  final Pintura pintura;
  final int visitas;
  final bool elegido;
  final bool hoy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final con = visitas > 0;
    final fondo = con ? AppPalette.luz : pintura.zoclo(b);
    final tinta = con ? AppPalette.tinta : pintura.tintaZoclo(b);
    final marco = pintura.tinta(b);
    return Semantics(
      button: true,
      selected: elegido,
      label: '$dia${con ? ', $visitas ${visitas == 1 ? 'visita' : 'visitas'}' : ''}${hoy ? ', hoy' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(3, 3, 3, 3),
          child: Column(
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fondo,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: elegido ? marco : fondo, width: 3),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$dia', style: t.titleMedium?.copyWith(color: tinta, height: 1.05)),
                      if (visitas > 1)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < visitas.clamp(0, 4); i++)
                              Container(
                                width: 4,
                                height: 4,
                                margin: const EdgeInsets.fromLTRB(1.5, 1, 1.5, 0),
                                color: tinta,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: hoy ? marco : marco.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visita en la lista: la hora en letra de barda y a quién hay que ir a ver.
class _FilaVisita extends StatelessWidget {
  const _FilaVisita({required this.visita, required this.onTap, this.conFecha = false});
  final Visita visita;
  final VoidCallback onTap;
  final bool conFecha;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final v = visita;
    final cancelada = v.estado == EstadoVisita.cancelada;
    final apagado = v.programada ? c.onSurface : c.onSurfaceVariant;
    return InkWell(
      key: Key('visita_${v.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 88,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(PlanVisitas.hora(v.fecha), style: t.headlineSmall?.copyWith(color: apagado)),
                  ),
                  Text(
                    conFecha ? DateFormat('d MMM', 'es_MX').format(v.fecha) : '${v.duracionMin} min',
                    style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.clienteNombre,
                    style: t.titleMedium?.copyWith(
                      color: apagado,
                      decoration: cancelada ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    v.direccion.isEmpty ? 'Sin dirección' : v.direccion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                  ),
                  if (!v.programada) Text(v.estado.etiqueta, style: t.labelLarge?.copyWith(color: c.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: PuntoLuz(
                estado: switch (v.estado) {
                  EstadoVisita.programada => LuzVentana.media,
                  EstadoVisita.realizada => LuzVentana.encendida,
                  EstadoVisita.cancelada => LuzVentana.cerrada,
                },
                marco: c.onSurface,
                tam: 22,
              ),
            ),
          ],
        ),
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
    void ir(String ruta) {
      Navigator.pop(context);
      context.push(ruta);
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: Espacios.lista(context, const EdgeInsets.fromLTRB(22, 0, 22, 20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(v.clienteNombre, style: t.displaySmall),
            const SizedBox(height: 6),
            Text('$fecha, ${PlanVisitas.hora(v.fecha)} a ${PlanVisitas.hora(v.fin)}', style: t.titleSmall),
            if (v.direccion.isNotEmpty) Text(v.direccion, style: t.bodyLarge),
            if (v.notas.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(v.notas, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
            ],
            if (!v.programada) ...[
              const SizedBox(height: 10),
              Text('Estado: ${v.estado.etiqueta}', style: t.titleSmall),
            ],
            const SizedBox(height: 18),
            if (tieneTel) ...[
              PrimaryButton(
                icono: Icons.chat_rounded,
                texto: 'Confirmar por WhatsApp',
                onPressed: () => Contacto.whatsApp(
                  v.telefono,
                  mensaje:
                      'Hola ${v.clienteNombre.split(' ').first}, te confirmo la visita '
                      'de ${negocio.isEmpty ? 'la vidriería' : negocio} el $fecha a las '
                      '${PlanVisitas.hora(v.fecha)} para tomar medidas. ¿Sigue en pie?',
                ),
              ),
              const SizedBox(height: 14),
            ],
            PanelAzulejos(
              radio: 26,
              columnas: 4,
              hijos: [
                if (tieneTel)
                  Azulejo(
                    icono: Icons.call_rounded,
                    texto: 'Llamar',
                    pintura: Pintura.nopal,
                    onTap: () => Contacto.llamar(v.telefono),
                  ),
                if (v.direccion.isNotEmpty)
                  Azulejo(
                    icono: Icons.map_rounded,
                    texto: 'Cómo llegar',
                    pintura: Pintura.anil,
                    onTap: () => Contacto.mapa(v.direccion),
                  ),
                Azulejo(
                  icono: Icons.straighten_rounded,
                  texto: 'Medir con foto',
                  pintura: Pintura.bugambilia,
                  onTap: () => ir(Rutas.medirFoto),
                ),
                Azulejo(
                  icono: Icons.request_quote_rounded,
                  texto: 'Cotizar',
                  pintura: Pintura.cempasuchil,
                  onTap: () => ir(Rutas.presupuestoNuevo),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (v.programada) ...[
              SecondaryButton(
                key: const Key('visita_realizada'),
                icono: Icons.task_alt_rounded,
                texto: 'Marcar como realizada',
                onPressed: () => _estado(context, ref, EstadoVisita.realizada),
              ),
              TextButton(
                onPressed: () => _estado(context, ref, EstadoVisita.cancelada),
                child: const Text('Cancelar visita'),
              ),
            ] else
              TextButton(
                onPressed: () => _estado(context, ref, EstadoVisita.programada),
                child: const Text('Volver a programada'),
              ),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => ir(Rutas.visitaEditar(v.id)),
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Editar'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: c.error),
                    onPressed: () async {
                      final ok = await Avisos.confirmar(
                        context,
                        titulo: 'Eliminar visita',
                        mensaje: 'Se borra la visita con ${v.clienteNombre}.',
                        aceptar: 'Eliminar',
                        destructivo: true,
                      );
                      if (!ok || !context.mounted) return;
                      try {
                        await ref.read(visitasRepositorioProvider).eliminar(v);
                        if (context.mounted) Navigator.pop(context);
                      } catch (e) {
                        if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                      }
                    },
                    icon: const Icon(Icons.delete_rounded),
                    label: const Text('Eliminar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
