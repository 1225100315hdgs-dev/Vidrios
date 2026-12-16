import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../documentos/data/pdf_presupuesto.dart';
import '../../firma/data/firma_repositorio.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/presupuesto.dart';
import 'estado_chip.dart';

final _presupuestoProvider = StreamProvider.autoDispose.family<Presupuesto?, String>(
    (ref, id) => ref.watch(presupuestosRepositorioProvider).observar(id));

/// Vista previa: muestra las páginas del MISMO PDF que se comparte.
class VistaPreviaPantalla extends ConsumerStatefulWidget {
  const VistaPreviaPantalla({super.key, required this.presupuestoId});
  final String presupuestoId;

  @override
  ConsumerState<VistaPreviaPantalla> createState() => _VistaPreviaState();
}

class _VistaPreviaState extends ConsumerState<VistaPreviaPantalla> {
  String? _version;
  Future<_Documento>? _doc;
  bool _ocupado = false;

  Future<_Documento> _generar(Presupuesto p, String? logo, FirmaCliente? firma) async {
    final bytes = await PdfPresupuesto.generar(p,
        logoBase64: logo,
        firmaPng: firma?.png,
        firmante: firma?.nombre,
        fechaFirma: firma?.fecha);
    final paginas = <Uint8List>[];
    await for (final pagina in Printing.raster(bytes, dpi: 110)) {
      paginas.add(await pagina.toPng());
    }
    return _Documento(bytes, paginas);
  }

  Future<_Documento> _documento(Presupuesto p, String? logo) {
    // La firma del cliente (si existe) también va en el PDF.
    final firma = ref.read(firmaProvider(p.id)).value;
    final v = '${p.actualizadoEn.millisecondsSinceEpoch}-${p.estado.valor}-${p.folio}-'
        '${logo?.length}-${firma?.png.length}';
    if (v != _version || _doc == null) {
      _version = v;
      _doc = _generar(p, logo, firma);
    }
    return _doc!;
  }

  String _mensaje(Presupuesto p) =>
      'Hola ${p.clienteNombre}, le compartimos el presupuesto ${p.folio} de '
      '${p.negocio['nombre'] ?? ''} por ${Dinero.formatear(p.totalCentavos)}. '
      'Vigente hasta el ${Fechas.corta(p.vigenteHasta)}.';

  Future<void> _accion(Presupuesto p, Future<void> Function(Uint8List bytes) hacer,
      {bool esEnvio = false}) async {
    final repo = ref.read(presupuestosRepositorioProvider);
    var actual = p;
    if (esEnvio && p.estado == EstadoPresupuesto.borrador) {
      final ok = await Avisos.confirmar(
        context,
        titulo: 'Finalizar presupuesto',
        mensaje: 'Para enviarlo pasará a "Pendiente" y ya no se podrá editar '
            '(podrás duplicarlo). ¿Continuar?',
        aceptar: 'Finalizar y enviar',
      );
      if (!ok) return;
      try {
        await repo.cambiarEstado(p, EstadoPresupuesto.pendiente);
        actual = p.copyWith(estado: EstadoPresupuesto.pendiente);
      } catch (e) {
        if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
        return;
      }
    }
    setState(() => _ocupado = true);
    try {
      final config = ref.read(configuracionActualProvider);
      final doc = await _documento(actual, config.logoBase64);
      await hacer(doc.bytes);
      if (!mounted) return;
      if (esEnvio && actual.estado == EstadoPresupuesto.pendiente) {
        final enviado = actual;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('¿Se lo enviaste al cliente?'),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: 'Marcar enviado',
            onPressed: () =>
                repo.cambiarEstado(enviado, EstadoPresupuesto.enviado),
          ),
        ));
      }
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  XFile _archivo(Presupuesto p, Uint8List bytes) => XFile.fromData(bytes,
      name: PdfPresupuesto.nombreArchivo(p), mimeType: 'application/pdf');

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(configuracionActualProvider);
    // Mantiene la firma al día: al llegar, el PDF se vuelve a generar con ella.
    ref.watch(firmaProvider(widget.presupuestoId));
    return ref.watch(_presupuestoProvider(widget.presupuestoId)).when(
          loading: () => Scaffold(appBar: AppBar(), body: const ListaEsqueleto()),
          error: (e, _) => Scaffold(
              appBar: AppBar(),
              body: EstadoVacio(icono: Icons.error_outline, titulo: Fallo.mensajeDe(e))),
          data: (p) {
            if (p == null) {
              return Scaffold(
                  appBar: AppBar(),
                  body: const EstadoVacio(
                      icono: Icons.search_off, titulo: 'El presupuesto no existe'));
            }
            return Scaffold(
              appBar: AppBar(
                title: Text(p.folio),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Center(child: EstadoChip(p.estadoEfectivo())),
                  ),
                ],
              ),
              body: FutureBuilder<_Documento>(
                future: _documento(p, config.logoBase64),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return EstadoVacio(
                        icono: Icons.picture_as_pdf_outlined,
                        titulo: 'No se pudo generar el PDF',
                        mensaje: '${snap.error}');
                  }
                  if (!snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator(semanticsLabel: 'Generando PDF'));
                  }
                  return InteractiveViewer(
                    maxScale: 4,
                    child: ListView(
                      padding: Espacios.lista(context, const EdgeInsets.all(12)),
                      children: [
                        for (var i = 0; i < snap.data!.paginas.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Semantics(
                              label: 'Página ${i + 1} del presupuesto',
                              image: true,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(
                                      color: Theme.of(context).colorScheme.outlineVariant),
                                ),
                                child: Image.memory(snap.data!.paginas[i]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              bottomNavigationBar: SafeArea(
                child: _ocupado
                    ? const Padding(
                        padding: EdgeInsets.all(20), child: LinearProgressIndicator())
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _Boton(
                            icono: Icons.chat_outlined,
                            texto: 'WhatsApp',
                            onTap: () => _accion(
                              p,
                              (b) => SharePlus.instance.share(ShareParams(
                                  text: _mensaje(p), files: [_archivo(p, b)])),
                              esEnvio: true,
                            ),
                          ),
                          _Boton(
                            icono: Icons.email_outlined,
                            texto: 'Correo',
                            onTap: () => _accion(
                              p,
                              (b) => SharePlus.instance.share(ShareParams(
                                  subject:
                                      'Presupuesto ${p.folio} - ${p.negocio['nombre'] ?? ''}',
                                  text: _mensaje(p),
                                  files: [_archivo(p, b)])),
                              esEnvio: true,
                            ),
                          ),
                          _Boton(
                            icono: Icons.save_alt_outlined,
                            texto: 'Guardar',
                            onTap: () => _accion(
                                p,
                                (b) => Printing.sharePdf(
                                    bytes: b,
                                    filename: PdfPresupuesto.nombreArchivo(p))),
                          ),
                          _Boton(
                            icono: Icons.print_outlined,
                            texto: 'Imprimir',
                            onTap: () => _accion(
                                p,
                                (b) => Printing.layoutPdf(
                                    onLayout: (_) async => b,
                                    name: PdfPresupuesto.nombreArchivo(p))),
                          ),
                        ],
                      ),
              ),
            );
          },
        );
  }
}

class _Documento {
  const _Documento(this.bytes, this.paginas);
  final Uint8List bytes;
  final List<Uint8List> paginas;
}

class _Boton extends StatelessWidget {
  const _Boton({required this.icono, required this.texto, required this.onTap});
  final IconData icono;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icono, size: 26),
              const SizedBox(height: 2),
              Text(texto, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ),
      );
}
