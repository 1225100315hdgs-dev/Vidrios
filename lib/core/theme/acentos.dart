import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../preferencias/preferencias.dart';
import 'app_palette.dart';

/// Colores del vidrio para toda la app. El verde cristal viene de fábrica;
/// otros se ganan como premio al cumplir logros (ver
/// features/metas/domain/premios.dart). Los `id` no cambian entre versiones:
/// así cada quien conserva los colores que ya ganó.
enum Acento {
  cristal('cristal', Tinte.cristal),
  esmeralda('esmeralda', Tinte.esmeralda),
  atardecer('atardecer', Tinte.ambar),
  violeta('violeta', Tinte.violeta),
  oro('oro', Tinte.dorado),
  oceano('oceano', Tinte.mar),
  rubi('rubi', Tinte.rubi),
  medianoche('medianoche', Tinte.medianoche),
  aurora('aurora', Tinte.turquesa),
  menta('menta', Tinte.azul),
  coral('coral', Tinte.rosa),
  lavanda('lavanda', Tinte.lavanda),
  grafito('grafito', Tinte.humo);

  const Acento(this.id, this.tinte);

  final String id;
  final Tinte tinte;

  String get nombre => tinte.nombre;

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
