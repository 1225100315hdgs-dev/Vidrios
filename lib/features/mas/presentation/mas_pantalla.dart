import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/hoja.dart';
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
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/theme/showroom.dart';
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
    final k = Showroom.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 66,
        titleSpacing: 24,
        title: const TituloPestana('Ajustes'),
        actions: const [ThemeToggleButton(), SizedBox(width: 14)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, Espacios.finalDeLista(context, extra: 24)),
        children: [
          _TarjetaPerfil(
            nombre: s.nombre ?? s.correo ?? '',
            correo: s.correo ?? '',
            detalle: '${s.rol?.etiqueta ?? ''} de ${config.nombre}',
            onTap: () => context.push(Rutas.cuenta),
          ),
          const SizedBox(height: AppTheme.hueco),
          // Todo lo que no está en la barra de abajo.
          PanelAcciones(
            columnas: MediaQuery.sizeOf(context).width > 640 ? 6 : 3,
            hijos: [
              Accion(
                key: const Key('mas_herramientas'),
                icono: Iconos.herramienta,
                texto: 'Herramientas',
                onTap: () => context.push(Rutas.herramientas),
              ),
              Accion(icono: Iconos.trofeo, texto: 'Metas y premios', onTap: () => context.push(Rutas.metas)),
              Accion(icono: Iconos.galeria, texto: 'Galería', onTap: () => context.push(Rutas.galeria)),
              if (s.esAdmin) ...[
                Accion(icono: Iconos.cartera, texto: 'Cobros', onTap: () => context.push(Rutas.cobros)),
                Accion(icono: Iconos.reportes, texto: 'Reportes', onTap: () => context.push(Rutas.reportes)),
                Accion(icono: Iconos.clientes, texto: 'Usuarios', onTap: () => context.push(Rutas.usuarios)),
              ],
            ],
          ),
          const SizedBox(height: 28),
          const Seccion(titulo: 'Apariencia', child: SeccionApariencia()),
          if (s.esAdmin) ...[
            const SizedBox(height: 28),
            Seccion(
              titulo: 'Negocio',
              child: HojaFilas(
                hijos: [
                  ListTile(
                    leading: config.logoBase64 == null
                        ? const Icon(Iconos.negocio)
                        : Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                            clipBehavior: Clip.antiAlias,
                            child: Image.memory(base64Decode(config.logoBase64!), fit: BoxFit.contain),
                          ),
                    title: const Text('Datos del negocio y logotipo'),
                    subtitle: Text(config.nombre),
                    trailing: Icon(Iconos.derecha, size: 18, color: k.tenue),
                    onTap: () => context.push(Rutas.configuracion),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                    child: Row(
                      children: [
                        const Icon(Iconos.cambio),
                        const SizedBox(width: 16),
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
                  FilaMenu(
                    key: const Key('ajustes_reglas'),
                    icono: Iconos.reglas,
                    titulo: 'Reglas de cobro',
                    detalle: config.parametros.resumenReglas(),
                    onTap: () => context.push(Rutas.configuracion),
                  ),
                  SwitchListTile(
                    key: const Key('ajustes_iva'),
                    secondary: const Icon(Iconos.porcentaje),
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
          const SizedBox(height: 28),
          Seccion(
            titulo: 'Vidrín',
            child: HojaFilas(
              hijos: [
                SwitchListTile(
                  key: const Key('ajustes_vidrin'),
                  secondary: const VidrinAvatar(tamano: 34, flotar: false),
                  title: const Text('Mostrar la burbuja de Vidrín'),
                  subtitle: const Text('Tu ayudante con IA, flotando sobre la app'),
                  value: ref.watch(vidrinVisibleProvider),
                  onChanged: (v) => ref.read(vidrinVisibleProvider.notifier).cambiar(v),
                ),
                FilaMenu(
                  icono: Iconos.mensaje,
                  titulo: 'Hablar con Vidrín',
                  detalle: 'Abre su ventana de chat',
                  onTap: () => abrirVentanaVidrin(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Seccion(
            titulo: 'Notificaciones',
            child: HojaFilas(
              hijos: [
                SwitchListTile(
                  key: const Key('ajustes_recordatorios'),
                  secondary: const Icon(Iconos.campanaActiva),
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
                FilaMenu(
                  icono: Iconos.campanaMas,
                  titulo: 'Probar notificación',
                  detalle: 'Te llega una de prueba en este momento',
                  onTap: () async {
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
          const SizedBox(height: 24),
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
            style: OutlinedButton.styleFrom(foregroundColor: k.peligro.contenido),
            icon: const Icon(Iconos.salir),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

/// Quién eres, en una hoja que lleva a Mi cuenta.
class _TarjetaPerfil extends StatelessWidget {
  const _TarjetaPerfil({required this.nombre, required this.correo, required this.detalle, required this.onTap});
  final String nombre;
  final String correo;
  final String detalle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final suave = t.bodySmall?.copyWith(color: k.tenue);
    return Semantics(
      button: true,
      child: Hoja(
        onTap: onTap,
        child: Row(
          children: [
            AvatarIniciales(nombre, tamano: 56),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleLarge),
                  Text(correo, maxLines: 1, overflow: TextOverflow.ellipsis, style: suave),
                  Text(detalle, maxLines: 1, overflow: TextOverflow.ellipsis, style: suave),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(Iconos.derecha, size: 18, color: k.tenue),
          ],
        ),
      ),
    );
  }
}
