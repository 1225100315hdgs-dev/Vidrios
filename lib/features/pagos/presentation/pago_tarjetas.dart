import 'package:flutter/services.dart' show Clipboard, ClipboardData;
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
import '../../cobros/data/datos_cobro_provider.dart';
import '../../cobros/domain/cobro.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../data/pagos_repositorio.dart';
import '../domain/pago.dart';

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
      mensaje: 'Avisas a la vidriería que pagaste ${Dinero.formatear(monto)} por '
          '${metodo.etiqueta.toLowerCase()}. Ellos lo revisan y te confirman aquí.',
      aceptar: 'Ya pagué',
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await ref.read(pagosRepositorioProvider).avisar(p,
          montoCentavos: monto, metodo: metodo, entrega: _entrega, referencia: _referencia.text);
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
    final pago = ref.watch(pagoProvider(p.id)).value;
    final datos = ref.watch(datosCobroNubeProvider).value ?? const DatosCobro();

    Widget tarjeta(List<Widget> hijos) => GlassCard(
          key: const Key('pago_cliente'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Pago', style: t.titleMedium),
            const SizedBox(height: 8),
            ...hijos,
          ]),
        );

    if (pago != null && pago.estado == EstadoPago.avisado) {
      return tarjeta([
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const IconoTintado(Icons.hourglass_top_rounded),
          title: Text('Avisaste ${_montoTexto(pago.montoCentavos, pago.totalCentavos).toLowerCase()}'),
          subtitle: Text('${pago.metodo.etiqueta} · ${pago.entrega.etiqueta}\n'
              'La vidriería lo está revisando.'),
          isThreeLine: true,
        ),
      ]);
    }
    if (pago != null && pago.estado == EstadoPago.confirmado) {
      final resta = pago.restaCentavos;
      return tarjeta([
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const IconoTintado(Icons.verified_rounded),
          title: Text('Pago confirmado: ${Dinero.formatear(pago.montoCentavos)}'),
          subtitle: Text(resta == 0
              ? 'Tu trabajo está pagado. ${pago.entrega == Entrega.recoger ? 'Te avisamos cuando esté listo para recoger.' : ''}'
              : 'Resta ${Dinero.formatear(resta)} '
                  '${pago.entrega == Entrega.recoger ? 'al recoger' : 'al instalar'}.'),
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

    return tarjeta([
      if (pago != null && pago.estado == EstadoPago.rechazado)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('La vidriería no encontró tu pago: ${pago.nota}. Revísalo y vuelve a avisar.',
              style: t.bodyMedium?.copyWith(color: c.error)),
        ),
      Text('¿Cómo recibes tu trabajo?', style: t.labelLarge),
      const SizedBox(height: 6),
      SegmentedButton<Entrega>(
        segments: [
          for (final e in Entrega.values) ButtonSegment(value: e, label: Text(e.etiqueta)),
        ],
        selected: {_entrega},
        onSelectionChanged: (s) => setState(() => _entrega = s.first),
      ),
      const SizedBox(height: 12),
      Text('¿Cuánto pagas?', style: t.labelLarge),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        for (final o in opciones)
          ChoiceChip(
            key: Key('pago_monto_$o'),
            label: Text(_montoTexto(o, p.totalCentavos)),
            selected: o == monto,
            onSelected: (_) => setState(() => _monto = o),
          ),
      ]),
      if (monto < p.totalCentavos)
        Text('El resto (${Dinero.formatear(p.totalCentavos - monto)}) se paga '
            '${_entrega == Entrega.recoger ? 'al recoger' : 'al instalar'}.',
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
      const SizedBox(height: 12),
      if (metodos.isEmpty)
        Text('La vidriería aún no pone sus datos de pago en la app. Puedes pagar en '
            'efectivo en la vidriería o preguntarles por WhatsApp.',
            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant))
      else ...[
        if (datos.ligaPago.isNotEmpty)
          FilledButton.tonalIcon(
            key: const Key('pago_liga'),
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
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(() => _metodo = MetodoPago.transferencia),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.outlineVariant),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Transferencia', style: t.titleSmall),
                if (datos.banco.isNotEmpty) Text('Banco: ${datos.banco}'),
                if (datos.titular.isNotEmpty) Text('A nombre de: ${datos.titular}'),
                Row(children: [
                  Expanded(child: SelectableText('CLABE: ${datos.clabe}')),
                  IconButton(
                    tooltip: 'Copiar CLABE',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: datos.clabe));
                      Avisos.snack(context, 'CLABE copiada');
                    },
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ]),
                Text('Concepto: ${p.folio}'),
              ]),
            ),
          ),
        ],
        if (metodos.length > 1) ...[
          const SizedBox(height: 12),
          Text('¿Cómo pagaste?', style: t.labelLarge),
          const SizedBox(height: 6),
          SegmentedButton<MetodoPago>(
            segments: [
              for (final m in metodos)
                ButtonSegment(
                    value: m,
                    label: Text(m == MetodoPago.liga ? 'Tarjeta' : 'Transferencia')),
            ],
            selected: {metodo!},
            onSelectionChanged: (s) => setState(() => _metodo = s.first),
          ),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: _referencia,
          maxLength: 100,
          decoration: const InputDecoration(
            labelText: 'Referencia o autorización (opcional)',
            helperText: 'Ayuda a la vidriería a encontrar tu pago',
          ),
        ),
        FilledButton.icon(
          key: const Key('pago_ya_pague'),
          onPressed: _ocupado || metodo == null ? null : () => _avisar(monto, metodo),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Ya pagué'),
        ),
      ],
    ]);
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
      mensaje: '¿Te llegaron ${Dinero.formatear(a.montoCentavos)} de ${a.folio}? '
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
    final opciones =
        AvisoPago.opcionesMonto(presupuesto.totalCentavos, datos.anticipoCentavos(presupuesto.totalCentavos));
    var monto = opciones.last;
    var metodo = MetodoPago.efectivo;
    var entrega = Entrega.recoger;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Registrar pago'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              for (final o in opciones)
                ChoiceChip(
                  label: Text(_montoTexto(o, presupuesto.totalCentavos)),
                  selected: o == monto,
                  onSelected: (_) => set(() => monto = o),
                ),
            ]),
            const SizedBox(height: 8),
            DropdownButton<MetodoPago>(
              value: metodo,
              isExpanded: true,
              items: [
                for (final m in MetodoPago.values) DropdownMenuItem(value: m, child: Text(m.etiqueta)),
              ],
              onChanged: (v) => set(() => metodo = v ?? metodo),
            ),
            DropdownButton<Entrega>(
              value: entrega,
              isExpanded: true,
              items: [
                for (final e in Entrega.values) DropdownMenuItem(value: e, child: Text(e.etiqueta)),
              ],
              onChanged: (v) => set(() => entrega = v ?? entrega),
            ),
          ]),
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Pago del cliente', style: t.titleMedium),
        const SizedBox(height: 6),
        if (pago == null) ...[
          Text('Aún no hay pago. Si tiene cuenta en la app, puede pagar desde ahí.',
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
          TextButton.icon(
            onPressed: () => _registrar(context, ref),
            icon: const Icon(Icons.payments_rounded),
            label: const Text('Registrar pago recibido'),
          ),
        ] else ...[
          FilaImporte(_montoTexto(pago.montoCentavos, pago.totalCentavos).split(' ').first,
              Dinero.formatear(pago.montoCentavos)),
          FilaImporte('Resta', Dinero.formatear(pago.restaCentavos)),
          Text('${pago.metodo.etiqueta} · ${pago.entrega.etiqueta}'
              '${pago.referencia.isEmpty ? '' : ' · Ref. ${pago.referencia}'}'
              '${pago.avisadoEn == null ? '' : '\n${Fechas.conHora(pago.avisadoEn!)}'}',
              style: t.bodySmall),
          const SizedBox(height: 6),
          Text('Estado: ${pago.estado.etiqueta}', style: t.titleSmall),
          if (pago.estado == EstadoPago.avisado)
            Row(children: [
              Expanded(
                child: FilledButton(
                  key: const Key('pago_confirmar'),
                  onPressed: () => _revisar(context, ref, pago, true),
                  child: const Text('Sí llegó'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _revisar(context, ref, pago, false),
                  child: const Text('No llegó'),
                ),
              ),
            ])
          else if (pago.estado == EstadoPago.rechazado)
            Text('Le dijiste: ${pago.nota}', style: t.bodySmall),
        ],
      ]),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        key: const Key('pagos_por_revisar'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(lista.length == 1 ? '1 pago por revisar' : '${lista.length} pagos por revisar',
              style: t.titleMedium),
          for (final a in lista)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const IconoTintado(Icons.payments_outlined),
              title: Text('${a.folio} · ${Dinero.formatear(a.montoCentavos)}'),
              subtitle: Text('${a.metodo.etiqueta}'
                  '${a.referencia.isEmpty ? '' : ' · Ref. ${a.referencia}'}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Rutas.presupuesto(a.presupuestoId)),
            ),
        ]),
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
              hintText: 'No vemos la transferencia en la cuenta'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, _control.text), child: const Text('Avisar')),
        ],
      );
}
