import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/logo_app.dart';
import '../../../core/widgets/prisma.dart';

/// Marco común de las pantallas de acceso (entrar, registro, recuperar y
/// estado de la cuenta): fondo de cristal con luces, un protagonista arriba
/// (logo o ícono con halo del prisma), título con su barrita de luz y el
/// formulario dentro de una tarjeta de vidrio desenfocada.
class MarcoAcceso extends StatelessWidget {
  const MarcoAcceso({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.child,
    this.icono,
    this.conVolver = false,
    this.pie = const [],
  });

  final String titulo;
  final String subtitulo;
  final Widget child;

  /// Si es null se muestra el logotipo de la app.
  final IconData? icono;

  /// Muestra la flecha para regresar.
  final bool conVolver;

  /// Lo que va debajo de la tarjeta (otras opciones, notas).
  final List<Widget> pie;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return FondoCristal(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // La flecha de regresar la pone el AppBar solo (si hay a dónde volver).
        appBar: conVolver ? AppBar() : null,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(24, 8, 24, 24)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: _Halo(icono: icono)),
                    const SizedBox(height: 18),
                    Text(
                      titulo,
                      textAlign: TextAlign.center,
                      style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 8),
                    const Center(child: LineaPrisma(ancho: 40)),
                    const SizedBox(height: 10),
                    Text(
                      subtitulo,
                      textAlign: TextAlign.center,
                      style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 22),
                    GlassCard(
                      desenfocar: true,
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                      child: child,
                    ),
                    ...pie,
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

/// Logo o ícono con un halo de los colores del prisma detrás.
class _Halo extends StatelessWidget {
  const _Halo({this.icono});

  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final tam = icono == null ? 104.0 : 84.0;
    return Container(
      width: tam + 16,
      height: tam + 16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: prismaColores[0].withValues(alpha: 0.35), blurRadius: 40, spreadRadius: 2),
          BoxShadow(color: prismaColores[2].withValues(alpha: 0.25), blurRadius: 60, offset: const Offset(10, 14)),
        ],
      ),
      child: icono == null
          ? LogoApp(tamano: tam)
          : Container(
              width: tam,
              height: tam,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: degradadoPrisma(inicio: Alignment.topLeft, fin: Alignment.bottomRight),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
              ),
              child: Icon(icono, size: tam * 0.46, color: Colors.white),
            ),
    );
  }
}

/// Opción secundaria en tarjeta de vidrio: ícono de color, título, una línea
/// de explicación y flecha. Para «Crear cuenta», «Tengo un código», etc.
class OpcionAcceso extends StatelessWidget {
  const OpcionAcceso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(children: [
          IconoTintado(icono),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: t.titleSmall),
              Text(subtitulo, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: c.onSurfaceVariant),
        ]),
      ),
    );
  }
}

/// Aviso de error dentro de un formulario.
class AvisoError extends StatelessWidget {
  const AvisoError(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        Icon(Icons.error_outline_rounded, color: c.onErrorContainer),
        const SizedBox(width: 8),
        Expanded(child: Text(texto, style: TextStyle(color: c.onErrorContainer))),
      ]),
    );
  }
}

/// Nota de confianza con candado, al pie de las pantallas de acceso.
class NotaSegura extends StatelessWidget {
  const NotaSegura(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_rounded, size: 14, color: c.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text(texto, textAlign: TextAlign.center, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
