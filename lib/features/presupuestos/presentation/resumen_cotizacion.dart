import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/importe_letra.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/primary_button.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../domain/presupuesto.dart';
import 'borrador.dart';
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
Map<String, int> preciosDistintosAlCatalogo(
    List<ElementoPresupuesto> elementos, List<MaterialCatalogo> catalogo) {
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
    final k = CristalTheme.of(context);
    final catalogo =
        ref.watch(materialesActivosProvider).value ?? const <MaterialCatalogo>[];
    final distintos = preciosDistintosAlCatalogo(b.elementos, catalogo);
    final avisosPorPieza = [
      for (final e in b.elementos) CalculadoraPresupuesto.advertencias(e.calculo, p),
    ];
    final totalAvisos = avisosPorPieza.fold<int>(0, (s, l) => s + l.length);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Revisa antes de enviar'),
        leading: IconButton(
          tooltip: 'Corregir',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
        children: [
          Seccion(
            titulo: 'Cliente',
            icono: Icons.person_rounded,
            child: Text('${c['nombre'] ?? '—'} · ${c['telefono'] ?? ''}\n'
                '${b.tipoTrabajo.etiqueta} · ${Fechas.corta(b.fecha)}'),
          ),
          if (b.fotosHoja.isNotEmpty) ...[
            const SizedBox(height: 12),
            Seccion(
              titulo: 'Hoja de medidas del cliente',
              icono: Icons.description_rounded,
              child: FotosMedida(
                  fotos: b.fotosHoja, titulo: 'Hoja de medidas del cliente'),
            ),
          ],
          const SizedBox(height: 12),
          for (var i = 0; i < b.elementos.length && i < r.elementos.length; i++)
            Builder(builder: (context) {
              final e = b.elementos[i];
              final re = r.elementos[i];
              final avisos = avisosPorPieza[i];
              final redondeada = re.altoCobrableCm != e.altoCm ||
                  re.anchoCobrableCm != e.anchoCm;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Seccion(
                  titulo: '${i + 1}. ${e.nombre}',
                  child: Column(children: [
                    FilaImporte('Vidrio', e.descripcionMaterial),
                    FilaImporte('Medida (ancho × alto)',
                        '${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)} cm'),
                    if (redondeada)
                      FilaImporte(
                          'Se cobra como',
                          '${Numero.medida(re.anchoCobrableCm)} × '
                              '${Numero.medida(re.altoCobrableCm)} cm'),
                    FilaImporte('m² cobrados por pieza',
                        Numero.area(re.areaConDesperdicioPiezaM2)),
                    FilaImporte('Piezas', '${e.cantidad}'),
                    FilaImporte(
                        e.precioEspecial
                            ? 'Precio por m² (especial)'
                            : 'Precio por m² (congelado)',
                        Dinero.formatear(e.precioM2Centavos)),
                    if (distintos.containsKey(e.id))
                      FilaImporte('Precio en catálogo hoy',
                          Dinero.formatear(distintos[e.id]!),
                          color: k.advertencia.contenido),
                    FilaImporte('Vidrio', Dinero.formatear(re.vidrio)),
                    if (re.procesados > 0)
                      FilaImporte('Procesados', Dinero.formatear(re.procesados)),
                    if (re.accesorios > 0)
                      FilaImporte('Accesorios', Dinero.formatear(re.accesorios)),
                    if (re.manoObra > 0)
                      FilaImporte('Mano de obra', Dinero.formatear(re.manoObra)),
                    const Divider(),
                    FilaImporte('Subtotal', Dinero.formatear(re.subtotal),
                        resaltar: true),
                    for (final a in avisos)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: k.advertencia.fondo,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 18, color: k.advertencia.contenido),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(a,
                                  style: TextStyle(color: k.advertencia.contenido))),
                        ]),
                      ),
                  ]),
                ),
              );
            }),
          Seccion(
            titulo: 'Totales',
            icono: Icons.payments_rounded,
            child: Column(children: [
              FilaImporte('Suma de piezas', Dinero.formatear(r.sumaElementos)),
              if (r.adicionales > 0)
                FilaImporte('Costos adicionales', Dinero.formatear(r.adicionales)),
              if (r.margen > 0) FilaImporte('Cargo adicional', Dinero.formatear(r.margen)),
              if (r.descuento > 0)
                FilaImporte('Descuento', '− ${Dinero.formatear(r.descuento)}'),
              if (p.aplicaIva) ...[
                FilaImporte('Subtotal', Dinero.formatear(r.baseGravable)),
                FilaImporte('IVA ${Numero.corto(p.ivaPct)}%', Dinero.formatear(r.iva)),
              ],
              const Divider(),
              FilaImporte(p.aplicaIva ? 'Total con IVA' : 'Total',
                  Dinero.formatear(r.total),
                  resaltar: true),
              const SizedBox(height: 4),
              Text(ImporteLetra.desdeCentavos(r.total), style: t.bodySmall),
            ]),
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            key: const Key('resumen_corregir'),
            onPressed: () => Navigator.of(context).pop(),
            icono: Icons.edit_outlined,
            texto: 'Corregir: editar o quitar piezas',
          ),
          const SizedBox(height: 12),
          Text(
            'Reglas de cobro: ${p.resumenReglas()}.\n'
            'Los precios quedan congelados en esta cotización: si después '
            'cambias el catálogo, esta cotización no cambia.',
            style: t.bodySmall,
          ),
          if (distintos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SecondaryButton(
              key: const Key('resumen_actualizar_precios'),
              onPressed: () =>
                  Navigator.of(context).pop(DecisionResumen.actualizarPrecios),
              icono: Icons.sync_rounded,
              texto: 'Usar los precios de hoy del catálogo',
            ),
          ],
          // Recordatorio final si alguna pieza tiene avisos.
          if (totalAvisos > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Hay $totalAvisos aviso(s): revisa esas medidas antes de enviar.',
                style: t.bodyMedium?.copyWith(
                    color: k.advertencia.contenido, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(children: [
            Expanded(
              child: SecondaryButton(
                key: const Key('resumen_guardar'),
                onPressed: () => Navigator.of(context).pop(DecisionResumen.guardar),
                icono: Icons.save_outlined,
                texto: 'Solo guardar',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PrimaryButton(
                key: const Key('resumen_enviar'),
                onPressed: () => Navigator.of(context).pop(DecisionResumen.enviar),
                icono: Icons.send_rounded,
                texto: 'Confirmar y enviar',
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
