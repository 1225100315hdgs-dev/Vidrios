import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/selector.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/demo/modo_demo.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/notificaciones/ajustes_notificaciones.dart';
import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../ia/data/conversacion_vidrin.dart';
import '../../ia/presentation/burbuja_vidrin.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/azulejos.dart';
import '../../../core/widgets/fachada.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../auth/data/auth_repositorio.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../configuracion/domain/configuracion_negocio.dart';
import 'apariencia.dart';

/// Ajustes: perfil, tema, datos del negocio y logotipo, moneda, IVA,
/// reglas de cobro, notificaciones, galería, usuarios y cuenta.
class MasPantalla extends ConsumerWidget {
  const MasPantalla({super.key});

  Future<void> _guardar(
    BuildContext context,
    WidgetRef ref,
    ConfiguracionNegocio actual,
    ConfiguracionNegocio nueva,
  ) async {
    try {
      await ref.read(configuracionRepositorioProvider).guardar(actual, nueva);
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sesionActualProvider);
    final config = ref.watch(configuracionActualProvider);
    final c = Theme.of(context).colorScheme;

    Widget opcion(IconData icono, String titulo, String sub, VoidCallback onTap) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconoAzulejo(icono),
      title: Text(titulo),
      subtitle: Text(sub),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 78,
        title: const TituloPestana('Ajustes'),
        actions: const [ThemeToggleButton(), SizedBox(width: 10)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, Espacios.finalDeLista(context, extra: 24)),
        children: [
          _TarjetaPerfil(
            nombre: s.nombre ?? s.correo ?? '',
            correo: s.correo ?? '',
            detalle: '${s.rol?.etiqueta ?? ''} de ${config.nombre}',
            onTap: () => context.push(Rutas.cuenta),
          ),
          const SizedBox(height: 32),
          const Seccion(titulo: 'Apariencia', icono: Icons.palette_rounded, child: SeccionApariencia()),
          const SizedBox(height: 26),
          // Panel de azulejos: todo lo que no está en la barra de abajo.
          LayoutBuilder(
            builder: (context, caja) {
              final azulejos = [
                Azulejo(
                  key: const Key('mas_herramientas'),
                  grande: true,
                  icono: Icons.handyman_rounded,
                  texto: 'Herramientas',
                  detalle: 'Simulador, medir, mensajes',
                  pintura: Pintura.anil,
                  onTap: () => context.push(Rutas.herramientas),
                ),
                Azulejo(
                  grande: true,
                  icono: Icons.emoji_events_rounded,
                  texto: 'Metas y premios',
                  detalle: 'Logros, pinturas y trofeos',
                  pintura: Pintura.cempasuchil,
                  onTap: () => context.push(Rutas.metas),
                ),
                if (s.esAdmin)
                  Azulejo(
                    grande: true,
                    icono: Icons.account_balance_wallet_rounded,
                    texto: 'Cobros',
                    detalle: 'Anticipos y pagos',
                    pintura: Pintura.agua,
                    onTap: () => context.push(Rutas.cobros),
                  ),
                Azulejo(
                  grande: true,
                  icono: Icons.photo_library_rounded,
                  texto: 'Galería',
                  detalle: 'Antes y después',
                  pintura: Pintura.bugambilia,
                  onTap: () => context.push(Rutas.galeria),
                ),
                if (s.esAdmin)
                  Azulejo(
                    grande: true,
                    icono: Icons.insights_rounded,
                    texto: 'Reportes',
                    detalle: 'Ventas y CSV',
                    pintura: Pintura.jacaranda,
                    onTap: () => context.push(Rutas.reportes),
                  ),
                if (s.esAdmin)
                  Azulejo(
                    grande: true,
                    icono: Icons.group_rounded,
                    texto: 'Usuarios',
                    detalle: 'Socios y clientes',
                    pintura: Pintura.cantera,
                    onTap: () => context.push(Rutas.usuarios),
                  ),
              ];
              final columnas = caja.maxWidth > 640 ? 3 : 2;
              return PanelAzulejos(columnas: columnas, radio: 30, proporcion: 1.05, altoMinimo: 158, hijos: azulejos);
            },
          ),
          if (s.esAdmin) ...[
            const SizedBox(height: 34),
            Seccion(
              titulo: 'Negocio',
              icono: Icons.storefront_rounded,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: config.logoBase64 == null
                        ? const IconoAzulejo(Icons.add_photo_alternate_rounded)
                        : Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
                            clipBehavior: Clip.antiAlias,
                            child: Image.memory(base64Decode(config.logoBase64!), fit: BoxFit.contain),
                          ),
                    title: const Text('Datos del negocio y logotipo'),
                    subtitle: Text(config.nombre),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(Rutas.configuracion),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const IconoAzulejo(Icons.currency_exchange_rounded),
                        const SizedBox(width: 14),
                        Expanded(child: Text('Moneda', style: Theme.of(context).listTileTheme.titleTextStyle)),
                        SizedBox(
                          width: 72.0 * Moneda.values.length,
                          child: Selector<String>(
                            key: const Key('selector_moneda'),
                            opciones: {for (final m in Moneda.values) m.codigo: m.codigo},
                            valor: Moneda.desdeCodigo(config.moneda).codigo,
                            alCambiar: (m) => _guardar(context, ref, config, config.copyWith(moneda: m)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    key: const Key('ajustes_reglas'),
                    contentPadding: EdgeInsets.zero,
                    leading: const IconoAzulejo(Icons.rule_rounded),
                    title: const Text('Reglas de cobro'),
                    subtitle: Text(config.parametros.resumenReglas()),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(Rutas.configuracion),
                  ),
                  SwitchListTile(
                    key: const Key('ajustes_iva'),
                    contentPadding: EdgeInsets.zero,
                    secondary: const IconoAzulejo(Icons.percent_rounded),
                    title: const Text('Aplicar IVA'),
                    subtitle: Text(
                      '${Numero.corto(config.ivaPct)} % en cotizaciones nuevas. '
                      'Cambia la tasa en Datos del negocio.',
                    ),
                    value: config.aplicaIva,
                    onChanged: (v) => _guardar(context, ref, config, config.copyWith(aplicaIva: v)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 34),
          Seccion(
            titulo: 'Vidrín',
            icono: Icons.auto_awesome_rounded,
            child: Column(
              children: [
                SwitchListTile(
                  key: const Key('ajustes_vidrin'),
                  contentPadding: EdgeInsets.zero,
                  secondary: const VidrinAvatar(tamano: 40, flotar: false),
                  title: const Text('Mostrar la burbuja de Vidrín'),
                  subtitle: const Text('Tu ayudante con IA, flotando sobre la app'),
                  value: ref.watch(vidrinVisibleProvider),
                  onChanged: (v) => ref.read(vidrinVisibleProvider.notifier).cambiar(v),
                ),
                opcion(
                  Icons.chat_rounded,
                  'Hablar con Vidrín',
                  'Abre su ventana de chat',
                  () => abrirVentanaVidrin(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 34),
          Seccion(
            titulo: 'Notificaciones',
            icono: Icons.notifications_rounded,
            child: Column(
              children: [
                SwitchListTile(
                  key: const Key('ajustes_recordatorios'),
                  contentPadding: EdgeInsets.zero,
                  secondary: const IconoAzulejo(Icons.notifications_active_rounded),
                  title: const Text('Recordatorios de cotizaciones'),
                  subtitle: const Text(
                    'Seguimiento a los 2 días y aviso un día antes '
                    'de que venza, a las 10:00',
                  ),
                  value: ref.watch(recordatoriosActivosProvider),
                  onChanged: (v) async {
                    if (v) await Notificaciones.instancia.pedirPermiso();
                    await ref.read(recordatoriosActivosProvider.notifier).cambiar(v);
                  },
                ),
                opcion(
                  Icons.notification_add_rounded,
                  'Probar notificación',
                  'Te llega una de prueba en este momento',
                  () async {
                    await Notificaciones.instancia.pedirPermiso();
                    final ok = await Notificaciones.instancia.probar();
                    if (!ok && context.mounted) {
                      Avisos.snack(context, 'Las notificaciones solo funcionan en el teléfono.', error: true);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await Avisos.confirmar(
                context,
                titulo: 'Cerrar sesión',
                mensaje: '¿Quieres salir de la app?',
                aceptar: 'Salir',
              );
              if (!ok) return;
              if (ref.read(modoDemoProvider)) {
                ref.read(modoDemoProvider.notifier).salir();
                return;
              }
              await Notificaciones.instancia.salir(ref.read(preferenciasProvider));
              await ref.read(authRepositorioProvider).cerrarSesion();
            },
            style: OutlinedButton.styleFrom(foregroundColor: c.error),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

/// Tu casa: el nombre en grande sobre la pared con la pintura elegida.
class _TarjetaPerfil extends StatelessWidget {
  const _TarjetaPerfil({required this.nombre, required this.correo, required this.detalle, required this.onTap});
  final String nombre;
  final String correo;
  final String detalle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: PressableScale(
        onTap: onTap,
        child: Material(
          color: k.muro,
          borderRadius: BorderRadius.circular(32),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: Text(
                            nombre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.displaySmall?.copyWith(color: k.sobreMuro),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 86,
                        height: 92,
                        child: Ventanas(
                          vanos: const [Vano(92, 100, hojas: 2)],
                          estado: LuzVentana.encendida,
                          marco: k.sobreMuro,
                          grosor: 4,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  color: k.zoclo,
                  padding: const EdgeInsets.fromLTRB(22, 12, 14, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              correo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.titleSmall?.copyWith(color: k.sobreZoclo),
                            ),
                            Text(
                              detalle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(color: k.sobreZoclo),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: k.sobreZoclo),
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
