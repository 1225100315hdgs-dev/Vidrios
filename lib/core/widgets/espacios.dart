import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Espacios para que nada quede debajo de la barra inferior flotante (la
/// cápsula de navegación) ni de la barra de gestos/botones del sistema.
///
/// En las pestañas principales el Scaffold usa `extendBody`, así que el
/// contenido pasa por detrás de la cápsula y `MediaQuery.padding.bottom` es la
/// altura de toda la barra. Fuera de las pestañas es solo la barra del sistema.
class Espacios {
  Espacios._();

  /// [base] más lo que tapa abajo (barra del sistema o cápsula). Dentro de un
  /// SafeArea o de un Scaffold con barra inferior vale cero, así que nunca se
  /// suma dos veces.
  static EdgeInsets lista(BuildContext context, EdgeInsets base) =>
      base + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom);

  /// Relleno inferior para una lista: lo que tapa la barra + [extra].
  static double finalDeLista(BuildContext context, {double extra = 16}) => MediaQuery.paddingOf(context).bottom + extra;

  /// Lo que hay que subir un botón flotante (FAB) para que quede arriba de
  /// la cápsula. El Scaffold ya respeta la barra del sistema (viewPadding),
  /// pero no la cápsula.
  static double sobreBarra(BuildContext context) =>
      math.max(0, MediaQuery.paddingOf(context).bottom - MediaQuery.viewPaddingOf(context).bottom);

  /// Cuánto creció la letra en los ajustes del teléfono (1 = normal, 1.8 como
  /// máximo). Lo usan las cajas de alto fijo para crecer junto con su texto.
  static double escala(BuildContext context) => (MediaQuery.textScalerOf(context).scale(100) / 100).clamp(1.0, 1.8);
}
