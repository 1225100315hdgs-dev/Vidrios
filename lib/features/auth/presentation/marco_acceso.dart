import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/logo_app.dart';
import '../../../core/widgets/sala.dart';

/// Marco común de las pantallas de acceso (entrar, registro, recuperar y
/// estado de la cuenta). La de entrar abre con la sala de la vidriería; las
/// demás, con su ícono grabado en una hoja de vidrio.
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

  /// Si es null se muestran el logotipo de la app y la sala.
  final IconData? icono;

  /// Muestra la flecha para regresar.
  final bool conVolver;

  /// Lo que va debajo del formulario (otras opciones, notas).
  final List<Widget> pie;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final arriba = MediaQuery.paddingOf(context).top;
    final portada = icono == null;
    return Scaffold(
      extendBodyBehindAppBar: true,
      // La flecha de regresar la pone el AppBar solo (si hay a dónde volver).
      appBar: conVolver ? AppBar(backgroundColor: Colors.transparent) : null,
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (portada)
              SalaVidrio(
                arriba: arriba + 22,
                espacio: 26,
                encima: Row(
                  children: [
                    const LogoApp(tamano: 50),
                    const SizedBox(width: 13),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(titulo, style: t.headlineLarge),
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(height: arriba + (conVolver ? 52 : 28)),
            Padding(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(24, 0, 24, 28)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!portada) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: VidrioGrabado(icono: icono!, tam: 132),
                      ),
                      Text(titulo, style: t.headlineLarge),
                      const SizedBox(height: 4),
                    ],
                    Text(subtitulo, style: portada ? t.titleMedium : t.bodyMedium?.copyWith(color: k.tenue)),
                    SizedBox(height: portada ? 16 : 22),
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
      onTap: onTap,
      leading: Icon(icono),
      title: Text(titulo),
      subtitle: Text(subtitulo),
      trailing: Icon(Iconos.derecha, size: 18, color: Showroom.of(context).tenue),
    ),
  );
}

/// Aviso de error dentro de un formulario.
class AvisoError extends StatelessWidget {
  const AvisoError(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final tono = Showroom.of(context).peligro;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 13),
      decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(AppTheme.radio)),
      child: Row(
        children: [
          Icon(Iconos.alerta, size: 20, color: tono.contenido),
          const SizedBox(width: 12),
          Expanded(
            child: Text(texto, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: tono.contenido)),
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
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Iconos.candado, size: 17, color: k.tenue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: t.bodySmall?.copyWith(color: k.tenue)),
          ),
        ],
      ),
    );
  }
}
