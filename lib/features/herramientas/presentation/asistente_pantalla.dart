import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/fachada.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/primary_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../domain/asistente_vidrio.dart';

/// Asistente de recomendación: una pregunta por paso y, al final, la
/// sugerencia con sus razones lista para mandar al cliente.
class AsistentePantalla extends ConsumerStatefulWidget {
  const AsistentePantalla({super.key});

  @override
  ConsumerState<AsistentePantalla> createState() => _AsistentePantallaState();
}

class _AsistentePantallaState extends ConsumerState<AsistentePantalla> {
  int _paso = 0;
  Espacio? _espacio;
  Prioridad? _prioridad;
  Tamano? _tamano;
  bool? _ninos;

  static const _totalPasos = 4;

  Recomendacion? get _resultado => (_espacio == null || _prioridad == null || _tamano == null || _ninos == null)
      ? null
      : AsistenteVidrio.recomendar(
          RespuestasAsistente(espacio: _espacio!, prioridad: _prioridad!, tamano: _tamano!, ninosOTransito: _ninos!),
        );

  void _elegir(VoidCallback asignar) {
    setState(() {
      asignar();
      _paso++;
    });
  }

  void _reiniciar() => setState(() {
    _paso = 0;
    _espacio = null;
    _prioridad = null;
    _tamano = null;
    _ninos = null;
  });

  @override
  Widget build(BuildContext context) {
    final terminado = _paso >= _totalPasos;
    return PopScope(
      // "Atrás" regresa a la pregunta anterior antes de salir.
      canPop: _paso == 0,
      onPopInvokedWithResult: (salio, _) {
        if (!salio && _paso > 0) setState(() => _paso--);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Asistente de vidrio'),
          actions: [
            if (_paso > 0)
              IconButton(
                tooltip: 'Empezar de nuevo',
                onPressed: _reiniciar,
                icon: const Icon(Icons.restart_alt_rounded),
              ),
          ],
        ),
        body: FondoApp(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: HileraVentanas(
                        valor: _paso.clamp(0, _totalPasos) / _totalPasos,
                        ventanas: _totalPasos,
                        alto: 24,
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 320),
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(a),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(key: ValueKey(_paso), child: terminado ? _resultadoVista() : _pregunta()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pregunta() => switch (_paso) {
    0 => _Pregunta(
      titulo: '¿Para qué espacio?',
      opciones: [
        for (final e in Espacio.values) _Opcion(e.etiqueta, null, _iconoEspacio(e), () => _elegir(() => _espacio = e)),
      ],
    ),
    1 => _Pregunta(
      titulo: '¿Qué es lo más importante para el cliente?',
      opciones: [
        for (final p in Prioridad.values)
          _Opcion(p.etiqueta, null, _iconoPrioridad(p), () => _elegir(() => _prioridad = p)),
      ],
    ),
    2 => _Pregunta(
      titulo: '¿De qué tamaño es cada pieza?',
      opciones: [
        for (final t in Tamano.values)
          _Opcion(t.etiqueta, t.detalle, Icons.aspect_ratio_rounded, () => _elegir(() => _tamano = t)),
      ],
    ),
    _ => _Pregunta(
      titulo: '¿Hay niños, mascotas o paso frecuente de personas junto al vidrio?',
      opciones: [
        _Opcion('Sí', null, Icons.child_care_rounded, () => _elegir(() => _ninos = true)),
        _Opcion('No', null, Icons.block_rounded, () => _elegir(() => _ninos = false)),
      ],
    ),
  };

  Widget _resultadoVista() {
    final r = _resultado!;
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final negocio = ref.watch(configuracionActualProvider).nombre;
    return ListView(
      key: const Key('asistente_resultado'),
      padding: Espacios.lista(context, const EdgeInsets.all(20)),
      children: [
        Portada(icono: Icons.window_rounded, pintura: Pintura.nopal, titulo: r.titulo, subtitulo: r.acabado),
        const SizedBox(height: 14),
        Text(
          'Para ${_espacio!.etiqueta.toLowerCase()}, ${_prioridad!.etiqueta.toLowerCase()}, ${_tamano!.etiqueta.toLowerCase()}',
          style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Seccion(
          titulo: 'Por qué',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final razon in r.razones)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: PuntoLuz(estado: LuzVentana.encendida, marco: c.onSurface, tam: 17),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(razon, style: t.bodyLarge)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (r.alternativa != null) ...[
          const SizedBox(height: 18),
          Seccion(
            titulo: 'Otra opción',
            child: Text(r.alternativa!, style: t.bodyLarge),
          ),
        ],
        for (final a in r.advertencias) ...[
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(color: k.advertencia.fondo, borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_rounded, color: k.advertencia.contenido),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(a, style: TextStyle(color: k.advertencia.contenido)),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        PrimaryButton(
          key: const Key('asistente_cotizar'),
          texto: 'Hacer la cotización',
          icono: Icons.arrow_forward_rounded,
          onPressed: () => context.push(Rutas.presupuestoNuevo),
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          texto: 'Enviar recomendación al cliente',
          icono: Icons.share_rounded,
          onPressed: () => SharePlus.instance.share(
            ShareParams(
              text: r.textoParaCliente(negocio: negocio),
              subject: 'Recomendación: ${r.titulo}',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Es una guía de taller. En medidas fuera de lo común, confirma el '
          'grosor con tu proveedor.',
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
        ),
      ],
    );
  }

  static IconData _iconoEspacio(Espacio e) => switch (e) {
    Espacio.ventana => Icons.window_rounded,
    Espacio.bano => Icons.shower_rounded,
    Espacio.puerta => Icons.door_front_door_rounded,
    Espacio.barandal => Icons.fence_rounded,
    Espacio.division => Icons.view_column_rounded,
    Espacio.vitrina => Icons.shelves,
    Espacio.mesa => Icons.table_restaurant_rounded,
    Espacio.espejo => Icons.crop_portrait_rounded,
  };

  static IconData _iconoPrioridad(Prioridad p) => switch (p) {
    Prioridad.privacidad => Icons.visibility_off_rounded,
    Prioridad.seguridad => Icons.shield_rounded,
    Prioridad.estetica => Icons.diamond_rounded,
    Prioridad.sol => Icons.wb_sunny_rounded,
    Prioridad.economico => Icons.savings_rounded,
  };
}

class _Opcion {
  const _Opcion(this.titulo, this.detalle, this.icono, this.onTap);
  final String titulo;
  final String? detalle;
  final IconData icono;
  final VoidCallback onTap;
}

class _Pregunta extends StatelessWidget {
  const _Pregunta({required this.titulo, required this.opciones});
  final String titulo;
  final List<_Opcion> opciones;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 24, 20, 20)),
      children: [
        Text(titulo, style: t.headlineLarge),
        const SizedBox(height: 18),
        for (final o in opciones)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Bloque(
              onTap: o.onTap,
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
              child: Row(
                children: [
                  IconoAzulejo(o.icono, tamano: 52),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.titulo, style: t.titleMedium),
                        if (o.detalle != null) Text(o.detalle!, style: t.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
