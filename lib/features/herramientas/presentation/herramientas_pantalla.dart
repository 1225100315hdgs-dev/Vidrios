import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/moderno.dart';

/// Herramientas para atender mejor al cliente: simulador, medición con foto,
/// asistente de vidrio, guía de cuidados y mensajes rápidos.
class HerramientasPantalla extends StatelessWidget {
  const HerramientasPantalla({super.key});

  static const _herramientas = <_Herramienta>[
    _Herramienta(
      Icons.auto_awesome_rounded,
      'Vidrín (asistente IA)',
      'Pregúntale qué vidrio conviene, cuánto saldría un trabajo con tus precios '
          'o pídele que redacte un mensaje.',
      Rutas.asistenteIA,
      'herr_ia',
    ),
    _Herramienta(
      Icons.document_scanner_rounded,
      'Leer hoja con IA',
      'Foto a la hoja de medidas del cliente y Vidrín arma la lista para '
          'cotizar.',
      Rutas.leerHojaIA,
      'herr_ia_hoja',
    ),
    _Herramienta(
      Icons.mic_rounded,
      'Cotiza con tu voz',
      'Dicta cliente, medidas y vidrio; Vidrín arma la cotización para '
          'revisarla y mandarla.',
      Rutas.cotizarVoz,
      'herr_voz',
    ),
    _Herramienta(
      Icons.event_rounded,
      'Agenda de visitas',
      'Calendario para ir a medir, con recordatorio una hora antes y '
          'confirmación por WhatsApp.',
      Rutas.agenda,
      'herr_agenda',
    ),
    _Herramienta(
      Icons.local_shipping_rounded,
      'Trabajos en proceso',
      'Cotizado → Aprobado → En corte → En instalación → Terminado, '
          'con aviso al cliente en cada paso.',
      Rutas.trabajos,
      'herr_trabajos',
    ),
    _Herramienta(
      Icons.stars_rounded,
      'Programa de puntos',
      'Tus clientes ganan puntos por compras y recomendaciones y los '
          'canjean por descuento.',
      Rutas.puntos,
      'herr_puntos',
    ),
    _Herramienta(
      Icons.inventory_2_rounded,
      'Inventario',
      'Hojas de vidrio, perfiles y herrajes; aviso de lo que se agota y pedido '
          'al proveedor.',
      Rutas.inventario,
      'herr_inventario',
    ),
    _Herramienta(
      Icons.payments_rounded,
      'Cobros y anticipos',
      'Tu liga de pago y CLABE para pedir el anticipo por WhatsApp y en la '
          'página del cliente.',
      Rutas.cobros,
      'herr_cobros',
    ),
    _Herramienta(
      Icons.auto_awesome_rounded,
      'Simulador visual',
      'Enséñale al cliente cómo se vería su ventana o baño con esmerilado, '
          'polarizado, espejo o templado.',
      Rutas.simulador,
      'herr_simulador',
    ),
    _Herramienta(
      Icons.straighten_rounded,
      'Medir con foto',
      'Medidas aproximadas con el celular y un objeto de referencia; pásalas '
          'directo a una cotización.',
      Rutas.medirFoto,
      'herr_medir',
    ),
    _Herramienta(
      Icons.psychology_alt_rounded,
      'Asistente de vidrio',
      '4 preguntas y te sugiere el vidrio, el grosor y el acabado, con las '
          'razones para el cliente.',
      Rutas.asistente,
      'herr_asistente',
    ),
    _Herramienta(
      Icons.cleaning_services_rounded,
      'Guía de cuidados',
      'Consejos de limpieza y mantenimiento para mandar al entregar el trabajo.',
      Rutas.cuidados,
      'herr_cuidados',
    ),
    _Herramienta(
      Icons.quickreply_rounded,
      'Mensajes rápidos',
      'Plantillas de WhatsApp para pedir medidas, dar seguimiento y avisar '
          'del trabajo.',
      Rutas.mensajes,
      'herr_mensajes',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Herramientas')),
      body: FondoCristal(
        child: SafeArea(
          child: LayoutBuilder(builder: (context, caja) {
            final columnas = caja.maxWidth >= 900 ? 3 : (caja.maxWidth >= 600 ? 2 : 1);
            return CustomScrollView(slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                sliver: SliverToBoxAdapter(
                  child: EncabezadoHero(
                    icono: Icons.handyman_rounded,
                    titulo: '${_herramientas.length} herramientas',
                    subtitulo: 'Atiende al cliente en el momento, sin salir de la app.',
                    datos: const [
                      DatoHero('3', 'con Vidrín (IA)', icono: Icons.auto_awesome_rounded),
                      DatoHero('Gratis', 'sin pasarela', icono: Icons.savings_rounded),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columnas,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 128,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => EntradaEscalonada(
                        indice: i, child: _Tarjeta(_herramientas[i])),
                    childCount: _herramientas.length,
                  ),
                ),
              ),
            ]);
          }),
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

class _Tarjeta extends StatelessWidget {
  const _Tarjeta(this.h);
  final _Herramienta h;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final base = colorVivo(context, h.icono);
    return GlassCard(
      key: Key(h.clave),
      onTap: () => context.push(h.ruta),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [base, Color.lerp(base, Colors.black, 0.25)!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [BoxShadow(color: base.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Icon(h.icono, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(h.titulo, style: t.titleMedium),
            const SizedBox(height: 4),
            Text(h.descripcion,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
          ]),
        ),
        Icon(Icons.chevron_right_rounded, color: c.onSurfaceVariant),
      ]),
    );
  }
}
