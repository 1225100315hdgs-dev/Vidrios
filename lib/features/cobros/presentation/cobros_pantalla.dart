import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';

import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../data/datos_cobro_provider.dart';
import '../domain/cobro.dart';

/// Cobros y anticipos sin pasarela de pago (gratis): la liga de pago que
/// creas en tu app de cobro y/o tus datos de transferencia. Se usan para
/// pedir el anticipo por WhatsApp y aparecen en la página del cliente.
class CobrosPantalla extends ConsumerStatefulWidget {
  const CobrosPantalla({super.key});

  @override
  ConsumerState<CobrosPantalla> createState() => _CobrosState();
}

class _CobrosState extends ConsumerState<CobrosPantalla> {
  final _form = GlobalKey<FormState>();
  late final DatosCobro _inicial = ref.read(datosCobroProvider);
  late final _liga = TextEditingController(text: _inicial.ligaPago);
  late final _banco = TextEditingController(text: _inicial.banco);
  late final _titular = TextEditingController(text: _inicial.titular);
  late final _clabe = TextEditingController(text: _inicial.clabe);
  late double _pct = _inicial.porcentajeAnticipo.toDouble();

  @override
  void dispose() {
    for (final c in [_liga, _banco, _titular, _clabe]) {
      c.dispose();
    }
    super.dispose();
  }

  DatosCobro get _datos => DatosCobro(
        ligaPago: _liga.text.trim(),
        banco: _banco.text.trim(),
        titular: _titular.text.trim(),
        clabe: _clabe.text.replaceAll(RegExp(r'\D'), ''),
        porcentajeAnticipo: _pct.round(),
      );

  Future<void> _guardar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    try {
      await ref.read(datosCobroProvider.notifier).guardar(_datos);
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
      return;
    }
    if (mounted) Avisos.snack(context, 'Datos de cobro guardados. Tus clientes con cuenta ya los ven para pagar.');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final ejemplo = _datos.mensajeAnticipo(
        cliente: 'Ana', folio: 'VP-2026-0001', totalCentavos: 450000, negocio: negocio);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Cobros y anticipos')),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _form,
                onChanged: () => setState(() {}),
                child: ListView(padding: Espacios.lista(context, const EdgeInsets.all(16)), children: [
                  const PagosPorRevisar(),
                  GlassCard(
                    child: Text(
                      'Cobra el anticipo sin pagar una pasarela: crea gratis una "liga de pago" '
                      'en tu app de cobro (Mercado Pago, Clip u otra) y pégala aquí, o usa tu '
                      'CLABE para transferencias. Tus clientes con cuenta los ven en la app para pagar.',
                      style: t.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('Anticipo: ${_pct.round()} % del total', style: t.titleMedium),
                      Slider(
                        value: _pct,
                        min: 10,
                        max: 100,
                        divisions: 18,
                        label: '${_pct.round()} %',
                        onChanged: (v) => setState(() => _pct = v),
                      ),
                      TextFormField(
                        key: const Key('cobro_liga'),
                        controller: _liga,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Liga de pago (opcional)',
                          hintText: 'https://…',
                          prefixIcon: Icon(Icons.credit_card_rounded),
                        ),
                        validator: (v) =>
                            DatosCobro.ligaValida(v ?? '') ? null : 'Pega una dirección que empiece con https://',
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _banco,
                        decoration: const InputDecoration(labelText: 'Banco (opcional)'),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _titular,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'A nombre de (opcional)'),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('cobro_clabe'),
                        controller: _clabe,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'CLABE (18 dígitos, opcional)'),
                        validator: (v) =>
                            DatosCobro.clabeValida(v ?? '') ? null : 'La CLABE tiene 18 dígitos',
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Así se verá el mensaje', style: t.titleSmall),
                      const SizedBox(height: 6),
                      Text(ejemplo, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    key: const Key('cobro_guardar'),
                    texto: 'Guardar',
                    icono: Icons.save_rounded,
                    onPressed: _guardar,
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
