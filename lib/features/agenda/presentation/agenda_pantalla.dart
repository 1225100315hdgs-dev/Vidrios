import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../data/visitas_repositorio.dart';
import '../domain/visita.dart';

/// Agenda de visitas técnicas: el mes, con un punto en los días que tienen
/// visita, y debajo la lista del día elegido y las próximas.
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
    final k = Showroom.of(context);
    final delDia = visitas.where((v) => v.esDelDia(_dia)).toList()..sort((a, b) => a.fecha.compareTo(b.fecha));
    final ahora = DateTime.now();
    final proximas = visitas.where((v) => v.programada && v.fecha.isAfter(ahora) && !v.esDelDia(_dia)).take(5).toList();

    final hoy = _hoy();
    final deHoy = visitas.where((v) => v.programada && v.esDelDia(hoy)).length;
    final semana = visitas
        .where((v) => v.programada && !v.fecha.isBefore(hoy) && v.fecha.isBefore(hoy.add(const Duration(days: 7))))
        .length;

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
            icon: const Icon(Iconos.calendario),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: BotonFlotante(
        heroTag: 'fab_agenda',
        icono: Iconos.visitaLista,
        texto: 'Agendar visita',
        onPressed: () => context.push(Rutas.visitaNueva(fecha: _dia)),
      ),
      body: FondoApp(
        child: LayoutBuilder(
          builder: (context, caja) {
            final ancho = caja.maxWidth >= 900;
            final calendario = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Mes(
                  mes: _mes,
                  seleccionado: _dia,
                  visitas: visitas,
                  titulo: _capital(_formatoMes.format(_mes)),
                  alCambiarMes: _cambiarMes,
                  alElegir: (d) => setState(() => _dia = d),
                ),
                const SizedBox(height: AppTheme.hueco),
                HojaDatos([
                  Dato('$deHoy', 'Hoy'),
                  Dato('$semana', 'Esta semana'),
                  Dato('${visitas.where((v) => v.programada).length}', 'Programadas'),
                ]),
              ],
            );
            final lista = <Widget>[
              const SizedBox(height: 26),
              TituloSeccion(_capital(_formatoDia.format(_dia))),
              const SizedBox(height: 10),
              if (asincrono.hasError)
                Nota(Fallo.mensajeDe(asincrono.error!), tono: k.peligro, icono: Iconos.alerta)
              else if (delDia.isEmpty)
                Hoja(
                  child: Row(
                    children: [
                      Icon(Iconos.calendario, size: 20, color: k.tenue),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text('Sin visitas este día.', style: t.bodyMedium?.copyWith(color: k.tenue)),
                      ),
                    ],
                  ),
                )
              else
                HojaFilas(
                  sangria: 88,
                  hijos: [for (final v in delDia) _FilaVisita(visita: v, onTap: () => _detalle(v))],
                ),
              if (proximas.isNotEmpty) ...[
                const SizedBox(height: 26),
                const TituloSeccion('Próximas visitas'),
                const SizedBox(height: 10),
                HojaFilas(
                  sangria: 88,
                  hijos: [for (final v in proximas) _FilaVisita(visita: v, conFecha: true, onTap: () => _detalle(v))],
                ),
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
                      padding: EdgeInsets.fromLTRB(4, 0, 20, Espacios.finalDeLista(context, extra: 96)),
                      children: lista,
                    ),
                  ),
                ],
              );
            }
            return ListView(
              padding: EdgeInsets.fromLTRB(
                AppTheme.margen,
                4,
                AppTheme.margen,
                Espacios.finalDeLista(context, extra: 96),
              ),
              children: [calendario, ...lista],
            );
          },
        ),
      ),
    );
  }

  static String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// El mes en una hoja.
class _Mes extends StatelessWidget {
  const _Mes({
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
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final hoy = DateTime.now();
    final dias = Calendario.diasDelMes(mes.year, mes.month);
    final porDia = <int, int>{};
    for (final v in visitas) {
      if (v.programada && v.fecha.year == mes.year && v.fecha.month == mes.month) {
        porDia[v.fecha.day] = (porDia[v.fecha.day] ?? 0) + 1;
      }
    }
    return Hoja(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(titulo, style: t.titleLarge),
                ),
              ),
              IconButton(
                tooltip: 'Mes anterior',
                onPressed: () => alCambiarMes(-1),
                icon: const Icon(Iconos.izquierda),
              ),
              IconButton(tooltip: 'Mes siguiente', onPressed: () => alCambiarMes(1), icon: const Icon(Iconos.derecha)),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              for (final d in _semana)
                Expanded(
                  child: Center(
                    child: Text(d, style: t.labelMedium?.copyWith(color: k.tenue)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.02,
            children: [
              for (final d in dias)
                if (d == null)
                  const SizedBox.shrink()
                else
                  _Dia(
                    dia: d.day,
                    visitas: porDia[d.day] ?? 0,
                    elegido: Calendario.mismoDia(d, seleccionado),
                    hoy: Calendario.mismoDia(d, hoy),
                    onTap: () => alElegir(d),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Un día: con un punto por visita; el elegido va en círculo lleno y hoy, con
/// la orilla del vidrio.
class _Dia extends StatelessWidget {
  const _Dia({required this.dia, required this.visitas, required this.elegido, required this.hoy, required this.onTap});

  final int dia;
  final int visitas;
  final bool elegido;
  final bool hoy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final con = visitas > 0;
    return Semantics(
      button: true,
      selected: elegido,
      label: '$dia${con ? ', $visitas ${visitas == 1 ? 'visita' : 'visitas'}' : ''}${hoy ? ', hoy' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: elegido ? k.accion : (con ? k.suave : k.hoja.withValues(alpha: 0)),
              border: hoy && !elegido ? Border.all(color: k.vidrio, width: 1.6) : null,
            ),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '$dia',
                    style: t.titleSmall?.copyWith(
                      color: elegido ? k.sobreAccion : k.tinta,
                      fontWeight: con || elegido || hoy ? FontWeight.w600 : FontWeight.w400,
                      height: 1.05,
                    ),
                  ),
                  if (con)
                    Positioned(
                      bottom: 6,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < visitas.clamp(0, 3); i++)
                            Container(
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: elegido ? k.sobreAccion : k.info.canto,
                                shape: BoxShape.circle,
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
      ),
    );
  }
}

/// Visita en la lista: la hora, a quién hay que ir a ver y dónde.
class _FilaVisita extends StatelessWidget {
  const _FilaVisita({required this.visita, required this.onTap, this.conFecha = false});
  final Visita visita;
  final VoidCallback onTap;
  final bool conFecha;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final v = visita;
    final cancelada = v.estado == EstadoVisita.cancelada;
    final color = v.programada ? k.tinta : k.tenue;
    return InkWell(
      key: Key('visita_${v.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(PlanVisitas.hora(v.fecha), style: t.titleSmall?.copyWith(color: color)),
                  ),
                  Text(
                    conFecha ? DateFormat('d MMM', 'es_MX').format(v.fecha) : '${v.duracionMin} min',
                    style: t.bodySmall?.copyWith(color: k.tenue, fontSize: 12.5),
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
                    style: t.titleSmall?.copyWith(
                      fontSize: 15.5,
                      color: color,
                      decoration: cancelada ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    v.direccion.isEmpty ? 'Sin dirección' : v.direccion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(color: k.tenue),
                  ),
                  if (!v.programada)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: EtiquetaEstado(
                        v.estado.etiqueta,
                        color: v.estado == EstadoVisita.realizada ? k.exito.canto : k.neutro.canto,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Icon(Iconos.derecha, size: 18, color: k.tenue),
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
    final k = Showroom.of(context);
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final fecha = DateFormat("EEEE d 'de' MMMM", 'es_MX').format(v.fecha);
    final tieneTel = v.telefono.length == 10;
    void ir(String ruta) {
      Navigator.pop(context);
      context.push(ruta);
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 0, 16, 20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.clienteNombre, style: t.headlineMedium),
                  const SizedBox(height: 4),
                  Text('$fecha, ${PlanVisitas.hora(v.fecha)} a ${PlanVisitas.hora(v.fin)}', style: t.titleSmall),
                  if (v.direccion.isNotEmpty) Text(v.direccion, style: t.bodyMedium?.copyWith(color: k.tenue)),
                  if (v.notas.isNotEmpty) ...[const SizedBox(height: 10), Text(v.notas, style: t.bodyMedium)],
                  if (!v.programada) ...[
                    const SizedBox(height: 10),
                    Text('Estado: ${v.estado.etiqueta}', style: t.titleSmall),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (tieneTel) ...[
              PrimaryButton(
                icono: Iconos.mensaje,
                texto: 'Confirmar por WhatsApp',
                onPressed: () => Avisos.abrir(
                  context,
                  Contacto.whatsApp(
                    v.telefono,
                    mensaje:
                        'Hola ${v.clienteNombre.split(' ').first}, te confirmo la visita '
                        'de ${negocio.isEmpty ? 'la vidriería' : negocio} el $fecha a las '
                        '${PlanVisitas.hora(v.fecha)} para tomar medidas. ¿Sigue en pie?',
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.hueco),
            ],
            PanelAcciones(
              columnas: tieneTel && v.direccion.isNotEmpty ? 4 : 3,
              hijos: [
                if (tieneTel)
                  Accion(
                    icono: Iconos.telefono,
                    texto: 'Llamar',
                    onTap: () => Avisos.abrir(context, Contacto.llamar(v.telefono)),
                  ),
                if (v.direccion.isNotEmpty)
                  Accion(
                    icono: Iconos.mapa,
                    texto: 'Cómo llegar',
                    onTap: () => Avisos.abrir(context, Contacto.mapa(v.direccion)),
                  ),
                Accion(icono: Iconos.regla, texto: 'Medir con foto', onTap: () => ir(Rutas.medirFoto)),
                Accion(icono: Iconos.cotizacion, texto: 'Cotizar', onTap: () => ir(Rutas.presupuestoNuevo)),
              ],
            ),
            const SizedBox(height: 14),
            if (v.programada) ...[
              SecondaryButton(
                key: const Key('visita_realizada'),
                icono: Iconos.terminado,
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
                    icon: const Icon(Iconos.editar),
                    label: const Text('Editar'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: k.peligro.contenido),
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
                    icon: const Icon(Iconos.borrar),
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
