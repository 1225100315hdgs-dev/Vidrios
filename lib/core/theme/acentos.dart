import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../preferencias/preferencias.dart';
import 'app_palette.dart';

/// Pinturas para la app («Pinta tu fachada»). Bugambilia viene de fábrica;
/// las demás se ganan como premio al cumplir logros (ver
/// features/metas/domain/premios.dart). Los `id` no cambian entre versiones:
/// así cada quien conserva los colores que ya ganó.
enum Acento {
  cristal('cristal', Pintura.bugambilia),
  esmeralda('esmeralda', Pintura.nopal),
  atardecer('atardecer', Pintura.oxido),
  violeta('violeta', Pintura.jacaranda),
  oro('oro', Pintura.cempasuchil),
  oceano('oceano', Pintura.anil),
  rubi('rubi', Pintura.granada),
  medianoche('medianoche', Pintura.medianoche),
  aurora('aurora', Pintura.turquesa),
  menta('menta', Pintura.agua),
  coral('coral', Pintura.cantera),
  lavanda('lavanda', Pintura.lavanda),
  grafito('grafito', Pintura.obsidiana);

  const Acento(this.id, this.pintura);

  final String id;

  /// Pared y guardapolvo que pinta en toda la app.
  final Pintura pintura;

  String get nombre => pintura.nombre;

  /// Colores que cualquiera puede usar desde Ajustes › Apariencia. Los
  /// demás se ganan como premio.
  static const gratis = [cristal, menta, coral, lavanda, grafito];

  static Acento desdeId(String? id) => Acento.values.firstWhere((a) => a.id == id, orElse: () => Acento.cristal);
}

/// Lo que se le puede poner a Vidrín (también son premios).
enum AccesorioVidrin {
  ninguno('ninguno', 'Sin accesorio'),
  casco('casco', 'Casco de obra'),
  lentes('lentes', 'Lentes de sol'),
  corona('corona', 'Corona'),
  gorra('gorra', 'Gorra'),
  mono('mono', 'Moño'),
  audifonos('audifonos', 'Audífonos'),
  medalla('medalla', 'Medalla');

  const AccesorioVidrin(this.id, this.nombre);
  final String id;
  final String nombre;

  static AccesorioVidrin desdeId(String? id) =>
      AccesorioVidrin.values.firstWhere((a) => a.id == id, orElse: () => AccesorioVidrin.ninguno);
}

/// Datos de personalización que viajan en el tema, para que cualquier
/// widget (como el dibujo de Vidrín) los lea sin depender de Riverpod.
@immutable
class PersonalizacionTema extends ThemeExtension<PersonalizacionTema> {
  const PersonalizacionTema({this.accesorio = AccesorioVidrin.ninguno});

  final AccesorioVidrin accesorio;

  static AccesorioVidrin accesorioDe(BuildContext context) =>
      Theme.of(context).extension<PersonalizacionTema>()?.accesorio ?? AccesorioVidrin.ninguno;

  @override
  PersonalizacionTema copyWith({AccesorioVidrin? accesorio}) =>
      PersonalizacionTema(accesorio: accesorio ?? this.accesorio);

  @override
  PersonalizacionTema lerp(ThemeExtension<PersonalizacionTema>? other, double t) =>
      other is PersonalizacionTema && t >= 0.5 ? other : this;
}

/// Color elegido (guardado en este teléfono).
class AcentoNotifier extends Notifier<Acento> {
  static const clave = 'acento_app';

  @override
  Acento build() => Acento.desdeId(ref.watch(preferenciasProvider)?.getString(clave));

  Future<void> cambiar(Acento a) async {
    state = a;
    await ref.read(preferenciasProvider)?.setString(clave, a.id);
  }
}

final acentoProvider = NotifierProvider<AcentoNotifier, Acento>(AcentoNotifier.new);

/// Accesorio de Vidrín elegido (guardado en este teléfono).
class AccesorioNotifier extends Notifier<AccesorioVidrin> {
  static const clave = 'accesorio_vidrin';

  @override
  AccesorioVidrin build() => AccesorioVidrin.desdeId(ref.watch(preferenciasProvider)?.getString(clave));

  Future<void> cambiar(AccesorioVidrin a) async {
    state = a;
    await ref.read(preferenciasProvider)?.setString(clave, a.id);
  }
}

final accesorioVidrinProvider = NotifierProvider<AccesorioNotifier, AccesorioVidrin>(AccesorioNotifier.new);
