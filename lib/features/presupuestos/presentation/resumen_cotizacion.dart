import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/importe_letra.dart';
import '../../../core/widgets/barra_total.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/primary_button.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../domain/presupuesto.dart';
import 'borrador.dart';
import 'casa_cotizacion.dart';
import 'fotos_medida.dart';

/// Lo que eligió el administrador en el resumen.
enum DecisionResumen {
  /// Guardar y abrir la vista previa para enviar (PDF / WhatsApp).
  enviar,

  /// Guardar como borrador sin enviar.
  guardar,

  /// Poner en las piezas el precio actual del catálogo y seguir editando.
  actualizarPrecios,
}

/// Piezas cuyo precio copiado ya no coincide con el del catálogo
/// (función pura, probada). Devuelve id de pieza → precio actual. Las piezas
/// con precio especial (escrito a mano) no cuentan.
Map<String, int> preciosDistintosAlCatalogo(List<ElementoPresupuesto> elementos, List<MaterialCatalogo> catalogo) {
  final precios = {for (final m in catalogo) m.id: m.precioCentavos};
  return {
    for (final e in elementos)
      if (!e.precioEspecial &&
          e.materialId != null &&
          precios.containsKey(e.materialId) &&
          precios[e.materialId] != e.precioM2Centavos)
        e.id: precios[e.materialId]!,
  };
}

/// Revisión antes de guardar: cada pieza con medidas reales y cobradas, m²,
/// precio por m² congelado y subtotal; avisos de posibles errores; totales.
/// Devuelve un [DecisionResumen] con Navigator.pop (null = corregir).
class ResumenCotizacionPantalla extends ConsumerWidget {
  const ResumenCotizacionPantalla({super.key, required this.borrador});
  final BorradorPresupuesto borrador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = borrador;
    final p = b.parametros;
    final r = b.resultado;
    final c = b.cliente ?? const <String, dynamic>{};
    final t = Theme.of(context).textTheme;
    final k = FachadaTheme.of(context);
    final catalogo = ref.watch(materialesActivosProvider).value ?? const <MaterialCatalogo>[];
    final distintos = preciosDistintosAlCatalogo(b.elementos, catalogo);
    final avisosPorPieza = [for (final e in b.elementos) CalculadoraPresupuesto.advertencias(e.calculo, p)];
    final totalAvisos = avisosPorPieza.fold<int>(0, (s, l) => s + l.length);

    final casa = b.aPresupuesto(creadoPor: '');
    final pintura = CasaCotizacion.pintura(casa);
    Widget margen(Widget w, {double arriba = 32}) => Padding(padding: EdgeInsets.fromLTRB(20, arriba, 20, 0), child: w);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Revisa y envía'),
        leading: const CloseButton(),
        actions: [
          TextButton(
            key: const Key('resumen_guardar'),
            onPressed: () => Navigator.of(context).pop(DecisionResumen.guardar),
            child: const Text('Solo guardar'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 28),
        children: [
          // Así va a quedar la casa en tu calle.
          CasaEnCalle(
            casa,
            onTap: () => Navigator.of(context).pop(),
            ultima: true,
            titulo: '${c['nombre'] ?? 'Sin nombre'}',
            etiqueta: 'Por enviar',
            nota: Text(
              '${c['telefono'] ?? ''}',
              style: t.bodySmall?.copyWith(
                color: pintura.tintaZoclo(Theme.of(context).brightness),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Recordatorio si alguna pieza tiene avisos.
          if (totalAvisos > 0)
            margen(
              Nota(
                totalAvisos == 1
                    ? 'Hay 1 aviso: revisa esa medida antes de enviar.'
                    : 'Hay $totalAvisos avisos: revisa esas medidas antes de enviar.',
                tono: k.advertencia,
                icono: Icons.warning_rounded,
              ),
              arriba: 16,
            ),
          if (b.fotosHoja.isNotEmpty)
            margen(
              Seccion(
                titulo: 'Hoja de medidas del cliente',
                child: FotosMedida(fotos: b.fotosHoja, titulo: 'Hoja de medidas del cliente'),
              ),
            ),
          for (var i = 0; i < b.elementos.length && i < r.elementos.length; i++)
            margen(
              _PiezaRevisada(
                numero: i + 1,
                elemento: b.elementos[i],
                resultado: r.elementos[i],
                avisos: avisosPorPieza[i],
                precioHoy: distintos[b.elementos[i].id],
                pintura: pintura,
                tipo: b.tipoTrabajo,
              ),
            ),
          margen(
            Seccion(
              titulo: 'Totales',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilaImporte('Suma de piezas', Dinero.formatear(r.sumaElementos)),
                  if (r.adicionales > 0) FilaImporte('Costos adicionales', Dinero.formatear(r.adicionales)),
                  if (r.margen > 0) FilaImporte('Cargo adicional', Dinero.formatear(r.margen)),
                  if (r.descuento > 0) FilaImporte('Descuento', '− ${Dinero.formatear(r.descuento)}'),
                  if (p.aplicaIva) ...[
                    FilaImporte('Subtotal', Dinero.formatear(r.baseGravable)),
                    FilaImporte('IVA ${Numero.corto(p.ivaPct)}%', Dinero.formatear(r.iva)),
                  ],
                  FilaImporte(p.aplicaIva ? 'Total con IVA' : 'Total', Dinero.formatear(r.total), resaltar: true),
                  Text(ImporteLetra.desdeCentavos(r.total), style: t.bodySmall),
                ],
              ),
            ),
            arriba: 36,
          ),
          margen(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SecondaryButton(
                  key: const Key('resumen_corregir'),
                  onPressed: () => Navigator.of(context).pop(),
                  icono: Icons.edit_rounded,
                  texto: 'Corregir piezas',
                ),
                if (distintos.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SecondaryButton(
                    key: const Key('resumen_actualizar_precios'),
                    onPressed: () => Navigator.of(context).pop(DecisionResumen.actualizarPrecios),
                    icono: Icons.sync_rounded,
                    texto: 'Usar los precios de hoy',
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  'Reglas de cobro: ${p.resumenReglas()}.\n'
                  'Los precios quedan congelados en esta cotización: si después '
                  'cambias el catálogo, esta cotización no cambia.',
                  style: t.bodySmall,
                ),
              ],
            ),
            arriba: 24,
          ),
        ],
      ),
      bottomNavigationBar: BarraTotal(
        etiqueta: p.aplicaIva ? 'Total con IVA' : 'Total',
        valor: Dinero.formatear(r.total),
        boton: PrimaryButton(
          key: const Key('resumen_enviar'),
          enBarra: true,
          expandido: false,
          onPressed: () => Navigator.of(context).pop(DecisionResumen.enviar),
          icono: Icons.send_rounded,
          texto: 'Enviar',
        ),
      ),
    );
  }
}

/// Una pieza con todo lo que se le va a cobrar al cliente.
class _PiezaRevisada extends StatelessWidget {
  const _PiezaRevisada({
    required this.numero,
    required this.elemento,
    required this.resultado,
    required this.avisos,
    required this.precioHoy,
    required this.pintura,
    required this.tipo,
  });

  final int numero;
  final ElementoPresupuesto elemento;
  final ResultadoElemento resultado;
  final List<String> avisos;

  /// Precio del catálogo si ya es distinto al de la pieza.
  final int? precioHoy;
  final Pintura pintura;
  final TipoTrabajo tipo;

  @override
  Widget build(BuildContext context) {
    final e = elemento, re = resultado;
    final t = Theme.of(context).textTheme;
    final k = FachadaTheme.of(context);
    final redondeada = re.altoCobrableCm != e.altoCm || re.anchoCobrableCm != e.anchoCm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            MuroPieza(
              pintura: pintura,
              vanos: [CasaCotizacion.vano(e.anchoCm, e.altoCm, tipo, nombre: '${e.nombre} ${e.materialNombre}')],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$numero. ${e.nombre}', style: t.headlineSmall),
                  const SizedBox(height: 2),
                  Text(Dinero.formatear(re.subtotal), style: t.headlineMedium),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilaImporte('Vidrio', e.descripcionMaterial),
        FilaImporte('Medida (ancho × alto)', '${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)} cm'),
        if (redondeada)
          FilaImporte('Se cobra como', '${Numero.medida(re.anchoCobrableCm)} × ${Numero.medida(re.altoCobrableCm)} cm'),
        FilaImporte('m² cobrados por pieza', Numero.area(re.areaConDesperdicioPiezaM2)),
        FilaImporte('Piezas', '${e.cantidad}'),
        FilaImporte(
          e.precioEspecial ? 'Precio por m² (especial)' : 'Precio por m² (congelado)',
          Dinero.formatear(e.precioM2Centavos),
        ),
        if (precioHoy != null)
          FilaImporte('Precio en catálogo hoy', Dinero.formatear(precioHoy!), color: k.advertencia.contenido),
        FilaImporte('Importe del vidrio', Dinero.formatear(re.vidrio)),
        if (re.procesados > 0) FilaImporte('Procesados', Dinero.formatear(re.procesados)),
        if (re.accesorios > 0) FilaImporte('Accesorios', Dinero.formatear(re.accesorios)),
        if (re.manoObra > 0) FilaImporte('Mano de obra', Dinero.formatear(re.manoObra)),
        for (final a in avisos)
          Nota(a, tono: k.advertencia, icono: Icons.warning_rounded, margen: const EdgeInsets.only(top: 8)),
      ],
    );
  }
}
