import 'package:flutter/services.dart';

/// Largo máximo de lo que se escribe, igual que en `firestore.rules`. Sin
/// esto, un texto muy largo se dejaba escribir y al guardar el servidor lo
/// rechazaba con «No tienes permiso».
List<TextInputFormatter> hasta(int caracteres) => [LengthLimitingTextInputFormatter(caracteres)];
