import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/azulejos.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../ia/presentation/vidrin_avatar.dart';

/// Herramientas para atender mejor al cliente: simulador, medición con foto,
/// asistente de vidrio, guía de cuidados y mensajes rápidos.
class HerramientasPantalla extends StatelessWidget {
  const HerramientasPantalla({super.key});

  static const _herramientas = <_Herramienta>[
    _Herramienta(
      Icons.auto_awesome_rounded,
      'Pregúntale a Vidrín',
      'Qué vidrio conviene, cuánto saldría un trabajo o que te redacte un mensaje.',
      Rutas.asistenteIA,
      'herr_ia',
    ),
    _Herramienta(
      Icons.document_scanner_rounded,
      'Leer hoja con IA',
      'Foto a la hoja de medidas y Vidrín arma la cotización.',
      Rutas.leerHojaIA,
      'herr_ia_hoja',
    ),
    _Herramienta(
      Icons.mic_rounded,
      'Cotiza con tu voz',
      'Dicta cliente, medidas y vidrio; Vidrín la arma.',
      Rutas.cotizarVoz,
      'herr_voz',
    ),
    _Herramienta(
      Icons.event_rounded,
      'Agenda de visitas',
      'Tus visitas para medir, con recordatorio una hora antes.',
      Rutas.agenda,
      'herr_agenda',
    ),
    _Herramienta(
      Icons.local_shipping_rounded,
      'Trabajos en proceso',
      'De aprobado a terminado, con aviso al cliente en cada paso.',
      Rutas.trabajos,
      'herr_trabajos',
    ),
    _Herramienta(
      Icons.stars_rounded,
      'Programa de puntos',
      'Tus clientes juntan puntos y los canjean por descuento.',
      Rutas.puntos,
      'herr_puntos',
    ),
    _Herramienta(
      Icons.inventory_2_rounded,
      'Inventario',
      'Vidrio, perfiles y herrajes, con aviso de lo que se agota.',
      Rutas.inventario,
      'herr_inventario',
    ),
    _Herramienta(
      Icons.payments_rounded,
      'Cobros y anticipos',
      'Tu liga de pago y tu CLABE para pedir el anticipo.',
      Rutas.cobros,
      'herr_cobros',
    ),
    _Herramienta(
      Icons.auto_awesome_rounded,
      'Simulador visual',
      'Cómo se vería esmerilado, polarizado, espejo o templado.',
      Rutas.simulador,
      'herr_simulador',
    ),
    _Herramienta(
      Icons.straighten_rounded,
      'Medir con foto',
      'Medidas aproximadas con el celular y un objeto de referencia.',
      Rutas.medirFoto,
      'herr_medir',
    ),
    _Herramienta(
      Icons.psychology_alt_rounded,
      'Asistente de vidrio',
      '4 preguntas y te sugiere vidrio, grosor y acabado.',
      Rutas.asistente,
      'herr_asistente',
    ),
    _Herramienta(
      Icons.cleaning_services_rounded,
      'Guía de cuidados',
      'Consejos de limpieza para mandar al entregar.',
      Rutas.cuidados,
      'herr_cuidados',
    ),
    _Herramienta(
      Icons.quickreply_rounded,
      'Mensajes rápidos',
      'Plantillas de WhatsApp para pedir medidas y dar seguimiento.',
      Rutas.mensajes,
      'herr_mensajes',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // La primera (Vidrín) va a todo lo ancho; las demás, en azulejos.
    final primera = _herramientas.first;
    final resto = _herramientas.skip(1).toList();
    const pinturas = Pintura.calle;
    return Scaffold(
      appBar: AppBar(title: const Text('Herramientas')),
      body: FondoApp(
        child: LayoutBuilder(
          builder: (context, caja) {
            final columnas = caja.maxWidth >= 900 ? 4 : (caja.maxWidth >= 600 ? 3 : 2);
            return ListView(
              padding: Espacios.lista(context, EdgeInsets.zero),
              children: [
                _AzulejoVidrin(primera),
                PanelAzulejos(
                  columnas: columnas,
                  proporcion: 0.98,
                  altoMinimo: 190,
                  hijos: [
                    for (final (i, h) in resto.indexed)
                      Azulejo(
                        key: Key(h.clave),
                        grande: true,
                        lineasDetalle: 3,
                        icono: h.icono,
                        texto: h.titulo,
                        detalle: h.descripcion,
                        pintura: pinturas[i % pinturas.length],
                        onTap: () => context.push(h.ruta),
                      ),
                  ],
                ),
              ],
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
class _AzulejoVidrin extends StatelessWidget {
  const _AzulejoVidrin(this.h);
  final _Herramienta h;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final b = Theme.of(context).brightness;
    final muro = Pintura.jacaranda.muro(b), tinta = Pintura.jacaranda.tinta(b);
    return Material(
      color: muro,
      child: InkWell(
        key: Key(h.clave),
        onTap: () => context.push(h.ruta),
        child: CustomPaint(
          painter: PintorAzulejo(Color.lerp(muro, Pintura.jacaranda.zoclo(b), 0.24)!, radio: 0.34),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
            child: Row(
              children: [
                VidrinAvatar(tamano: 92, marco: tinta),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.titulo, style: t.headlineMedium?.copyWith(color: tinta)),
                      const SizedBox(height: 6),
                      Text(h.descripcion, style: t.bodyMedium?.copyWith(color: tinta)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
