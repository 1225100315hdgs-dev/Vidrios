import 'package:material_ui/material_ui.dart';

import 'fachada.dart';

/// Logotipo: la ventana encendida con su cruceta. Se dibuja con código, así
/// se ve nítida a cualquier tamaño.
class LogoApp extends StatelessWidget {
  const LogoApp({super.key, this.tamano = 120, this.marco});

  final double tamano;
  final Color? marco;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logotipo de Vidrín Cotiza',
    image: true,
    child: VentanaMarca(tam: tamano, marco: marco),
  );
}
