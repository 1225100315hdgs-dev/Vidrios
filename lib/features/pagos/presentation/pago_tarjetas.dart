import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../cobros/data/datos_cobro_provider.dart';
import '../../cobros/domain/cobro.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../data/pagos_repositorio.dart';
import '../domain/pago.dart';
import 'cobro_widgets.dart';

String _montoTexto(int monto, int total) =>
    monto >= total ? 'Total ${Dinero.formatear(monto)}' : 'Anticipo ${Dinero.formatear(monto)}';

// ---------------------------------------------------------------------------
// Cliente
// ---------------------------------------------------------------------------

/// El cliente paga su cotización aceptada (liga o transferencia), elige si
/// pasa a recoger y avisa "Ya pagué". La vidriería lo confirma.
class PagoClienteCard extends ConsumerStatefulWidget {
  const PagoClienteCard({super.key, required this.presupuesto});
  final Presupuesto presupuesto;

  @override
  ConsumerState<PagoClienteCard> createState() => _PagoClienteState();
}

class _PagoClienteState extends ConsumerState<PagoClienteCard> {
  final _referencia = TextEditingController();
  Entrega _entrega = Entrega.recoger;
  int? _monto;
  MetodoPago? _metodo;
  bool _ocupado = false;

  Presupuesto get p => widget.presupuesto;

  @override
  void dispose() {
    _referencia.dispose();
    super.dispose();
  }

  Future<void> _avisar(int monto, MetodoPago metodo) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Avisar pago',
      mensaje:
          'Avisas a la vidriería que pagaste ${Dinero.formatear(monto)} por '
          '${metodo.etiqueta.toLowerCase()}. Ellos lo revisan y te confirman aquí.',
      aceptar: 'Ya pagué',
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await ref
          .read(pagosRepositorioProvider)
          .avisar(p, montoCentavos: monto, metodo: metodo, entrega: _entrega, referencia: _referencia.text);
      if (mounted) Avisos.snack(context, '¡Listo! La vidriería revisará tu pago.');
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final pago = ref.watch(pagoProvider(p.id)).value;
    final datos = ref.watch(datosCobroNubeProvider).value ?? const DatosCobro();

    Widget tarjeta(List<Widget> hijos, {Widget? estado}) => GlassCard(
      key: const Key('pago_cliente'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconoTintado(Icons.payments_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Pago', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              ?estado,
            ],
          ),
          const SizedBox(height: 12),
          ...hijos,
        ],
      ),
    );

    if (pago != null && pago.estado == EstadoPago.avisado) {
      return tarjeta(estado: EtiquetaEstado.pago(context, pago.estado), [
        BarraPagado(pagadoCentavos: 0, totalCentavos: pago.totalCentavos),
        const SizedBox(height: 12),
        _Aviso(
          tono: k.advertencia,
          icono: Icons.hourglass_top_rounded,
          titulo: 'Avisaste ${_montoTexto(pago.montoCentavos, pago.totalCentavos).toLowerCase()}',
          texto: '${pago.metodo.etiqueta} · ${pago.entrega.etiqueta}\nLa vidriería lo está revisando.',
        ),
      ]);
    }
    if (pago != null && pago.estado == EstadoPago.confirmado) {
      final resta = pago.restaCentavos;
      return tarjeta(estado: EtiquetaEstado.pago(context, pago.estado), [
        BarraPagado(pagadoCentavos: pago.montoCentavos, totalCentavos: pago.totalCentavos),
        const SizedBox(height: 12),
        _Aviso(
          tono: k.exito,
          icono: Icons.verified_rounded,
          titulo: 'Pago confirmado: ${Dinero.formatear(pago.montoCentavos)}',
          texto: resta == 0
              ? 'Tu trabajo está pagado. ${pago.entrega == Entrega.recoger ? 'Te avisamos cuando esté listo para recoger.' : ''}'
              : 'Resta ${Dinero.formatear(resta)} ${pago.entrega == Entrega.recoger ? 'al recoger' : 'al instalar'}.',
        ),
      ]);
    }

    final opciones = AvisoPago.opcionesMonto(p.totalCentavos, datos.anticipoCentavos(p.totalCentavos));
    final monto = (_monto != null && opciones.contains(_monto)) ? _monto! : opciones.last;
    final metodos = [
      if (datos.ligaPago.isNotEmpty) MetodoPago.liga,
      if (datos.clabe.isNotEmpty) MetodoPago.transferencia,
    ];
    final metodo = (_metodo != null && metodos.contains(_metodo)) ? _metodo! : metodos.firstOrNull;

    Widget paso(int n, String titulo) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: c.primary,
            child: Text(
              '$n',
              style: t.labelSmall?.copyWith(color: c.onPrimary, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
          Text(titulo, style: t.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );

    return tarjeta([
      if (pago != null && pago.estado == EstadoPago.rechazado) ...[
        _Aviso(
          tono: k.peligro,
          icono: Icons.error_outline_rounded,
          titulo: 'La vidriería no encontró tu pago',
          texto: '${pago.nota}. Revísalo y vuelve a avisar.',
        ),
        const SizedBox(height: 12),
      ],
      // Total grande arriba, como en una caja de cobro.
      Text('Total de tu trabajo', style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
      Text(Dinero.formatear(p.totalCentavos), style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 14),
      paso(1, '¿Cómo recibes tu trabajo?'),
      Row(
        children: [
          for (final e in Entrega.values) ...[
            if (e != Entrega.values.first) const SizedBox(width: 8),
            Expanded(
              child: OpcionTarjeta(
                key: Key('pago_entrega_${e.valor}'),
                icono: e == Entrega.recoger ? Icons.storefront_rounded : Icons.home_repair_service_rounded,
                titulo: e == Entrega.recoger ? 'Recoger' : 'Instalación',
                subtitulo: e == Entrega.recoger ? 'En la vidriería' : 'A domicilio',
                seleccionada: _entrega == e,
                onTap: () => setState(() => _entrega = e),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 16),
      paso(2, '¿Cuánto pagas?'),
      for (final o in opciones) ...[
        OpcionTarjeta(
          key: Key('pago_monto_$o'),
          icono: o >= p.totalCentavos ? Icons.task_alt_rounded : Icons.pie_chart_rounded,
          titulo: _montoTexto(o, p.totalCentavos),
          subtitulo: o >= p.totalCentavos
              ? 'Liquidas todo de una vez'
              : 'El resto (${Dinero.formatear(p.totalCentavos - o)}) '
                    '${_entrega == Entrega.recoger ? 'al recoger' : 'al instalar'}',
          seleccionada: o == monto,
          onTap: () => setState(() => _monto = o),
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 8),
      paso(3, 'Paga'),
      if (metodos.isEmpty)
        _Aviso(
          tono: k.neutro,
          icono: Icons.info_outline_rounded,
          titulo: 'Aún sin datos de pago',
          texto:
              'La vidriería aún no pone sus datos de pago en la app. Puedes pagar en '
              'efectivo en la vidriería o preguntarles por WhatsApp.',
        )
      else ...[
        if (datos.ligaPago.isNotEmpty)
          FilledButton.tonalIcon(
            key: const Key('pago_liga'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () async {
              setState(() => _metodo = MetodoPago.liga);
              final ok = await Contacto.web(datos.ligaPago);
              if (!ok && context.mounted) {
                Avisos.snack(context, 'No se pudo abrir la liga de pago.', error: true);
              }
            },
            icon: const Icon(Icons.credit_card_rounded),
            label: Text('Pagar ${Dinero.formatear(monto)} con tarjeta'),
          ),
        if (datos.clabe.isNotEmpty) ...[
          if (datos.ligaPago.isNotEmpty) const SizedBox(height: 10),
          GestureDetector(
            onTap: () => setState(() => _metodo = MetodoPago.transferencia),
            child: TarjetaClabe(clabe: datos.clabe, banco: datos.banco, titular: datos.titular, concepto: p.folio),
          ),
        ],
        if (metodos.length > 1) ...[
          const SizedBox(height: 14),
          Text('¿Cómo pagaste?', style: t.labelLarge),
          const SizedBox(height: 6),
          SegmentedButton<MetodoPago>(
            segments: [
              for (final m in metodos)
                ButtonSegment(
                  value: m,
                  icon: Icon(m == MetodoPago.liga ? Icons.credit_card_rounded : Icons.account_balance_rounded),
                  label: Text(m == MetodoPago.liga ? 'Tarjeta' : 'Transferencia'),
                ),
            ],
            selected: {metodo!},
            onSelectionChanged: (s) => setState(() => _metodo = s.first),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _referencia,
          maxLength: 100,
          decoration: const InputDecoration(
            labelText: 'Referencia o autorización (opcional)',
            helperText: 'Ayuda a la vidriería a encontrar tu pago',
            prefixIcon: Icon(Icons.receipt_long_rounded),
          ),
        ),
        const SizedBox(height: 4),
        PrimaryButton(
          key: const Key('pago_ya_pague'),
          texto: 'Ya pagué ${Dinero.formatear(monto)}',
          icono: Icons.check_rounded,
          cargando: _ocupado,
          onPressed: metodo == null ? null : () => _avisar(monto, metodo),
        ),
      ],
    ]);
  }
}

/// Recuadro de aviso con color de estado (revisando, confirmado, rechazado).
class _Aviso extends StatelessWidget {
  const _Aviso({required this.tono, required this.icono, required this.titulo, required this.texto});
  final Tono tono;
  final IconData icono;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tono.fondo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tono.contenido.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: tono.contenido),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: t.titleSmall?.copyWith(color: tono.contenido, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(texto, style: t.bodySmall?.copyWith(color: c.onSurface)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Administrador
// ---------------------------------------------------------------------------

Future<void> _revisar(BuildContext context, WidgetRef ref, AvisoPago a, bool llego) async {
  var nota = '';
  if (llego) {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Confirmar pago',
      mensaje:
          '¿Te llegaron ${Dinero.formatear(a.montoCentavos)} de ${a.folio}? '
          'El cliente lo verá confirmado en su app.',
      aceptar: 'Sí llegó',
    );
    if (!ok) return;
  } else {
    final r = await showDialog<String>(context: context, builder: (_) => const _DialogoNota());
    if (r == null) return;
    nota = r;
  }
  try {
    await ref.read(pagosRepositorioProvider).revisar(a, llego: llego, nota: nota);
    if (context.mounted) Avisos.snack(context, llego ? 'Pago confirmado' : 'Le avisamos al cliente');
  } catch (e) {
    if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
  }
}

/// En el detalle de la cotización: el pago que avisó el cliente o registrar
/// uno recibido en la vidriería.
class PagoAdminCard extends ConsumerWidget {
  const PagoAdminCard({super.key, required this.presupuesto});
  final Presupuesto presupuesto;

  Future<void> _registrar(BuildContext context, WidgetRef ref) async {
    final datos = ref.read(datosCobroProvider);
    final opciones = AvisoPago.opcionesMonto(
      presupuesto.totalCentavos,
      datos.anticipoCentavos(presupuesto.totalCentavos),
    );
    var monto = opciones.last;
    var metodo = MetodoPago.efectivo;
    var entrega = Entrega.recoger;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Registrar pago'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final o in opciones)
                    ChoiceChip(
                      label: Text(_montoTexto(o, presupuesto.totalCentavos)),
                      selected: o == monto,
                      onSelected: (_) => set(() => monto = o),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButton<MetodoPago>(
                value: metodo,
                isExpanded: true,
                items: [for (final m in MetodoPago.values) DropdownMenuItem(value: m, child: Text(m.etiqueta))],
                onChanged: (v) => set(() => metodo = v ?? metodo),
              ),
              DropdownButton<Entrega>(
                value: entrega,
                isExpanded: true,
                items: [for (final e in Entrega.values) DropdownMenuItem(value: e, child: Text(e.etiqueta))],
                onChanged: (v) => set(() => entrega = v ?? entrega),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Registrar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(pagosRepositorioProvider)
          .registrar(presupuesto, montoCentavos: monto, metodo: metodo, entrega: entrega);
      if (context.mounted) Avisos.snack(context, 'Pago registrado');
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final pago = ref.watch(pagoProvider(presupuesto.id)).value;
    return GlassCard(
      key: const Key('pago_admin'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconoTintado(Icons.payments_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Pago del cliente', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (pago != null) EtiquetaEstado.pago(context, pago.estado),
            ],
          ),
          const SizedBox(height: 12),
          if (pago == null) ...[
            BarraPagado(pagadoCentavos: 0, totalCentavos: presupuesto.totalCentavos),
            const SizedBox(height: 8),
            Text(
              'Aún no hay pago. Si tiene cuenta en la app, puede pagar desde ahí.',
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('pago_registrar'),
              onPressed: () => _registrar(context, ref),
              icon: const Icon(Icons.add_card_rounded),
              label: const Text('Registrar pago recibido'),
            ),
          ] else ...[
            BarraPagado(
              pagadoCentavos: pago.estado == EstadoPago.confirmado ? pago.montoCentavos : 0,
              totalCentavos: pago.totalCentavos,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pastilla(
                  pago.metodo == MetodoPago.liga
                      ? Icons.credit_card_rounded
                      : pago.metodo == MetodoPago.transferencia
                      ? Icons.account_balance_rounded
                      : Icons.payments_outlined,
                  '${_montoTexto(pago.montoCentavos, pago.totalCentavos)} · ${pago.metodo.etiqueta}',
                ),
                _Pastilla(
                  pago.entrega == Entrega.recoger ? Icons.storefront_rounded : Icons.home_repair_service_rounded,
                  pago.entrega.etiqueta,
                ),
                if (pago.referencia.isNotEmpty) _Pastilla(Icons.receipt_long_rounded, 'Ref. ${pago.referencia}'),
                if (pago.avisadoEn != null) _Pastilla(Icons.schedule_rounded, Fechas.conHora(pago.avisadoEn!)),
              ],
            ),
            if (pago.estado == EstadoPago.avisado) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('pago_confirmar'),
                      onPressed: () => _revisar(context, ref, pago, true),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Sí llegó'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('pago_no_llego'),
                      onPressed: () => _revisar(context, ref, pago, false),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('No llegó'),
                    ),
                  ),
                ],
              ),
            ] else if (pago.estado == EstadoPago.rechazado) ...[
              const SizedBox(height: 8),
              Text('Le dijiste: ${pago.nota}', style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
            ],
          ],
        ],
      ),
    );
  }
}

class _Pastilla extends StatelessWidget {
  const _Pastilla(this.icono, this.texto);
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: c.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(child: Text(texto, style: t.labelMedium)),
        ],
      ),
    );
  }
}

/// Lista de pagos que los clientes avisaron y falta revisar (Cobros e Inicio).
class PagosPorRevisar extends ConsumerWidget {
  const PagosPorRevisar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(pagosPorRevisarProvider).value ?? const <AvisoPago>[];
    if (lista.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        key: const Key('pagos_por_revisar'),
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconoTintado(Icons.notifications_active_rounded, color: k.advertencia.contenido),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lista.length == 1 ? '1 pago por revisar' : '${lista.length} pagos por revisar',
                        style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Confírmalos para que tus clientes lo vean',
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final a in lista)
              ListTile(
                contentPadding: const EdgeInsets.only(right: 4),
                leading: Icon(
                  a.metodo == MetodoPago.liga ? Icons.credit_card_rounded : Icons.account_balance_rounded,
                  color: c.primary,
                ),
                title: Text(
                  Dinero.formatear(a.montoCentavos),
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${a.folio} · ${a.metodo.etiqueta}'
                  '${a.referencia.isEmpty ? '' : ' · Ref. ${a.referencia}'}',
                ),
                trailing: FilledButton.tonal(
                  onPressed: () => context.push(Rutas.presupuesto(a.presupuestoId)),
                  child: const Text('Revisar'),
                ),
                onTap: () => context.push(Rutas.presupuesto(a.presupuestoId)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cuadro para escribir por qué no llegó el pago (dueño de su controlador).
class _DialogoNota extends StatefulWidget {
  const _DialogoNota();

  @override
  State<_DialogoNota> createState() => _DialogoNotaState();
}

class _DialogoNotaState extends State<_DialogoNota> {
  final _control = TextEditingController();

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('No llegó el pago'),
    content: TextField(
      controller: _control,
      autofocus: true,
      maxLength: 150,
      decoration: const InputDecoration(
        labelText: '¿Qué le dices al cliente?',
        hintText: 'No vemos la transferencia en la cuenta',
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: () => Navigator.pop(context, _control.text), child: const Text('Avisar')),
    ],
  );
}
