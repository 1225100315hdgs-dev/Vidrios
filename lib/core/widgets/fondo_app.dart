import 'package:material_ui/material_ui.dart';

/// Fondo de las pantallas: el piso de la sala, claro de día y casi negro de
/// noche. Es un Material para que las filas de adentro muestren su resaltado
/// al tocarlas.
class FondoApp extends StatelessWidget {
  const FondoApp({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(color: Theme.of(context).colorScheme.surface, child: child);
}
