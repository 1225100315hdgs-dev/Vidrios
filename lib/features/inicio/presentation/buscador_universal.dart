import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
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
  barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.5),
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

typedef _Accion = ({IconData icono, String titulo, String ruta, List<String> claves, bool soloAdmin});

const List<_Accion> _acciones = [
  (
    icono: Iconos.agregar,
    titulo: 'Nueva cotización',
    ruta: Rutas.presupuestoNuevo,
    claves: ['presupuesto', 'cotizar', 'crear'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.leerHoja,
    titulo: 'Leer hoja de medidas',
    ruta: Rutas.leerHojaIA,
    claves: ['foto', 'medidas', 'ia'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.agenda,
    titulo: 'Agenda de visitas',
    ruta: Rutas.agenda,
    claves: ['visita', 'cita', 'medir'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.camion,
    titulo: 'Trabajos en curso',
    ruta: Rutas.trabajos,
    claves: ['instalacion', 'seguimiento', 'taller'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.pagos,
    titulo: 'Cobros y anticipos',
    ruta: Rutas.cobros,
    claves: ['pago', 'anticipo', 'dinero'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.paquete,
    titulo: 'Inventario',
    ruta: Rutas.inventario,
    claves: ['hojas', 'existencia', 'material'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.ver,
    titulo: 'Simulador de vidrio',
    ruta: Rutas.simulador,
    claves: ['ver', 'probar', 'tono'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.microfono,
    titulo: 'Cotiza con tu voz',
    ruta: Rutas.cotizarVoz,
    claves: ['dictar', 'voz', 'hablar', 'microfono'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.regla,
    titulo: 'Medir con foto',
    ruta: Rutas.medirFoto,
    claves: ['medida', 'camara'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.mensaje,
    titulo: 'Mensajes rápidos',
    ruta: Rutas.mensajes,
    claves: ['whatsapp', 'plantilla', 'texto'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.herramienta,
    titulo: 'Herramientas',
    ruta: Rutas.herramientas,
    claves: ['utilidades'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.galeria,
    titulo: 'Galería de trabajos',
    ruta: Rutas.galeria,
    claves: ['fotos', 'portafolio'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.agregarPersona,
    titulo: 'Nuevo cliente',
    ruta: Rutas.clienteNuevo,
    claves: ['agregar', 'contacto'],
    soloAdmin: false,
  ),
  (
    icono: Iconos.grafica,
    titulo: 'Reportes',
    ruta: Rutas.reportes,
    claves: ['ventas', 'estadisticas', 'csv'],
    soloAdmin: true,
  ),
  (
    icono: Iconos.ajustar,
    titulo: 'Configuración del negocio',
    ruta: Rutas.configuracion,
    claves: ['ajustes', 'precios', 'logo'],
    soloAdmin: true,
  ),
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
              .where((p) => Buscador.coincide([p.folio, p.clienteNombre, p.clienteTelefono, p.descripcion], q))
              .take(5)
              .toList();
    final List<Cliente> encontrados = q.trim().isEmpty
        ? const []
        : clientes.where((cl) => !cl.archivado && Buscador.coincide([cl.nombre, cl.telefono], q)).take(5).toList();
    final pregunta = q.trim().isNotEmpty;
    // Si parece una pregunta, Vidrín va primero; si no, al final.
    final vidrinPrimero = pregunta && Buscador.parecePregunta(q);

    Widget titulo(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
      child: Text(s, style: t.titleSmall?.copyWith(color: c.onSurfaceVariant)),
    );

    final filaVidrin = pregunta
        ? ListTile(
            key: const Key('buscador_preguntar'),
            leading: const VidrinAvatar(tamano: 38, flotar: false),
            title: const Text('Preguntar a Vidrín'),
            subtitle: Text('«${q.trim()}»', maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Icon(Iconos.adelante, color: c.primary),
            onTap: () => _preguntar(q.trim()),
          )
        : null;

    final hayResultados = acciones.isNotEmpty || cotizaciones.isNotEmpty || encontrados.isNotEmpty;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.sizeOf(context).height * 0.78 - MediaQuery.viewInsetsOf(context).bottom * 0.5,
            ),
            child: Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 8, 4),
                    child: TextField(
                      key: const Key('buscador_texto'),
                      controller: _texto,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      textAlignVertical: TextAlignVertical.center,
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
                        hintText: 'Cliente, folio o pregunta',
                        prefixIcon: const Icon(Iconos.buscar),
                        suffixIcon: IconButton(
                          tooltip: 'Cerrar',
                          icon: const Icon(Iconos.cerrar),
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
                              leading: AvatarIniciales(cl.nombre, tamano: 40),
                              title: Text(cl.nombre),
                              subtitle: Text(cl.telefonoFormateado),
                              onTap: () => _ir(Rutas.cliente(cl.id)),
                            ),
                        ],
                        if (cotizaciones.isNotEmpty) ...[
                          titulo(q.trim().isEmpty ? 'Recientes' : 'Cotizaciones'),
                          for (final p in cotizaciones)
                            ListTile(
                              leading: AvatarIniciales(p.clienteNombre, tamano: 40),
                              title: Text(p.clienteNombre, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text('${p.folio}, ${Dinero.formatear(p.totalCentavos)}'),
                              trailing: EstadoChip(p.estadoEfectivo()),
                              onTap: () => _ir(Rutas.presupuesto(p.id)),
                            ),
                        ],
                        if (acciones.isNotEmpty) ...[
                          titulo('Ir a'),
                          for (final a in acciones.take(q.trim().isEmpty ? 8 : 6))
                            ListTile(
                              leading: IconoSuave(a.icono, tamano: 38),
                              title: Text(a.titulo),
                              onTap: () => _ir(a.ruta),
                            ),
                        ],
                        if (!vidrinPrimero) ?filaVidrin,
                        if (!hayResultados && !pregunta)
                          const Padding(padding: EdgeInsets.all(20), child: Text('Sin resultados')),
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
