import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../pagos/presentation/cobro_widgets.dart';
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
  /// Cotización de ejemplo para enseñar cuánto se pide de anticipo.
  static const _ejemploCentavos = 450000;
  static const _rapidos = [30, 50, 70, 100];

  final _form = GlobalKey<FormState>();
  late final DatosCobro _inicial = ref.read(datosCobroProvider);
  late final _liga = TextEditingController(text: _inicial.ligaPago);
  late final _banco = TextEditingController(text: _inicial.banco);
  late final _titular = TextEditingController(text: _inicial.titular);
  late final _clabe = TextEditingController(text: _inicial.clabe);
  late double _pct = _inicial.porcentajeAnticipo.toDouble();
  bool _guardando = false;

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
    setState(() => _guardando = true);
    try {
      await ref.read(datosCobroProvider.notifier).guardar(_datos);
      if (mounted) Avisos.snack(context, 'Datos de cobro guardados. Tus clientes con cuenta ya los ven para pagar.');
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final datos = _datos;
    final ejemplo = datos.mensajeAnticipo(
      cliente: 'Ana',
      folio: 'VP-2026-0001',
      totalCentavos: _ejemploCentavos,
      negocio: negocio,
    );
    final anticipo = datos.anticipoCentavos(_ejemploCentavos);
    final ligaLista = datos.ligaPago.isNotEmpty && DatosCobro.ligaValida(datos.ligaPago);
    final clabeLista = datos.clabe.length == 18;

    Widget estado(bool listo) => EtiquetaEstado(
      texto: listo ? 'Activa' : 'Sin configurar',
      icono: listo ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
      tono: listo ? k.exito : k.neutro,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Cobros y anticipos')),
      body: FondoApp(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _form,
                onChanged: () => setState(() {}),
                child: ListView(
                  padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 4, 20, 24)),
                  children: [
                    const TarjetaResumenCobros(),
                    const SizedBox(height: 30),
                    const PagosPorRevisar(),

                    // ---------------------------- Anticipo ----------------------------
                    Seccion(
                      titulo: 'Anticipo',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${_pct.round()}', key: const Key('cobro_porcentaje'), style: t.displayLarge),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12, left: 4),
                                child: Text('%', style: t.headlineLarge),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Text('del total se pide para empezar el trabajo', style: t.titleSmall),
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: _pct,
                            min: 10,
                            max: 100,
                            divisions: 18,
                            label: '${_pct.round()} %',
                            onChanged: (v) => setState(() => _pct = v),
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final r in _rapidos)
                                ChoiceChip(
                                  key: Key('anticipo_$r'),
                                  label: Text(r == 100 ? 'Todo al inicio' : '$r %'),
                                  selected: _pct.round() == r,
                                  onSelected: (_) => setState(() => _pct = r.toDouble()),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'En una cotización de ${Dinero.formatear(_ejemploCentavos)}:',
                            style: t.labelLarge?.copyWith(color: c.onSurfaceVariant),
                          ),
                          const SizedBox(height: 6),
                          _BarraDividida(anticipoCentavos: anticipo, totalCentavos: _ejemploCentavos),
                        ],
                      ),
                    ),
                    const SizedBox(height: 34),

                    // ------------------------- Formas de pago -------------------------
                    const TituloSeccion('Formas de pago'),
                    const SizedBox(height: 6),
                    Text(
                      'Sin comisiones de pasarela: crea gratis una liga de pago en tu app de cobro '
                      '(Mercado Pago, Clip u otra) o usa tu CLABE. Tus clientes con cuenta las ven en la app.',
                      style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const IconoAzulejo(Icons.credit_card_rounded, pintura: Pintura.jacaranda),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Tarjeta', style: t.titleMedium),
                                  Text('Con tu liga de pago', style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            estado(ligaLista),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('cobro_liga'),
                          controller: _liga,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Liga de pago (opcional)',
                            hintText: 'https://…',
                            prefixIcon: Icon(Icons.link_rounded),
                          ),
                          validator: (v) =>
                              DatosCobro.ligaValida(v ?? '') ? null : 'Pega una dirección que empiece con https://',
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const IconoAzulejo(Icons.account_balance_rounded, pintura: Pintura.nopal),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Transferencia', style: t.titleMedium),
                                  Text('SPEI a tu cuenta', style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            estado(clabeLista),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TarjetaClabe(clabe: datos.clabe, banco: datos.banco, titular: datos.titular),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _banco,
                          decoration: const InputDecoration(
                            labelText: 'Banco (opcional)',
                            prefixIcon: Icon(Icons.account_balance_rounded),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _titular,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'A nombre de (opcional)',
                            prefixIcon: Icon(Icons.person_rounded),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          key: const Key('cobro_clabe'),
                          controller: _clabe,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'CLABE (18 dígitos, opcional)',
                            prefixIcon: const Icon(Icons.pin_rounded),
                            counterText: '${datos.clabe.length}/18',
                          ),
                          validator: (v) => DatosCobro.clabeValida(v ?? '') ? null : 'La CLABE tiene 18 dígitos',
                        ),
                      ],
                    ),
                    const SizedBox(height: 34),

                    // ---------------------------- Mensaje -----------------------------
                    Seccion(titulo: 'Así le llega a tu cliente', child: BurbujaWhatsApp(ejemplo)),
                    const SizedBox(height: 28),
                    PrimaryButton(
                      key: const Key('cobro_guardar'),
                      texto: 'Guardar',
                      icono: Icons.save_rounded,
                      cargando: _guardando,
                      onPressed: _guardar,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dos paredes del ancho de cada parte: anticipo (con luz) y lo que se paga
/// al final.
class _BarraDividida extends StatelessWidget {
  const _BarraDividida({required this.anticipoCentavos, required this.totalCentavos});
  final int anticipoCentavos;
  final int totalCentavos;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final resto = (totalCentavos - anticipoCentavos).clamp(0, totalCentavos);
    final fraccion = totalCentavos == 0 ? 0.0 : (anticipoCentavos / totalCentavos).clamp(0.0, 1.0);
    Widget dato(String titulo, int monto, CrossAxisAlignment lado) => Column(
      crossAxisAlignment: lado,
      children: [
        Text(titulo, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
        Text(Dinero.formatear(monto), style: t.titleMedium),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 34,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: fraccion),
              duration: const Duration(milliseconds: 300),
              builder: (_, v, _) => Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: c.surfaceContainerHigh),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: v,
                    child: ColoredBox(color: k.luz),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            dato('Anticipo', anticipoCentavos, CrossAxisAlignment.start),
            if (resto > 0) dato('Al entregar', resto, CrossAxisAlignment.end),
          ],
        ),
      ],
    );
  }
}
