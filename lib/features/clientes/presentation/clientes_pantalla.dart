import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/moderno.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/clientes_repositorio.dart';
import '../domain/cliente.dart';

final _incluirArchivadosProvider =
    StreamProvider.family<List<Cliente>, bool>((ref, incluir) => ref
        .watch(clientesRepositorioProvider)
        .clientes(incluirArchivados: incluir));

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
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: Espacios.sobreBarra(context)),
        child: BotonFlotante(
          heroTag: 'fab_cliente',
          onPressed: () => context.push(Rutas.clienteNuevo),
          icono: Icons.person_add_alt_1_rounded,
          texto: 'Nuevo cliente',
        ),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
          child: Row(children: [
            Expanded(
              child: BarraBusqueda(
                pista: 'Buscar por nombre o teléfono',
                onChanged: (v) => setState(() => _consulta = v),
              ),
            ),
            const SizedBox(width: 4),
            IconButton.filledTonal(
              tooltip: _archivados ? 'Ocultar archivados' : 'Ver archivados',
              isSelected: _archivados,
              icon: Icon(_archivados ? Icons.inventory_2_rounded : Icons.inventory_2_outlined),
              onPressed: () => setState(() => _archivados = !_archivados),
            ),
          ]),
        ),
        Expanded(
          child: asincrono.when(
            loading: () => const ListaEsqueleto(),
            error: (e, _) => EstadoVacio(
                icono: Icons.cloud_off_rounded,
                titulo: 'No se pudieron cargar los clientes',
                mensaje: '$e'),
            data: (todos) {
              final lista = todos.where((c) => c.coincide(_consulta)).toList();
              if (lista.isEmpty) {
                return EstadoVacio(
                  icono: Icons.people_alt_rounded,
                  titulo: _consulta.isEmpty
                      ? 'Aún no tienes clientes'
                      : 'Sin resultados para "$_consulta"',
                  mensaje: _consulta.isEmpty
                      ? 'Registra al primero o agrégalo al hacer una cotización.'
                      : null,
                  accion: PrimaryButton(
                      expandido: false,
                      onPressed: () => context.push(Rutas.clienteNuevo),
                      icono: Icons.person_add_alt_1_rounded,
                      texto: 'Registrar cliente',
                    ),
                );
              }
              return ListView.separated(
                padding: EdgeInsets.fromLTRB(16, 4, 16, Espacios.finalDeLista(context, extra: 96)),
                itemCount: lista.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, indice) {
                  if (indice == 0) {
                    final t = Theme.of(context).textTheme;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                      child: Text(
                        lista.length == 1 ? '1 cliente' : '${lista.length} clientes',
                        style: t.labelLarge?.copyWith(color: esquema.onSurfaceVariant),
                      ),
                    );
                  }
                  final i = indice - 1;
                  final c = lista[i];
                  return EntradaEscalonada(
                    indice: i,
                    // Sin onTap en la tarjeta: su capa de toque taparía los
                    // botones de WhatsApp y Llamar.
                    child: GlassCard(
                      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                      child: Row(children: [
                        Expanded(
                          child: InkWell(
                            key: Key('cliente_fila_$i'),
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => context.push(Rutas.cliente(c.id)),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Row(children: [
                                HeroSuave(
                                  etiqueta: 'cliente_${c.id}',
                                  child: AvatarIniciales(c.nombre, tamano: 46),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c.nombre, style: Theme.of(context).textTheme.titleSmall),
                                      Text(
                                        c.archivado ? '${c.telefonoFormateado} · Archivado' : c.telefonoFormateado,
                                        style: TextStyle(color: esquema.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ),
                        if (c.telefono.isNotEmpty) ...[
                          IconButton(
                            tooltip: 'WhatsApp',
                            onPressed: () => Contacto.whatsApp(c.telefono),
                            icon: const Icon(Icons.chat_rounded),
                            color: const Color(0xFF25D366),
                          ),
                          IconButton(
                            tooltip: 'Llamar',
                            onPressed: () => Contacto.llamar(c.telefono),
                            icon: const Icon(Icons.call_rounded),
                            color: esquema.primary,
                          ),
                        ] else
                          Icon(Icons.chevron_right_rounded, color: esquema.onSurfaceVariant),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
