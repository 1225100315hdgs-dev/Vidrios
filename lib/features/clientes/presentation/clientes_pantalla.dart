import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/clientes_repositorio.dart';
import '../domain/cliente.dart';

final _incluirArchivadosProvider = StreamProvider.family<List<Cliente>, bool>(
  (ref, incluir) => ref.watch(clientesRepositorioProvider).clientes(incluirArchivados: incluir),
);

/// Pestaña "Clientes" dentro de Cotizaciones: libreta por letra, con búsqueda
/// por nombre o teléfono y opción de ver archivados.
class ClientesPantalla extends ConsumerStatefulWidget {
  const ClientesPantalla({super.key});

  @override
  ConsumerState<ClientesPantalla> createState() => ClientesEstado();
}

class ClientesEstado extends ConsumerState<ClientesPantalla> {
  String _consulta = '';
  bool _buscando = false;
  bool _archivados = false;

  /// Muestra o quita el campo de búsqueda (lo llama el botón del título).
  void alternarBusqueda() => setState(() {
    _buscando = !_buscando;
    if (!_buscando) _consulta = '';
  });

  static String _inicial(Cliente c) => c.nombre.isEmpty ? '' : Validadores.normalizar(c.nombre[0]).toUpperCase();

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(_incluirArchivadosProvider(_archivados));
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: !_buscando
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 6),
                    child: BarraBusqueda(
                      pista: 'Nombre o teléfono',
                      autofocus: true,
                      onChanged: (v) => setState(() => _consulta = v),
                    ),
                  ),
          ),
          Expanded(
            child: asincrono.when(
              loading: () => const ListaEsqueleto(),
              error: (e, _) => EstadoVacio(
                icono: Iconos.sinNube,
                titulo: 'No se pudieron cargar los clientes',
                mensaje: Fallo.mensajeDe(e),
              ),
              data: (todos) {
                final lista = todos.where((c) => c.coincide(_consulta)).toList();
                if (lista.isEmpty) {
                  return EstadoVacio(
                    icono: Iconos.clientes,
                    titulo: _consulta.isEmpty ? 'Aún no tienes clientes' : 'Sin resultados para "$_consulta"',
                    mensaje: _consulta.isEmpty ? 'Registra al primero o agrégalo al hacer una cotización.' : null,
                    accion: PrimaryButton(
                      expandido: false,
                      onPressed: () => context.push(Rutas.clienteNuevo),
                      icono: Iconos.agregarPersona,
                      texto: 'Registrar cliente',
                    ),
                  );
                }
                // Una hoja por letra, como en una libreta.
                final grupos = <String, List<(int, Cliente)>>{};
                for (final (i, c) in lista.indexed) {
                  (grupos[_inicial(c)] ??= []).add((i, c));
                }
                final letras = grupos.keys.toList();
                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    AppTheme.margen,
                    0,
                    AppTheme.margen,
                    Espacios.finalDeLista(context, extra: 40),
                  ),
                  itemCount: letras.length + 1,
                  itemBuilder: (context, indice) {
                    if (indice == 0) {
                      return Row(
                        children: [
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              lista.length == 1 ? '1 cliente' : '${lista.length} clientes',
                              style: t.bodyMedium?.copyWith(color: k.tenue),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _archivados = !_archivados),
                            child: Text(_archivados ? 'Ocultar archivados' : 'Ver archivados'),
                          ),
                        ],
                      );
                    }
                    final letra = letras[indice - 1];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            child: Text(letra, style: t.titleMedium?.copyWith(color: k.tenue)),
                          ),
                          HojaFilas(sangria: 72, hijos: [for (final (i, c) in grupos[letra]!) _FilaCliente(i, c)]),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Un cliente: sus iniciales, su teléfono y cómo contactarlo.
class _FilaCliente extends StatelessWidget {
  const _FilaCliente(this.i, this.c);
  final int i;
  final Cliente c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Los botones van fuera del InkWell para que el toque de la fila no los
    // tape.
    return Row(
      children: [
        Expanded(
          child: InkWell(
            key: Key('cliente_fila_$i'),
            onTap: () => context.push(Rutas.cliente(c.id)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 11, 4, 11),
              child: Row(
                children: [
                  HeroSuave(etiqueta: 'cliente_${c.id}', child: AvatarIniciales(c.nombre, tamano: 42)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.nombre, style: t.titleSmall?.copyWith(fontSize: 15.5)),
                        Text(
                          c.archivado ? '${c.telefonoFormateado}, archivado' : c.telefonoFormateado,
                          style: t.bodySmall?.copyWith(color: Showroom.of(context).tenue),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (c.telefono.isNotEmpty) ...[
          IconButton(
            tooltip: 'WhatsApp',
            onPressed: () => Avisos.abrir(context, Contacto.whatsApp(c.telefono)),
            icon: const Icon(Iconos.mensaje, size: 20),
          ),
          IconButton(
            tooltip: 'Llamar',
            onPressed: () => Avisos.abrir(context, Contacto.llamar(c.telefono)),
            icon: const Icon(Iconos.telefono, size: 20),
          ),
          const SizedBox(width: 6),
        ],
      ],
    );
  }
}
