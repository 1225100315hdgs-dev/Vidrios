import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/fachada_theme.dart';
import 'bloque.dart';

/// Una cifra de la portada (por ejemplo "12" · "clientes").
class DatoPortada {
  const DatoPortada(this.valor, this.etiqueta, {this.icono});
  final String valor;
  final String etiqueta;
  final IconData? icono;

  /// La ventana se prende solo si hay algo que contar.
  bool get encendido => !RegExp(r'^\D*0+([.,]0+)?\D*$').hasMatch(valor) && valor.trim() != '—' && valor.isNotEmpty;
}

/// Portada de una sección: la fachada de su casa. Arriba el nombre en grande
/// sobre la pared, en medio las cifras dentro de sus ventanas (encendidas si
/// hay algo) y abajo, en el guardapolvo, qué es cada una.
class Portada extends StatelessWidget {
  const Portada({
    super.key,
    required this.icono,
    required this.titulo,
    this.subtitulo,
    this.datos = const [],
    this.accion,
    this.pintura,
  });

  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final List<DatoPortada> datos;
  final Widget? accion;

  /// Color de la casa; si no se da, siempre el mismo para el mismo ícono.
  final Pintura? pintura;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final p = pintura ?? Pintura.para(icono);
    final muro = p.muro(b), tinta = p.tinta(b);
    final conDatos = datos.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: muro,
            child: SobreMuro(
              fondo: muro,
              child: Padding(
                padding: EdgeInsets.fromLTRB(22, 22, 18, conDatos ? 0 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            titulo,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: t.headlineLarge?.copyWith(color: tinta),
                          ),
                        ),
                        const SizedBox(width: 12),
                        accion ?? Icon(icono, size: 30, color: tinta),
                      ],
                    ),
                    if (subtitulo != null && subtitulo!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitulo!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(color: tinta, fontWeight: FontWeight.w500),
                      ),
                    ],
                    if (conDatos) ...[
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          for (final (i, d) in datos.indexed) ...[
                            if (i > 0) const SizedBox(width: 12),
                            Expanded(child: _VentanaDato(d, tinta)),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Container(
            key: const Key('portada_guardapolvo'),
            color: p.zoclo(b),
            constraints: const BoxConstraints(minHeight: 18),
            padding: conDatos ? const EdgeInsets.fromLTRB(22, 10, 18, 13) : EdgeInsets.zero,
            child: conDatos
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, d) in datos.indexed) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            d.etiqueta,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: t.labelMedium?.copyWith(color: p.tintaZoclo(b), height: 1.2),
                          ),
                        ),
                      ],
                    ],
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

/// Ventana con una cifra adentro, apoyada en el guardapolvo.
class _VentanaDato extends StatelessWidget {
  const _VentanaDato(this.d, this.marco);
  final DatoPortada d;
  final Color marco;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final prendida = d.encendido;
    return Container(
      height: 74,
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      decoration: BoxDecoration(
        color: marco,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: prendida ? k.luz : k.vidrioApagado,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            d.valor,
            maxLines: 1,
            style: Theme.of(context).textTheme.headlineLarge
                ?.copyWith(color: prendida ? k.sobreLuz : AppPalette.cal, height: 1.05),
          ),
        ),
      ),
    );
  }
}

/// Barra de búsqueda: campo en píldora, alto para el pulgar.
class BarraBusqueda extends StatelessWidget {
  const BarraBusqueda({super.key, required this.onChanged, this.pista = 'Buscar', this.controller});
  final ValueChanged<String> onChanged;
  final String pista;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final borde = OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: pista,
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 18, right: 10),
          child: Icon(Icons.search_rounded, size: 24),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
        border: borde,
        enabledBorder: borde,
        focusedBorder: borde.copyWith(borderSide: BorderSide(color: k.tinta, width: 2.5)),
      ),
    );
  }
}

/// Transición compartida entre una lista y su detalle: la casita «vuela» de
/// la fila al encabezado de la siguiente pantalla. Usa la misma [etiqueta]
/// en los dos lados (por ejemplo `'cliente_<id>'`).
class HeroSuave extends StatelessWidget {
  const HeroSuave({super.key, required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: etiqueta,
      // Durante el vuelo la casita se escala dentro de su caja y conserva el
      // estilo de texto (sin el subrayado amarillo de Flutter).
      flightShuttleBuilder: (context, animacion, direccion, desde, hacia) {
        final destino = (direccion == HeroFlightDirection.push ? hacia : desde).widget as Hero;
        return Material(
          type: MaterialType.transparency,
          child: FittedBox(child: destino.child),
        );
      },
      child: child,
    );
  }
}

/// Barra de arriba pintada como la pared de la casa: se usa cuando debajo
/// sigue la fachada a todo lo ancho, para que sean una sola pared.
class BarraMuro extends StatelessWidget implements PreferredSizeWidget {
  const BarraMuro({super.key, required this.pintura, this.titulo, this.acciones = const []});

  final Pintura pintura;
  final String? titulo;
  final List<Widget> acciones;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final muro = pintura.muro(b), tinta = pintura.tinta(b);
    return SobreMuro(
      fondo: muro,
      child: AppBar(
        backgroundColor: muro,
        foregroundColor: tinta,
        title: titulo == null
            ? null
            : Text(titulo!, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: tinta)),
        actions: [...acciones, const SizedBox(width: 8)],
      ),
    );
  }
}
