import 'package:material_ui/material_ui.dart';

import '../../../core/theme/barras_sistema.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/cerro.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fachada.dart';
import '../../../core/widgets/logo_app.dart';

/// Marco común de las pantallas de acceso (entrar, registro, recuperar y
/// estado de la cuenta): el cerro encendiéndose arriba y, sobre él, la hoja
/// con el formulario.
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

  /// Lo que va debajo del formulario (otras opciones, notas).
  final List<Widget> pie;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final arriba = MediaQuery.paddingOf(context).top;
    final portada = icono == null;
    final alto = (portada ? 400.0 : 300.0) + arriba;
    return Scaffold(
      backgroundColor: c.surface,
      extendBodyBehindAppBar: true,
      // La flecha de regresar la pone el AppBar solo (si hay a dónde volver).
      appBar: conVolver
          ? AppBar(backgroundColor: Colors.transparent, systemOverlayStyle: BarrasSistema.sobre(k.cielo))
          : null,
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: alto,
              width: double.infinity,
              child: ColoredBox(
                color: k.cielo,
                child: Stack(
                  children: [
                    // El sol (o la luna) en la esquina: nunca detrás del título.
                    Positioned(
                      right: 30,
                      top: arriba + 28,
                      child: Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(color: k.astro, shape: BoxShape.circle),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Cerro(progreso: portada ? 0.85 : 0.5, semilla: 27, alto: portada ? 226 : 160),
                    ),
                    if (portada)
                      Positioned(
                        left: 24,
                        right: 24,
                        top: arriba + 26,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const LogoApp(tamano: 62),
                            const SizedBox(height: 14),
                            Text(titulo, style: t.displayMedium?.copyWith(color: k.sobreCielo, height: 0.88)),
                          ],
                        ),
                      )
                    else
                      Positioned(
                        left: 24,
                        top: arriba + 76,
                        child: VentanaMarca(tam: 72, child: Icon(icono, size: 36)),
                      ),
                    // La hoja del formulario asoma con esquinas redondas.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: -1,
                      height: 34,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(24, 0, 24, 28)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!portada) ...[Text(titulo, style: t.displaySmall), const SizedBox(height: 8)],
                    Text(
                      subtitulo,
                      style: portada ? t.headlineSmall : t.bodyLarge?.copyWith(color: c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 22),
                    child,
                    ...pie,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opción secundaria: ícono, título, una línea de explicación y flecha. Para
/// «Crear cuenta», «Tengo un código», etc.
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
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: IconoAzulejo(icono, tamano: 48),
      title: Text(titulo),
      subtitle: Text(subtitulo),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

/// Aviso de error dentro de un formulario.
class AvisoError extends StatelessWidget {
  const AvisoError(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final tono = FachadaTheme.of(context).peligro;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Icon(Icons.error_rounded, color: tono.contenido),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(color: tono.contenido, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.only(top: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_rounded, size: 17, color: c.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}
