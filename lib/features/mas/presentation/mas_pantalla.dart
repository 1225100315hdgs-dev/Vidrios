import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/moderno.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../auth/data/auth_repositorio.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../configuracion/domain/configuracion_negocio.dart';

/// Ajustes: perfil, tema, datos del negocio y logotipo, moneda, IVA,
/// reglas de cobro, notificaciones, galería, usuarios y cuenta.
class MasPantalla extends ConsumerWidget {
  const MasPantalla({super.key});

  Future<void> _guardar(BuildContext context, WidgetRef ref,
      ConfiguracionNegocio actual, ConfiguracionNegocio nueva) async {
    try {
      await ref.read(configuracionRepositorioProvider).guardar(actual, nueva);
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sesionActualProvider);
    final modo = ref.watch(themeModeProvider);
    final config = ref.watch(configuracionActualProvider);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    var i = 0;
    Widget entra(Widget w) => EntradaEscalonada(indice: i++, child: w);

    Widget opcion(IconData icono, String titulo, String sub, VoidCallback onTap) =>
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: IconoTintado(icono),
          title: Text(titulo, style: t.titleSmall),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 68,
        title: TituloPestana('Ajustes', subtitulo: config.nombre),
        actions: const [ThemeToggleButton(), SizedBox(width: 4)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, Espacios.finalDeLista(context)),
        children: [
          entra(_TarjetaPerfil(
            nombre: s.nombre ?? s.correo ?? '',
            correo: s.correo ?? '',
            detalle: '${s.rol?.etiqueta ?? ''} · ${config.nombre}',
            onTap: () => context.push(Rutas.cuenta),
          )),
          const SizedBox(height: 16),
          entra(Seccion(
            titulo: 'Apariencia',
            icono: Icons.palette_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<ThemeMode>(
                  key: const Key('selector_tema'),
                  segments: [
                    for (final (m, icono) in [
                      (ThemeMode.system, Icons.brightness_auto_rounded),
                      (ThemeMode.light, Icons.light_mode_rounded),
                      (ThemeMode.dark, Icons.dark_mode_rounded),
                    ])
                      ButtonSegment(
                          value: m, icon: Icon(icono), label: Text(etiquetaModo(m))),
                  ],
                  selected: {modo},
                  onSelectionChanged: (sel) =>
                      ref.read(themeModeProvider.notifier).cambiar(sel.first),
                ),
                const SizedBox(height: 6),
                Text('Se recuerda en este teléfono.', style: t.bodySmall),
              ],
            ),
          )),
          const SizedBox(height: 16),
          entra(CuadriculaMosaicos(hijos: [
            MosaicoAcceso(
              key: const Key('mas_herramientas'),
              icono: Icons.handyman_rounded,
              titulo: 'Herramientas',
              subtitulo: 'Simulador, medir, mensajes',
              onTap: () => context.push(Rutas.herramientas),
            ),
            MosaicoAcceso(
              icono: Icons.emoji_events_rounded,
              titulo: 'Metas y premios',
              subtitulo: 'Logros, colores y trofeos',
              onTap: () => context.push(Rutas.metas),
            ),
            if (s.esAdmin)
              MosaicoAcceso(
                icono: Icons.account_balance_wallet_rounded,
                titulo: 'Cobros',
                subtitulo: 'Anticipos y pagos',
                onTap: () => context.push(Rutas.cobros),
              ),
            MosaicoAcceso(
              icono: Icons.photo_library_rounded,
              titulo: 'Galería',
              subtitulo: 'Antes y después',
              onTap: () => context.push(Rutas.galeria),
            ),
            if (s.esAdmin)
              MosaicoAcceso(
                icono: Icons.insights_rounded,
                titulo: 'Reportes',
                subtitulo: 'Ventas y CSV',
                onTap: () => context.push(Rutas.reportes),
              ),
            if (s.esAdmin)
              MosaicoAcceso(
                icono: Icons.group_rounded,
                titulo: 'Usuarios',
                subtitulo: 'Socios y clientes',
                onTap: () => context.push(Rutas.usuarios),
              ),
            MosaicoAcceso(
              icono: Icons.manage_accounts_rounded,
              titulo: 'Mi cuenta',
              subtitulo: 'Perfil y privacidad',
              onTap: () => context.push(Rutas.cuenta),
            ),
          ])),
          if (s.esAdmin) ...[
            const SizedBox(height: 16),
            entra(Seccion(
              titulo: 'Negocio',
              icono: Icons.storefront_rounded,
              child: Column(children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: config.logoBase64 == null
                        ? Icon(Icons.add_photo_alternate_rounded, color: c.primary)
                        : Image.memory(base64Decode(config.logoBase64!),
                            fit: BoxFit.contain),
                  ),
                  title: Text('Datos del negocio y logotipo', style: t.titleSmall),
                  subtitle: Text(config.nombre),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Rutas.configuracion),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(children: [
                    const IconoTintado(Icons.currency_exchange_rounded),
                    const SizedBox(width: 16),
                    Expanded(child: Text('Moneda', style: t.titleSmall)),
                    SegmentedButton<String>(
                      key: const Key('selector_moneda'),
                      showSelectedIcon: false,
                      segments: [
                        for (final m in Moneda.values)
                          ButtonSegment(
                              value: m.codigo,
                              label: Text(m.codigo),
                              tooltip: m.nombre),
                      ],
                      selected: {Moneda.desdeCodigo(config.moneda).codigo},
                      onSelectionChanged: (sel) => _guardar(
                          context, ref, config, config.copyWith(moneda: sel.first)),
                    ),
                  ]),
                ),
                const Divider(),
                ListTile(
                  key: const Key('ajustes_reglas'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const IconoTintado(Icons.rule_rounded),
                  title: Text('Reglas de cobro', style: t.titleSmall),
                  subtitle: Text(config.parametros.resumenReglas()),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Rutas.configuracion),
                ),
                SwitchListTile(
                  key: const Key('ajustes_iva'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  secondary: const IconoTintado(Icons.percent_rounded),
                  title: Text('Aplicar IVA', style: t.titleSmall),
                  subtitle: Text(
                      '${Numero.corto(config.ivaPct)}% en cotizaciones nuevas · '
                      'cambia la tasa en Datos del negocio'),
                  value: config.aplicaIva,
                  onChanged: (v) =>
                      _guardar(context, ref, config, config.copyWith(aplicaIva: v)),
                ),
              ]),
            )),
          ],
          const SizedBox(height: 16),
          entra(Seccion(
            titulo: 'Vidrín',
            icono: Icons.auto_awesome_rounded,
            child: Column(children: [
              SwitchListTile(
                key: const Key('ajustes_vidrin'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                secondary: const VidrinAvatar(tamano: 40, flotar: false),
                title: const Text('Mostrar la burbuja de Vidrín'),
                subtitle: const Text('Tu ayudante con IA, flotando sobre la app'),
                value: ref.watch(vidrinVisibleProvider),
                onChanged: (v) => ref.read(vidrinVisibleProvider.notifier).cambiar(v),
              ),
              opcion(Icons.chat_rounded, 'Hablar con Vidrín', 'Abre su ventana de chat',
                  () => abrirVentanaVidrin(context)),
            ]),
          )),
          const SizedBox(height: 16),
          entra(Seccion(
            titulo: 'Notificaciones',
            icono: Icons.notifications_rounded,
            child: Column(children: [
              SwitchListTile(
                key: const Key('ajustes_recordatorios'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                secondary: const IconoTintado(Icons.notifications_active_rounded),
                title: const Text('Recordatorios de cotizaciones'),
                subtitle: const Text('Seguimiento a los 2 días y aviso un día antes '
                    'de que venza, a las 10:00'),
                value: ref.watch(recordatoriosActivosProvider),
                onChanged: (v) async {
                  if (v) await Notificaciones.instancia.pedirPermiso();
                  await ref.read(recordatoriosActivosProvider.notifier).cambiar(v);
                },
              ),
              opcion(Icons.notification_add_rounded, 'Probar notificación',
                  'Te llega una de prueba en este momento', () async {
                await Notificaciones.instancia.pedirPermiso();
                final ok = await Notificaciones.instancia.probar();
                if (!ok && context.mounted) {
                  Avisos.snack(context,
                      'Las notificaciones solo funcionan en el teléfono.',
                      error: true);
                }
              }),
            ]),
          )),
          const SizedBox(height: 20),
          entra(OutlinedButton.icon(
            onPressed: () async {
              final ok = await Avisos.confirmar(context,
                  titulo: 'Cerrar sesión',
                  mensaje: '¿Quieres salir de la app?',
                  aceptar: 'Salir');
              if (!ok) return;
              if (ref.read(modoDemoProvider)) {
                ref.read(modoDemoProvider.notifier).salir();
                return;
              }
              await Notificaciones.instancia.salir(ref.read(preferenciasProvider));
              await ref.read(authRepositorioProvider).cerrarSesion();
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              side: BorderSide(color: Theme.of(context).colorScheme.error.withValues(alpha: 0.4)),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión'),
          )),
        ],
      ),
    );
  }
}

/// Perfil arriba de Ajustes: avatar grande sobre el degradado de la app.
class _TarjetaPerfil extends StatelessWidget {
  const _TarjetaPerfil({required this.nombre, required this.correo, required this.detalle, required this.onTap});
  final String nombre;
  final String correo;
  final String detalle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    return GlassCard(
      degradado: k.encabezado,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: sobre.withValues(alpha: 0.5), width: 2)),
          child: AvatarIniciales(nombre, tamano: 58),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, style: t.titleLarge?.copyWith(color: sobre, fontWeight: FontWeight.w800)),
              Text(correo, style: t.bodySmall?.copyWith(color: sobre.withValues(alpha: 0.85))),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: sobre.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(detalle, style: t.labelMedium?.copyWith(color: sobre)),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: sobre),
      ]),
    );
  }
}
