import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/importe.dart';
import '../../../core/widgets/selector.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/theme/showroom.dart';
import '../../cobros/data/datos_cobro_provider.dart';
import '../../cobros/domain/cobro.dart';
import '../../metas/presentation/metas_widgets.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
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
      if (!mounted) return;
      Avisos.snack(context, '¡Listo! La vidriería revisará tu pago.');
      // Al avisar, la tarjeta se encoge: se regresa a ella para que se lea.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Scrollable.ensureVisible(
          context,
          alignment: 0.16,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      });
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final pago = ref.watch(pagoProvider(p.id)).value;
    final datos = ref.watch(datosCobroNubeProvider).value ?? const DatosCobro();

    Widget tarjeta(List<Widget> hijos, {Widget? estado}) => Seccion(
      key: const Key('pago_cliente'),
      titulo: 'Pago',
      accion: estado,
      enHoja: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: hijos),
    );

    if (pago != null && pago.estado == EstadoPago.avisado) {
      return tarjeta(estado: EstadoDePago(pago.estado), [
        BarraPagado(pagadoCentavos: 0, totalCentavos: pago.totalCentavos),
        const SizedBox(height: 12),
        _Aviso(
          tono: k.advertencia,
          icono: Iconos.espera,
          titulo: 'Avisaste ${_montoTexto(pago.montoCentavos, pago.totalCentavos).toLowerCase()}',
          texto: '${pago.metodo.etiqueta}, ${pago.entrega.etiqueta.toLowerCase()}.\nLa vidriería lo está revisando.',
        ),
      ]);
    }
    if (pago != null && pago.estado == EstadoPago.confirmado) {
      final resta = pago.restaCentavos;
      return tarjeta(estado: EstadoDePago(pago.estado), [
        BarraPagado(pagadoCentavos: pago.montoCentavos, totalCentavos: pago.totalCentavos),
        const SizedBox(height: 12),
        _Aviso(
          tono: k.exito,
          icono: Iconos.verificado,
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

    // Son tres pasos en orden: por eso llevan número.
    Widget paso(int n, String titulo) => Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 10),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: k.suave, shape: BoxShape.circle),
            child: Text('$n', style: t.labelLarge?.copyWith(height: 1)),
          ),
          const SizedBox(width: 11),
          Expanded(child: Text(titulo, style: t.titleMedium)),
        ],
      ),
    );

    return tarjeta([
      if (pago != null && pago.estado == EstadoPago.rechazado) ...[
        _Aviso(
          tono: k.peligro,
          icono: Iconos.alerta,
          titulo: 'La vidriería no encontró tu pago',
          texto: '${pago.nota}. Revísalo y vuelve a avisar.',
        ),
        const SizedBox(height: 12),
      ],
      // Total grande arriba, como en una caja de cobro.
      Text('Total de tu trabajo', style: t.bodySmall?.copyWith(color: k.tenue)),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Importe(p.totalCentavos, estilo: t.displaySmall),
      ),
      const SizedBox(height: 14),
      paso(1, '¿Cómo recibes tu trabajo?'),
      Row(
        children: [
          for (final e in Entrega.values) ...[
            if (e != Entrega.values.first) const SizedBox(width: 8),
            Expanded(
              child: OpcionTarjeta(
                key: Key('pago_entrega_${e.valor}'),
                icono: e == Entrega.recoger ? Iconos.negocio : Iconos.taller,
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
          icono: o >= p.totalCentavos ? Iconos.terminado : Iconos.pastel,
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
          icono: Iconos.info,
          titulo: 'Aún sin datos de pago',
          texto:
              'La vidriería aún no pone sus datos de pago en la app. Puedes pagar en '
              'efectivo en la vidriería o preguntarles por WhatsApp.',
        )
      else ...[
        if (datos.ligaPago.isNotEmpty)
          OutlinedButton.icon(
            key: const Key('pago_liga'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: () async {
              setState(() => _metodo = MetodoPago.liga);
              final ok = await Contacto.web(datos.ligaPago);
              if (!ok && context.mounted) {
                Avisos.snack(context, 'No se pudo abrir la liga de pago.', error: true);
              }
            },
            icon: const Icon(Iconos.tarjeta),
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
          Text('¿Cómo pagaste?', style: t.titleSmall),
          const SizedBox(height: 8),
          Selector<MetodoPago>(
            opciones: {for (final m in metodos) m: m == MetodoPago.liga ? 'Tarjeta' : 'Transferencia'},
            valor: metodo!,
            alCambiar: (m) => setState(() => _metodo = m),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _referencia,
          maxLength: 100,
          decoration: const InputDecoration(
            labelText: 'Referencia o autorización (opcional)',
            helperText: 'Ayuda a la vidriería a encontrar tu pago',
            prefixIcon: Icon(Iconos.recibo),
          ),
        ),
        const SizedBox(height: 4),
        PrimaryButton(
          key: const Key('pago_ya_pague'),
          texto: 'Ya pagué ${Dinero.formatear(monto)}',
          icono: Iconos.listo,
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
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 16, 14),
      decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(AppTheme.radio)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: tono.contenido),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: t.titleSmall?.copyWith(color: tono.contenido)),
                const SizedBox(height: 2),
                Text(texto, style: t.bodySmall?.copyWith(color: tono.contenido)),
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
  // La tarjeta de Inicio desaparece al confirmar: se toma antes lo necesario.
  final repo = ref.read(pagosRepositorioProvider);
  final avisos = ScaffoldMessenger.of(context);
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
    await repo.revisar(a, llego: llego, nota: nota);
    avisos
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(llego ? 'Pago confirmado' : 'Le avisamos al cliente')));
  } catch (e) {
    if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
  }
}

/// En el detalle de la cotización: el pago que avisó el cliente o registrar
/// uno recibido en la vidriería.
class PagoAdminCard extends ConsumerWidget {
  const PagoAdminCard({super.key, required this.presupuesto});
  final Presupuesto presupuesto;

  /// Registra un pago recibido en la vidriería. Con un anticipo ya confirmado
  /// ([anterior]) registra el resto; si el pago anterior no llegó, uno nuevo.
  Future<void> _registrar(BuildContext context, WidgetRef ref, {AvisoPago? anterior}) async {
    final datos = ref.read(datosCobroProvider);
    final repo = ref.read(pagosRepositorioProvider);
    final resto = anterior != null && anterior.estado == EstadoPago.confirmado;
    final opciones = resto
        ? [presupuesto.totalCentavos]
        : AvisoPago.opcionesMonto(presupuesto.totalCentavos, datos.anticipoCentavos(presupuesto.totalCentavos));
    var monto = opciones.last;
    var metodo = MetodoPago.efectivo;
    var entrega = anterior?.entrega ?? Entrega.recoger;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          scrollable: true,
          title: Text(resto ? 'Registrar el resto' : 'Registrar pago'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (resto)
                Text(
                  'Faltaban ${Dinero.formatear(anterior.restaCentavos)} de ${presupuesto.folio}. '
                  'Al registrarlo queda pagado y tu cliente lo ve en su app.',
                )
              else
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
              if (!resto)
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
    if (ok != true || !context.mounted) return;
    try {
      await repo.registrar(
        presupuesto,
        montoCentavos: monto,
        metodo: metodo,
        entrega: entrega,
        anterior: resto ? anterior : null,
      );
      if (context.mounted) Avisos.snack(context, resto ? 'Listo, ya está pagado' : 'Pago registrado');
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final pago = ref.watch(pagoProvider(presupuesto.id)).value;
    return Seccion(
      key: const Key('pago_admin'),
      titulo: 'Pago del cliente',
      accion: pago == null ? null : EstadoDePago(pago.estado),
      enHoja: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pago == null) ...[
            BarraPagado(pagadoCentavos: 0, totalCentavos: presupuesto.totalCentavos),
            const SizedBox(height: 8),
            Text(
              'Aún no hay pago. Si tiene cuenta en la app, puede pagar desde ahí.',
              style: t.bodySmall?.copyWith(color: k.tenue),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('pago_registrar'),
              onPressed: () => _registrar(context, ref),
              icon: const Icon(Iconos.tarjeta),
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
                      ? Iconos.tarjeta
                      : pago.metodo == MetodoPago.transferencia
                      ? Iconos.banco
                      : Iconos.pagos,
                  '${_montoTexto(pago.montoCentavos, pago.totalCentavos)}, ${pago.metodo.etiqueta.toLowerCase()}',
                ),
                _Pastilla(pago.entrega == Entrega.recoger ? Iconos.negocio : Iconos.taller, pago.entrega.etiqueta),
                if (pago.referencia.isNotEmpty) _Pastilla(Iconos.recibo, 'Ref. ${pago.referencia}'),
                if (pago.avisadoEn != null) _Pastilla(Iconos.hora, Fechas.conHora(pago.avisadoEn!)),
                if (pago.anteriorCentavos > 0)
                  _Pastilla(
                    Iconos.pastel,
                    'Anticipo ${Dinero.formatear(pago.anteriorCentavos)}'
                    '${pago.anteriorEn == null ? '' : ', ${Fechas.corta(pago.anteriorEn!)}'}',
                  ),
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
                      icon: const Icon(Iconos.listo),
                      label: const Text('Sí llegó'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('pago_no_llego'),
                      onPressed: () => _revisar(context, ref, pago, false),
                      icon: const Icon(Iconos.cerrar),
                      label: const Text('No llegó'),
                    ),
                  ),
                ],
              ),
            ] else if (pago.estado == EstadoPago.rechazado) ...[
              const SizedBox(height: 8),
              Text('Le dijiste: ${pago.nota}', style: t.bodySmall?.copyWith(color: k.tenue)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('pago_registrar'),
                onPressed: () => _registrar(context, ref, anterior: pago),
                icon: const Icon(Iconos.tarjeta),
                label: const Text('Registrar pago recibido'),
              ),
            ] else if (pago.restaCentavos > 0) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('pago_registrar_resto'),
                onPressed: () => _registrar(context, ref, anterior: pago),
                icon: const Icon(Iconos.pagos),
                label: Text('Registrar el resto, ${Dinero.formatear(pago.restaCentavos)}'),
              ),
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
  Widget build(BuildContext context) => ChipMeta(icono: icono, texto: texto);
}

/// Lista de pagos que los clientes avisaron y falta revisar (Cobros e Inicio).
class PagosPorRevisar extends ConsumerWidget {
  const PagosPorRevisar({super.key, this.conTitulo = true});

  /// En Inicio va dentro de «Por atender», sin su propio título.
  final bool conTitulo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(pagosPorRevisarProvider).value ?? const <AvisoPago>[];
    if (lista.isEmpty) return const SizedBox.shrink();
    final cotizaciones = ref.watch(presupuestosProvider).value ?? const <Presupuesto>[];
    String quien(AvisoPago a) {
      final nombre = cotizaciones.where((p) => p.id == a.presupuestoId).firstOrNull?.clienteNombre ?? '';
      return nombre.trim().isEmpty ? a.folio : nombre;
    }

    return Column(
      key: const Key('pagos_por_revisar'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (conTitulo) ...[
          TituloSeccion(lista.length == 1 ? '1 pago por revisar' : '${lista.length} pagos por revisar'),
          const SizedBox(height: 10),
        ],
        for (final (i, a) in lista.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.hueco),
            child: TarjetaPendiente(
              titulo: '${quien(a)} avisó un pago',
              detalle:
                  '${Dinero.formatear(a.montoCentavos)} por ${a.metodo.etiqueta.toLowerCase()}'
                  '${a.referencia.isEmpty ? '' : ', ref. ${a.referencia}'}',
              // Solo el primero lleva el botón principal.
              boton: i == 0
                  ? FilledButton(
                      onPressed: () => context.push(Rutas.presupuesto(a.presupuestoId)),
                      child: const Text('Revisar'),
                    )
                  : OutlinedButton(
                      onPressed: () => context.push(Rutas.presupuesto(a.presupuestoId)),
                      child: const Text('Revisar'),
                    ),
              onTap: () => context.push(Rutas.presupuesto(a.presupuestoId)),
            ),
          ),
      ],
    );
  }
}

/// Quién dio anticipo y le falta pagar el resto (Cobros).
class PagosPorCobrar extends ConsumerWidget {
  const PagosPorCobrar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cotizaciones = {for (final p in ref.watch(presupuestosProvider).value ?? const <Presupuesto>[]) p.id: p};
    final lista = [
      for (final a in ref.watch(pagosTodosProvider).value ?? const <AvisoPago>[])
        if (a.estado == EstadoPago.confirmado &&
            a.restaCentavos > 0 &&
            cotizaciones[a.presupuestoId]?.estado == EstadoPresupuesto.aceptado)
          a,
    ];
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('pagos_por_cobrar'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TituloSeccion('Te falta cobrar'),
        const SizedBox(height: 10),
        for (final a in lista)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.hueco),
            child: TarjetaPendiente(
              titulo: switch (cotizaciones[a.presupuestoId]!.clienteNombre.trim()) {
                '' => a.folio,
                final nombre => nombre,
              },
              detalle:
                  'Resta ${Dinero.formatear(a.restaCentavos)} de ${a.folio}, '
                  '${a.entrega == Entrega.recoger ? 'al recoger' : 'al instalar'}',
              avance: a.totalCentavos <= 0 ? 1 : a.montoCentavos / a.totalCentavos,
              onTap: () => context.push(Rutas.presupuesto(a.presupuestoId)),
            ),
          ),
        const SizedBox(height: 14),
      ],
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
    scrollable: true,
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
