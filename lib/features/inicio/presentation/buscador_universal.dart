import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../clientes/domain/cliente.dart';
import '../../ia/data/conversacion_vidrin.dart';
import '../../ia/presentation/burbuja_vidrin.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/estado_chip.dart';
import '../domain/buscador.dart';

/// Abre el buscador universal: una sola caja para encontrar cotizaciones y
/// clientes, saltar a cualquier herramienta o pedirle algo a Vidrín.
Future<void> abrirBuscador(BuildContext context) => showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar buscador',
      barrierColor: Colors.black.withValues(alpha: 0.3),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => const _Buscador(),
      transitionBuilder: (_, anim, _, hijo) {
        final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curva,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -0.06), end: Offset.zero).animate(curva),
            child: hijo,
          ),
        );
      },
    );

/// Pastilla "Buscar o preguntar…" que abre el buscador.
class BarraBuscar extends StatelessWidget {
  const BarraBuscar({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    return Semantics(
      button: true,
      label: 'Buscar o preguntarle a Vidrín',
      child: Material(
        color: k.vidrio,
        shape: StadiumBorder(side: BorderSide(color: k.bordeVidrio, width: 1.2)),
        child: InkWell(
          key: const Key('barra_buscar'),
          customBorder: const StadiumBorder(),
          onTap: () => abrirBuscador(context),
          child: SizedBox(
            height: 50,
            child: Row(children: [
              const SizedBox(width: 16),
              Icon(Icons.search_rounded, color: c.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Busca un cliente, una cotización o pregunta…',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.onSurfaceVariant)),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: VidrinAvatar(tamano: 34, flotar: false),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

typedef _Accion = ({IconData icono, String titulo, String ruta, List<String> claves, bool soloAdmin});

const List<_Accion> _acciones = [
  (icono: Icons.add_circle_rounded, titulo: 'Nueva cotización', ruta: Rutas.presupuestoNuevo,
      claves: ['presupuesto', 'cotizar', 'crear'], soloAdmin: false),
  (icono: Icons.document_scanner_rounded, titulo: 'Leer hoja de medidas', ruta: Rutas.leerHojaIA,
      claves: ['foto', 'medidas', 'ia'], soloAdmin: false),
  (icono: Icons.event_rounded, titulo: 'Agenda de visitas', ruta: Rutas.agenda,
      claves: ['visita', 'cita', 'medir'], soloAdmin: false),
  (icono: Icons.local_shipping_rounded, titulo: 'Trabajos en curso', ruta: Rutas.trabajos,
      claves: ['instalacion', 'seguimiento', 'taller'], soloAdmin: false),
  (icono: Icons.payments_rounded, titulo: 'Cobros y anticipos', ruta: Rutas.cobros,
      claves: ['pago', 'anticipo', 'dinero'], soloAdmin: false),
  (icono: Icons.inventory_2_rounded, titulo: 'Inventario', ruta: Rutas.inventario,
      claves: ['hojas', 'existencia', 'material'], soloAdmin: false),
  (icono: Icons.auto_awesome_rounded, titulo: 'Simulador de vidrio', ruta: Rutas.simulador,
      claves: ['ver', 'probar', 'tono'], soloAdmin: false),
  (icono: Icons.mic_rounded, titulo: 'Cotiza con tu voz', ruta: Rutas.cotizarVoz,
      claves: ['dictar', 'voz', 'hablar', 'microfono'], soloAdmin: false),
  (icono: Icons.straighten_rounded, titulo: 'Medir con foto', ruta: Rutas.medirFoto,
      claves: ['medida', 'camara'], soloAdmin: false),
  (icono: Icons.chat_rounded, titulo: 'Mensajes rápidos', ruta: Rutas.mensajes,
      claves: ['whatsapp', 'plantilla', 'texto'], soloAdmin: false),
  (icono: Icons.handyman_rounded, titulo: 'Herramientas', ruta: Rutas.herramientas,
      claves: ['utilidades'], soloAdmin: false),
  (icono: Icons.photo_library_rounded, titulo: 'Galería de trabajos', ruta: Rutas.galeria,
      claves: ['fotos', 'portafolio'], soloAdmin: false),
  (icono: Icons.person_add_alt_1_rounded, titulo: 'Nuevo cliente', ruta: Rutas.clienteNuevo,
      claves: ['agregar', 'contacto'], soloAdmin: false),
  (icono: Icons.bar_chart_rounded, titulo: 'Reportes', ruta: Rutas.reportes,
      claves: ['ventas', 'estadisticas', 'csv'], soloAdmin: true),
  (icono: Icons.tune_rounded, titulo: 'Configuración del negocio', ruta: Rutas.configuracion,
      claves: ['ajustes', 'precios', 'logo'], soloAdmin: true),
];

class _Buscador extends ConsumerStatefulWidget {
  const _Buscador();

  @override
  ConsumerState<_Buscador> createState() => _BuscadorState();
}

class _BuscadorState extends ConsumerState<_Buscador> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _ir(String ruta) {
    Navigator.pop(context);
    context.push(ruta);
  }

  Future<void> _preguntar(String q) async {
    final conversacion = ref.read(conversacionVidrinProvider.notifier);
    final nav = Navigator.of(context);
    final ctx = nav.context;
    nav.pop();
    conversacion.enviar(q);
    await abrirVentanaVidrin(ctx);
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final k = CristalTheme.of(context);
    final q = _texto.text;
    final admin = ref.watch(sesionActualProvider).esAdmin;
    final presupuestos = ref.watch(presupuestosProvider).value ?? const [];
    final clientes = ref.watch(clientesProvider).value ?? const [];

    final acciones = [
      for (final a in _acciones)
        if ((admin || !a.soloAdmin) && Buscador.coincide([a.titulo, ...a.claves], q)) a,
    ];
    final List<Presupuesto> cotizaciones = q.trim().isEmpty
        ? presupuestos.take(3).toList()
        : presupuestos
            .where((p) => Buscador.coincide(
                [p.folio, p.clienteNombre, p.clienteTelefono, p.descripcion], q))
            .take(5)
            .toList();
    final List<Cliente> encontrados = q.trim().isEmpty
        ? const []
        : clientes
            .where((cl) => !cl.archivado && Buscador.coincide([cl.nombre, cl.telefono], q))
            .take(5)
            .toList();
    final pregunta = q.trim().isNotEmpty;
    // Si parece una pregunta, Vidrín va primero; si no, al final.
    final vidrinPrimero = pregunta && Buscador.parecePregunta(q);

    Widget titulo(String s) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(s, style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
        );

    final filaVidrin = pregunta
        ? ListTile(
            key: const Key('buscador_preguntar'),
            leading: const VidrinAvatar(tamano: 38, flotar: false),
            title: const Text('Preguntar a Vidrín'),
            subtitle: Text('«${q.trim()}»', maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Icon(Icons.arrow_forward_rounded, color: c.primary),
            onTap: () => _preguntar(q.trim()),
          )
        : null;

    final hayResultados =
        acciones.isNotEmpty || cotizaciones.isNotEmpty || encontrados.isNotEmpty;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.sizeOf(context).height * 0.78 -
                  MediaQuery.viewInsetsOf(context).bottom * 0.5,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: k.desenfoque, sigmaY: k.desenfoque),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: k.bordeVidrio, width: 1.2),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 8, 4),
                        child: TextField(
                          key: const Key('buscador_texto'),
                          controller: _texto,
                          autofocus: true,
                          textInputAction: TextInputAction.search,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (v) {
                            if (v.trim().isEmpty) return;
                            if (vidrinPrimero || !hayResultados) {
                              _preguntar(v.trim());
                            } else if (cotizaciones.isNotEmpty && q.trim().isNotEmpty) {
                              _ir(Rutas.presupuesto(cotizaciones.first.id));
                            } else if (acciones.isNotEmpty) {
                              _ir(acciones.first.ruta);
                            }
                          },
                          decoration: InputDecoration(
                            hintText: 'Cliente, folio, herramienta o pregunta…',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: IconButton(
                              tooltip: 'Cerrar',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                        ),
                      ),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 10),
                          children: [
                            if (vidrinPrimero) ?filaVidrin,
                            if (encontrados.isNotEmpty) ...[
                              titulo('Clientes'),
                              for (final cl in encontrados)
                                ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: c.primaryContainer,
                                    child: Text(
                                        cl.nombre.isEmpty ? '#' : cl.nombre.characters.first.toUpperCase(),
                                        style: TextStyle(color: c.onPrimaryContainer)),
                                  ),
                                  title: Text(cl.nombre),
                                  subtitle: Text(cl.telefonoFormateado),
                                  onTap: () => _ir(Rutas.cliente(cl.id)),
                                ),
                            ],
                            if (cotizaciones.isNotEmpty) ...[
                              titulo(q.trim().isEmpty ? 'Recientes' : 'Cotizaciones'),
                              for (final p in cotizaciones)
                                ListTile(
                                  leading: const IconoTintado(Icons.request_quote_rounded),
                                  title: Text('${p.folio} · ${p.clienteNombre}',
                                      maxLines: 1, overflow: TextOverflow.ellipsis),
                                  subtitle: Text(
                                      '${Fechas.corta(p.fecha)} · ${Dinero.formatear(p.totalCentavos)}'),
                                  trailing: EstadoChip(p.estadoEfectivo()),
                                  onTap: () => _ir(Rutas.presupuesto(p.id)),
                                ),
                            ],
                            if (acciones.isNotEmpty) ...[
                              titulo('Ir a'),
                              for (final a in acciones.take(q.trim().isEmpty ? 8 : 6))
                                ListTile(
                                  leading: Icon(a.icono),
                                  title: Text(a.titulo),
                                  onTap: () => _ir(a.ruta),
                                ),
                            ],
                            if (!vidrinPrimero) ?filaVidrin,
                            if (!hayResultados && !pregunta)
                              const Padding(
                                padding: EdgeInsets.all(20),
                                child: Text('Sin resultados'),
                              ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
