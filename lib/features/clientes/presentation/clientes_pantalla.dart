import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/clientes_repositorio.dart';
import '../domain/cliente.dart';

final _incluirArchivadosProvider = StreamProvider.family<List<Cliente>, bool>(
  (ref, incluir) => ref.watch(clientesRepositorioProvider).clientes(incluirArchivados: incluir),
);

/// Pestaña "Clientes" dentro de Cotizaciones: búsqueda por nombre o
/// teléfono y opción de ver archivados.
class ClientesPantalla extends ConsumerStatefulWidget {
  const ClientesPantalla({super.key});

  @override
  ConsumerState<ClientesPantalla> createState() => _ClientesPantallaState();
}

class _ClientesPantallaState extends ConsumerState<ClientesPantalla> {
  String _consulta = '';
  bool _archivados = false;

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(_incluirArchivadosProvider(_archivados));
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Row(
              children: [
                Expanded(
                  child: BarraBusqueda(pista: 'Nombre o teléfono', onChanged: (v) => setState(() => _consulta = v)),
                ),
                const SizedBox(width: 8),
                BotonIcono(
                  tooltip: _archivados ? 'Ocultar archivados' : 'Ver archivados',
                  icono: _archivados ? Icons.unarchive_rounded : Icons.inventory_2_rounded,
                  onPressed: () => setState(() => _archivados = !_archivados),
                ),
                const SizedBox(width: 8),
                BotonIcono(
                  key: const Key('cliente_nuevo'),
                  tooltip: 'Nuevo cliente',
                  destacado: true,
                  icono: Icons.person_add_alt_1_rounded,
                  onPressed: () => context.push(Rutas.clienteNuevo),
                ),
              ],
            ),
          ),
          Expanded(
            child: asincrono.when(
              loading: () => const ListaEsqueleto(),
              error: (e, _) => EstadoVacio(
                icono: Icons.cloud_off_rounded,
                titulo: 'No se pudieron cargar los clientes',
                mensaje: '$e',
              ),
              data: (todos) {
                final lista = todos.where((c) => c.coincide(_consulta)).toList();
                if (lista.isEmpty) {
                  return EstadoVacio(
                    icono: Icons.people_alt_rounded,
                    titulo: _consulta.isEmpty ? 'Aún no tienes clientes' : 'Sin resultados para "$_consulta"',
                    mensaje: _consulta.isEmpty ? 'Registra al primero o agrégalo al hacer una cotización.' : null,
                    accion: PrimaryButton(
                      expandido: false,
                      onPressed: () => context.push(Rutas.clienteNuevo),
                      icono: Icons.person_add_alt_1_rounded,
                      texto: 'Registrar cliente',
                    ),
                  );
                }
                final t = Theme.of(context).textTheme;
                String inicial(Cliente c) => c.nombre.isEmpty ? '' : Validadores.normalizar(c.nombre[0]).toUpperCase();
                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(20, 6, 20, Espacios.finalDeLista(context, extra: 40)),
                  itemCount: lista.length + 1,
                  itemBuilder: (context, indice) {
                    if (indice == 0) {
                      return Text(
                        lista.length == 1 ? '1 cliente' : '${lista.length} clientes',
                        style: t.titleSmall?.copyWith(color: esquema.onSurfaceVariant),
                      );
                    }
                    final i = indice - 1;
                    final c = lista[i];
                    // La letra aparece cuando cambia, como en una libreta.
                    final conLetra = i == 0 || inicial(lista[i - 1]) != inicial(c);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (conLetra)
                          Padding(
                            padding: const EdgeInsets.only(top: 18, bottom: 2),
                            child: Text(inicial(c), style: t.headlineMedium),
                          ),
                        // Los botones van fuera del InkWell para que el toque de
                        // la fila no los tape.
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                key: Key('cliente_fila_$i'),
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => context.push(Rutas.cliente(c.id)),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                  child: Row(
                                    children: [
                                      HeroSuave(
                                        etiqueta: 'cliente_${c.id}',
                                        child: AvatarIniciales(c.nombre, tamano: 54),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(c.nombre, style: t.titleMedium),
                                            Text(
                                              c.archivado ? '${c.telefonoFormateado}, archivado' : c.telefonoFormateado,
                                              style: t.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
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
                                onPressed: () => Contacto.whatsApp(c.telefono),
                                icon: const Icon(Icons.chat_rounded),
                              ),
                              IconButton(
                                tooltip: 'Llamar',
                                onPressed: () => Contacto.llamar(c.telefono),
                                icon: const Icon(Icons.call_rounded),
                              ),
                            ],
                          ],
                        ),
                      ],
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
