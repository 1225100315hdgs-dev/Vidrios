import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
import '../../ia/presentation/vidrin_avatar.dart';

/// Herramientas para atender mejor al cliente, agrupadas por para qué sirven:
/// cotizar, vender más y el día a día. Vidrín va primero.
class HerramientasPantalla extends StatelessWidget {
  const HerramientasPantalla({super.key});

  static const _vidrin = _Herramienta(
    Iconos.ia,
    'Pregúntale a Vidrín',
    'Qué vidrio conviene, cuánto saldría un trabajo o que te redacte un mensaje.',
    Rutas.asistenteIA,
    'herr_ia',
  );

  static const _grupos = <(String, List<_Herramienta>)>[
    (
      'Para cotizar',
      [
        _Herramienta(
          Iconos.leerHoja,
          'Leer hoja con IA',
          'Foto a la hoja de medidas y Vidrín arma la cotización.',
          Rutas.leerHojaIA,
          'herr_ia_hoja',
        ),
        _Herramienta(
          Iconos.microfono,
          'Cotiza con tu voz',
          'Dicta cliente, medidas y vidrio; Vidrín la arma.',
          Rutas.cotizarVoz,
          'herr_voz',
        ),
        _Herramienta(
          Iconos.regla,
          'Medir con foto',
          'Medidas aproximadas con el celular y un objeto de referencia.',
          Rutas.medirFoto,
          'herr_medir',
        ),
        _Herramienta(
          Iconos.ideas,
          'Asistente de vidrio',
          '4 preguntas y te sugiere vidrio, grosor y acabado.',
          Rutas.asistente,
          'herr_asistente',
        ),
      ],
    ),
    (
      'Para vender más',
      [
        _Herramienta(
          Iconos.ver,
          'Simulador visual',
          'Cómo se vería esmerilado, polarizado, espejo o templado.',
          Rutas.simulador,
          'herr_simulador',
        ),
        _Herramienta(
          Iconos.mensajesRapidos,
          'Mensajes rápidos',
          'Plantillas de WhatsApp para pedir medidas y dar seguimiento.',
          Rutas.mensajes,
          'herr_mensajes',
        ),
        _Herramienta(
          Iconos.limpieza,
          'Guía de cuidados',
          'Consejos de limpieza para mandar al entregar.',
          Rutas.cuidados,
          'herr_cuidados',
        ),
        _Herramienta(
          Iconos.estrella,
          'Programa de puntos',
          'Tus clientes juntan puntos y los canjean por descuento.',
          Rutas.puntos,
          'herr_puntos',
        ),
      ],
    ),
    (
      'El día a día',
      [
        _Herramienta(
          Iconos.agenda,
          'Agenda de visitas',
          'Tus visitas para medir, con recordatorio una hora antes.',
          Rutas.agenda,
          'herr_agenda',
        ),
        _Herramienta(
          Iconos.camion,
          'Trabajos en proceso',
          'De aprobado a terminado, con aviso al cliente en cada paso.',
          Rutas.trabajos,
          'herr_trabajos',
        ),
        _Herramienta(
          Iconos.paquete,
          'Inventario',
          'Vidrio, perfiles y herrajes, con aviso de lo que se agota.',
          Rutas.inventario,
          'herr_inventario',
        ),
        _Herramienta(
          Iconos.pagos,
          'Cobros y anticipos',
          'Tu liga de pago y tu CLABE para pedir el anticipo.',
          Rutas.cobros,
          'herr_cobros',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Herramientas')),
      body: FondoApp(
        child: LayoutBuilder(
          builder: (context, caja) {
            final columnas = caja.maxWidth >= 900 ? 2 : 1;
            final grupos = [
              for (final (titulo, lista) in _grupos)
                Seccion(
                  titulo: titulo,
                  child: HojaFilas(
                    hijos: [
                      for (final h in lista)
                        FilaMenu(
                          key: Key(h.clave),
                          icono: h.icono,
                          titulo: h.titulo,
                          detalle: h.descripcion,
                          onTap: () => context.push(h.ruta),
                        ),
                    ],
                  ),
                ),
            ];
            return SingleChildScrollView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: columnas == 1 ? 640 : 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _TarjetaVidrin(_vidrin),
                      const SizedBox(height: 26),
                      if (columnas == 1)
                        for (final g in grupos) Padding(padding: const EdgeInsets.only(bottom: 26), child: g)
                      else
                        FilasDe(columnas: 2, hueco: 20, hijos: grupos),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Herramienta {
  const _Herramienta(this.icono, this.titulo, this.descripcion, this.ruta, this.clave);
  final IconData icono;
  final String titulo;
  final String descripcion;
  final String ruta;
  final String clave;
}

/// Vidrín, a todo lo ancho.
class _TarjetaVidrin extends StatelessWidget {
  const _TarjetaVidrin(this.h);
  final _Herramienta h;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Hoja(
      key: Key(h.clave),
      canto: k.vidrio,
      avance: 1,
      onTap: () => context.push(h.ruta),
      padding: const EdgeInsets.fromLTRB(16, 16, 18, 20),
      child: Row(
        children: [
          const VidrinAvatar(tamano: 68),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.titulo, style: t.titleLarge),
                const SizedBox(height: 2),
                Text(h.descripcion, style: t.bodySmall?.copyWith(color: k.tenue)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
