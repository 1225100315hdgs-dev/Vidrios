import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/pieza.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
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
              IconButton(tooltip: 'Empezar de nuevo', onPressed: _reiniciar, icon: const Icon(Iconos.reintentar)),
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
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                      child: Avance(valor: _paso.clamp(0, _totalPasos) / _totalPasos),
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
        for (final e in Espacio.values)
          _Opcion(e.etiqueta, null, null, () => _elegir(() => _espacio = e), pieza: _piezaEspacio(e)),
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
          _Opcion(t.etiqueta, t.detalle, Iconos.proporcion, () => _elegir(() => _tamano = t)),
      ],
    ),
    _ => _Pregunta(
      titulo: '¿Hay niños, mascotas o paso frecuente de personas junto al vidrio?',
      opciones: [
        _Opcion('Sí', null, Iconos.ninos, () => _elegir(() => _ninos = true)),
        _Opcion('No', null, Iconos.bloquear, () => _elegir(() => _ninos = false)),
      ],
    ),
  };

  Widget _resultadoVista() {
    final r = _resultado!;
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final negocio = ref.watch(configuracionActualProvider).nombre;
    return ListView(
      key: const Key('asistente_resultado'),
      padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 18, 16, 20)),
      children: [
        Encabezado(pieza: _piezaEspacio(_espacio!), titulo: r.titulo, subtitulo: r.acabado),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'Para ${_espacio!.etiqueta.toLowerCase()}, ${_prioridad!.etiqueta.toLowerCase()}, ${_tamano!.etiqueta.toLowerCase()}',
            style: t.bodySmall?.copyWith(color: k.tenue),
          ),
        ),
        const SizedBox(height: 20),
        Seccion(
          titulo: 'Por qué',
          enHoja: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, razon) in r.razones.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 11),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(Iconos.listo, size: 18, color: k.vidrio),
                      ),
                      const SizedBox(width: 11),
                      Expanded(child: Text(razon, style: t.bodyMedium)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (r.alternativa != null) ...[
          const SizedBox(height: 22),
          Seccion(
            titulo: 'Otra opción',
            enHoja: true,
            child: Text(r.alternativa!, style: t.bodyMedium),
          ),
        ],
        for (final a in r.advertencias)
          Nota(a, tono: k.advertencia, icono: Iconos.aviso, margen: const EdgeInsets.only(top: 12)),
        const SizedBox(height: 20),
        PrimaryButton(
          key: const Key('asistente_cotizar'),
          texto: 'Hacer la cotización',
          icono: Iconos.adelante,
          onPressed: () => context.push(Rutas.presupuestoNuevo),
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          texto: 'Enviar recomendación al cliente',
          icono: Iconos.compartir,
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
          style: t.bodySmall?.copyWith(color: k.tenue),
        ),
      ],
    );
  }

  static String _piezaEspacio(Espacio e) => switch (e) {
    Espacio.ventana => 'ventana2_110',
    Espacio.bano => 'cancel_80',
    Espacio.puerta => 'puerta1_48',
    Espacio.barandal => 'barandal_200',
    Espacio.division => 'division_110',
    Espacio.vitrina => 'vitrina_55',
    Espacio.mesa => 'hoja_145',
    Espacio.espejo => 'espejo_75',
  };

  static IconData _iconoPrioridad(Prioridad p) => switch (p) {
    Prioridad.privacidad => Iconos.ocultar,
    Prioridad.seguridad => Iconos.escudo,
    Prioridad.estetica => Iconos.gema,
    Prioridad.sol => Iconos.sol,
    Prioridad.economico => Iconos.ahorro,
  };
}

class _Opcion {
  const _Opcion(this.titulo, this.detalle, this.icono, this.onTap, {this.pieza});
  final String titulo;
  final String? detalle;
  final IconData? icono;
  final VoidCallback onTap;

  /// Pieza de vidrio en 3D, en lugar del ícono.
  final String? pieza;
}

class _Pregunta extends StatelessWidget {
  const _Pregunta({required this.titulo, required this.opciones});
  final String titulo;
  final List<_Opcion> opciones;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final conPiezas = opciones.every((o) => o.pieza != null);
    return ListView(
      padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 22, 16, 20)),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(titulo, style: t.headlineMedium),
        ),
        const SizedBox(height: 16),
        if (conPiezas)
          FilasDe(
            columnas: MediaQuery.sizeOf(context).width >= 600 ? 4 : 2,
            hueco: 12,
            hijos: [
              for (final o in opciones)
                Hoja(
                  onTap: o.onTap,
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
                  child: Column(
                    children: [
                      SizedBox(height: 92, child: PiezaCentrada(o.pieza!, parte: 0.92, luz: k.vidrio)),
                      const SizedBox(height: 12),
                      Text(o.titulo, textAlign: TextAlign.center, style: t.titleSmall),
                    ],
                  ),
                ),
            ],
          )
        else
          HojaFilas(
            hijos: [
              for (final o in opciones) FilaMenu(icono: o.icono!, titulo: o.titulo, detalle: o.detalle, onTap: o.onTap),
            ],
          ),
      ],
    );
  }
}
