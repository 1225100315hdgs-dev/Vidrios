import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../cobros/data/datos_cobro_provider.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../firma/data/firma_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../trabajo/data/seguimiento_repositorio.dart';
import '../../trabajo/domain/seguimiento.dart';
import '../data/portal_repositorio.dart';
import '../domain/portal.dart';

/// "Con el cliente" en el detalle de la cotización: enlace web para que la
/// vea y la apruebe, pedir anticipo y firma de conformidad.
class ConClienteCard extends ConsumerStatefulWidget {
  const ConClienteCard({super.key, required this.presupuesto});
  final Presupuesto presupuesto;

  @override
  ConsumerState<ConClienteCard> createState() => _ConClienteCardState();
}

class _ConClienteCardState extends ConsumerState<ConClienteCard> {
  bool _publicando = false;

  Presupuesto get p => widget.presupuesto;

  Future<void> _enlace({required bool enviar}) async {
    setState(() => _publicando = true);
    try {
      final config = ref.read(configuracionActualProvider);
      final cobro = ref.read(datosCobroProvider);
      final url = await ref
          .read(portalRepositorioProvider)
          .publicar(
            p: p,
            negocioNombre: config.nombre,
            negocioTelefono: config.telefono,
            etapa: LineaTrabajo.etapaDe(p, ref.read(seguimientoProvider(p.id)).value),
            cobro: p.estado == EstadoPresupuesto.aceptado && cobro.configurado ? cobro : null,
          );
      if (!mounted) return;
      if (enviar && p.clienteTelefono.length >= 10) {
        await Avisos.abrir(
          context,
          Contacto.whatsApp(
            p.clienteTelefono,
            mensaje: Portal.mensaje(cliente: p.clienteNombre, folio: p.folio, url: url, negocio: config.nombre),
          ),
        );
      } else {
        await Clipboard.setData(ClipboardData(text: url));
        if (mounted) Avisos.snack(context, 'Enlace copiado y actualizado.');
      }
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _publicando = false);
    }
  }

  Future<void> _aprobarDesdeEnlace() async {
    try {
      await ref.read(presupuestosRepositorioProvider).cambiarEstado(p, EstadoPresupuesto.aceptado);
      if (mounted) Avisos.snack(context, 'Cotización marcada como aprobada.');
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  void _anticipo() {
    final cobro = ref.read(datosCobroProvider);
    if (!cobro.configurado) {
      Avisos.snack(context, 'Primero configura tu liga de pago o CLABE en Cobros y anticipos.');
      context.push(Rutas.cobros);
      return;
    }
    Avisos.abrir(
      context,
      Contacto.whatsApp(
        p.clienteTelefono,
        mensaje: cobro.mensajeAnticipo(
          cliente: p.clienteNombre,
          folio: p.folio,
          totalCentavos: p.totalCentavos,
          negocio: ref.read(configuracionActualProvider).nombre,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enlace = ref.watch(enlacePublicoProvider(p.id)).value;
    final firma = ref.watch(firmaProvider(p.id)).value;
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final cerrada =
        p.estado == EstadoPresupuesto.borrador ||
        p.estado == EstadoPresupuesto.cancelado ||
        p.estado == EstadoPresupuesto.rechazado;
    final respondio = enlace != null && enlace.respuesta != RespuestaCliente.pendiente;

    return Seccion(
      key: const Key('con_cliente'),
      titulo: 'Con el cliente',
      enHoja: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---------------- Respuesta desde el enlace ----------------
          if (respondio)
            DecoratedBox(
              decoration: BoxDecoration(
                color: (enlace.respuesta == RespuestaCliente.aceptada ? k.exito : k.peligro).fondo,
                borderRadius: BorderRadius.circular(AppTheme.radio),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${enlace.respuesta.etiqueta}'
                      '${enlace.respondidoEn == null ? '' : ' el ${Fechas.conHora(enlace.respondidoEn!)}'}',
                      style: t.titleSmall?.copyWith(
                        color: (enlace.respuesta == RespuestaCliente.aceptada ? k.exito : k.peligro).contenido,
                      ),
                    ),
                    if (enlace.comentario.isNotEmpty) Text('"${enlace.comentario}"'),
                    if (enlace.respuesta == RespuestaCliente.aceptada &&
                        p.estado.puedeCambiarA(EstadoPresupuesto.aceptado))
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _aprobarDesdeEnlace,
                          icon: const Icon(Iconos.aprobado),
                          label: const Text('Marcar la cotización como aprobada'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (respondio) const SizedBox(height: 8),

          // ---------------- Enlace web ----------------
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Iconos.web),
            title: const Text('Enlace para el cliente'),
            subtitle: Text(
              enlace == null
                  ? 'Página web donde ve su cotización, la aprueba y sigue su trabajo'
                  : 'Ya compartido, se actualiza al reenviar',
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('enlace_enviar'),
                onPressed: cerrada || _publicando ? null : () => _enlace(enviar: true),
                icon: _publicando
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Iconos.enviar),
                label: Text(enlace == null ? 'Enviar enlace' : 'Reenviar enlace'),
              ),
              OutlinedButton.icon(
                onPressed: cerrada || _publicando ? null : () => _enlace(enviar: false),
                icon: const Icon(Iconos.enlace),
                label: const Text('Copiar'),
              ),
              if (enlace != null && esAdmin)
                TextButton.icon(
                  onPressed: () async {
                    final ok = await Avisos.confirmar(
                      context,
                      titulo: 'Desactivar enlace',
                      mensaje: 'El cliente ya no podrá abrir la página de esta cotización.',
                      aceptar: 'Desactivar',
                      destructivo: true,
                    );
                    if (!ok || !context.mounted) return;
                    try {
                      await ref.read(portalRepositorioProvider).eliminar(enlace);
                    } catch (e) {
                      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                    }
                  },
                  icon: const Icon(Iconos.sinEnlace),
                  label: const Text('Desactivar'),
                ),
            ],
          ),
          if (cerrada)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Disponible cuando la cotización está pendiente, enviada o aprobada.',
                style: t.bodySmall?.copyWith(color: k.tenue),
              ),
            ),
          const SizedBox(height: 8),

          // ---------------- Anticipo ----------------
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Iconos.pagos),
            title: const Text('Pedir anticipo'),
            subtitle: const Text('Por WhatsApp, con tu liga de pago o tu CLABE'),
            trailing: Icon(Iconos.derecha, size: 18, color: k.tenue),
            onTap: p.clienteTelefono.length >= 10 && !cerrada ? _anticipo : null,
          ),

          // ---------------- Firma ----------------
          if (firma == null)
            ListTile(
              key: const Key('firma_pedir'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Iconos.firma),
              title: const Text('Firma de conformidad'),
              subtitle: const Text('El cliente firma en tu teléfono; sale en el PDF'),
              trailing: Icon(Iconos.derecha, size: 18, color: k.tenue),
              onTap: () => context.push(Rutas.firma(p.id)),
            )
          else ...[
            Row(
              children: [
                const Icon(Iconos.verificado),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Firmó ${firma.nombre}'
                    '${firma.fecha == null ? '' : ' el ${Fechas.corta(firma.fecha!)}'}',
                  ),
                ),
                if (esAdmin)
                  IconButton(
                    tooltip: 'Borrar firma',
                    onPressed: () async {
                      final ok = await Avisos.confirmar(
                        context,
                        titulo: 'Borrar firma',
                        mensaje: 'Podrás pedir que firme de nuevo.',
                        aceptar: 'Borrar',
                        destructivo: true,
                      );
                      if (!ok || !context.mounted) return;
                      try {
                        await ref.read(firmaRepositorioProvider).borrar(p.id);
                      } catch (e) {
                        if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                      }
                    },
                    icon: const Icon(Iconos.borrar),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: k.linea),
              ),
              child: Image.memory(firma.png, fit: BoxFit.contain, gaplessPlayback: true),
            ),
          ],
        ],
      ),
    );
  }
}
