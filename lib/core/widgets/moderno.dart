import 'package:material_ui/material_ui.dart';

import '../theme/cristal_theme.dart';
import 'glass_card.dart';
import 'prisma.dart';

/// Piezas del estilo moderno que comparten todas las pantallas: encabezado
/// con degradado y cifras, mosaicos de acceso y la paleta de colores vivos
/// para íconos y avatares.

/// Colores vivos (claro → oscuro) para íconos y avatares. Se ven bien sobre
/// el fondo azul noche y sobre el fondo claro.
const paletaViva = <List<Color>>[
  [Color(0xFF38BDF8), Color(0xFF0284C7)],
  [Color(0xFF2DD4BF), Color(0xFF0D9488)],
  [Color(0xFFA78BFA), Color(0xFF7C3AED)],
  [Color(0xFFF472B6), Color(0xFFDB2777)],
  [Color(0xFFFBBF24), Color(0xFFD97706)],
  [Color(0xFF34D399), Color(0xFF059669)],
  [Color(0xFFFB923C), Color(0xFFEA580C)],
  [Color(0xFF818CF8), Color(0xFF4F46E5)],
];

/// Color estable para un texto o un ícono (siempre le toca el mismo).
List<Color> coloresPara(Object clave) {
  final n = switch (clave) {
    IconData i => i.codePoint,
    String s => s.trim().toLowerCase().codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x7fffffff),
    _ => clave.hashCode,
  };
  return paletaViva[n % paletaViva.length];
}

/// Un color de la paleta que se lee bien en el tema actual.
Color colorVivo(BuildContext context, Object clave) {
  final par = coloresPara(clave);
  return Theme.of(context).brightness == Brightness.dark ? par.first : par.last;
}

/// Una cifra del encabezado (por ejemplo "12" · "clientes").
class DatoHero {
  const DatoHero(this.valor, this.etiqueta, {this.icono});
  final String valor;
  final String etiqueta;
  final IconData? icono;
}

/// Encabezado con degradado de la app: ícono, título, una línea de contexto
/// y hasta tres cifras. Va arriba de las listas principales.
class EncabezadoHero extends StatelessWidget {
  const EncabezadoHero({
    super.key,
    required this.icono,
    required this.titulo,
    this.subtitulo,
    this.datos = const [],
    this.accion,
  });

  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final List<DatoHero> datos;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    return GlassCard(
      degradado: k.encabezado,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          // Haces del prisma y círculos de luz detrás, como reflejos en el vidrio.
          // Aurora: dos resplandores de color (cielo arriba, lavanda abajo)
          // que le dan profundidad al degradado.
          Positioned(
            left: -60,
            top: -70,
            child: IgnorePointer(child: _Resplandor(color: prismaColores[0], tam: 200)),
          ),
          Positioned(
            right: -50,
            bottom: -80,
            child: IgnorePointer(child: _Resplandor(color: prismaColores[2], tam: 190)),
          ),
          const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: PintorPrisma()))),
          Positioned(right: -30, top: -40, child: _Luz(tam: 140, color: sobre.withValues(alpha: 0.10))),
          Positioned(left: -20, bottom: -50, child: _Luz(tam: 110, color: sobre.withValues(alpha: 0.06))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: sobre.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: sobre.withValues(alpha: 0.2)),
                      ),
                      child: Icon(icono, color: sobre),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: t.titleLarge?.copyWith(
                              color: sobre,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(top: 3, bottom: 3),
                            child: LineaPrisma(key: Key('hero_prisma'), ancho: 26),
                          ),
                          if (subtitulo != null && subtitulo!.isNotEmpty)
                            Text(
                              subtitulo!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(color: sobre.withValues(alpha: 0.85)),
                            ),
                        ],
                      ),
                    ),
                    ?accion,
                  ],
                ),
                if (datos.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (var i = 0; i < datos.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: _Cifra(datos[i], sobre)),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Luz extends StatelessWidget {
  const _Luz({required this.tam, required this.color});
  final double tam;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: tam,
      height: tam,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    ),
  );
}

class _Cifra extends StatelessWidget {
  const _Cifra(this.d, this.sobre);
  final DatoHero d;
  final Color sobre;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: sobre.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: sobre.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              d.valor,
              style: t.titleMedium?.copyWith(color: sobre, fontWeight: FontWeight.w800),
            ),
          ),
          Row(
            children: [
              if (d.icono != null) ...[
                Icon(d.icono, size: 12, color: sobre.withValues(alpha: 0.85)),
                const SizedBox(width: 3),
              ],
              Expanded(
                child: Text(
                  d.etiqueta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelSmall?.copyWith(color: sobre.withValues(alpha: 0.85)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mosaico grande para menús (Ajustes, Herramientas): ícono de color,
/// título y una línea.
class MosaicoAcceso extends StatelessWidget {
  const MosaicoAcceso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.onTap,
    this.subtitulo,
    this.color,
  });

  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final base = color ?? colorVivo(context, icono);
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [base, Color.lerp(base, Colors.black, 0.25)!],
                    ),
                    boxShadow: [
                      BoxShadow(color: base.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Icon(icono, color: Colors.white, size: 22),
                ),
                const SizedBox(height: 10),
                Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                if (subtitulo != null)
                  Text(
                    subtitulo!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuadrícula de [MosaicoAcceso] que se acomoda al ancho (2 a 4 columnas).
class CuadriculaMosaicos extends StatelessWidget {
  const CuadriculaMosaicos({super.key, required this.hijos});
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caja) {
      final columnas = (caja.maxWidth / 170).floor().clamp(2, 4);
      final ancho = (caja.maxWidth - (columnas - 1) * 10) / columnas;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (final h in hijos) SizedBox(width: ancho, child: h)],
      );
    },
  );
}

/// Barra de búsqueda redonda de vidrio.
class BarraBusqueda extends StatelessWidget {
  const BarraBusqueda({super.key, required this.onChanged, this.pista = 'Buscar', this.controller});
  final ValueChanged<String> onChanged;
  final String pista;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: pista,
        prefixIcon: const Icon(Icons.search_rounded),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: c.outlineVariant.withValues(alpha: 0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: c.primary, width: 2),
        ),
      ),
    );
  }
}


/// Transición compartida entre una lista y su detalle: el avatar «vuela» de
/// la tarjeta al encabezado de la siguiente pantalla. Usa la misma [etiqueta]
/// en los dos lados (por ejemplo `'cliente_<id>'`).
class HeroSuave extends StatelessWidget {
  const HeroSuave({super.key, required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: etiqueta,
      // Durante el vuelo el avatar se escala dentro de su caja y conserva el
      // estilo de texto (sin el subrayado amarillo de Flutter).
      flightShuttleBuilder: (context, animacion, direccion, desde, hacia) {
        final destino = (direccion == HeroFlightDirection.push ? hacia : desde).widget as Hero;
        return Material(type: MaterialType.transparency, child: FittedBox(child: destino.child));
      },
      child: child,
    );
  }
}


/// Resplandor de color difuminado (degradado radial, sin desenfoque caro).
class _Resplandor extends StatelessWidget {
  const _Resplandor({required this.color, required this.tam});

  final Color color;
  final double tam;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tam,
      height: tam,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color.withValues(alpha: 0.38), color.withValues(alpha: 0)]),
      ),
    );
  }
}

/// Ícono protagonista dentro de un círculo con el degradado del prisma y un
/// halo de luz detrás. Para portadas de herramientas y estados especiales.
class HaloPrisma extends StatelessWidget {
  const HaloPrisma(this.icono, {super.key, this.tam = 76});

  final IconData icono;
  final double tam;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tam,
      height: tam,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: degradadoPrisma(inicio: Alignment.topLeft, fin: Alignment.bottomRight),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(color: prismaColores[0].withValues(alpha: 0.35), blurRadius: 28, spreadRadius: 1),
          BoxShadow(color: prismaColores[2].withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(8, 12)),
        ],
      ),
      child: Icon(icono, size: tam * 0.46, color: Colors.white),
    );
  }
}

/// Barra de avance con el degradado del prisma (0 a 1), animada.
class BarraProgresoPrisma extends StatelessWidget {
  const BarraProgresoPrisma({super.key, required this.valor, this.alto = 8});

  final double valor;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final v = valor.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()} %',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(alto),
        child: Container(
          height: alto,
          color: c.surfaceContainerHighest,
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: v),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            builder: (context, x, _) => FractionallySizedBox(
              widthFactor: x,
              child: DecoratedBox(decoration: BoxDecoration(gradient: degradadoPrisma())),
            ),
          ),
        ),
      ),
    );
  }
}
