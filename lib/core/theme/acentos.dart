import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../preferencias/preferencias.dart';

/// Colores de la app. "Cristal" viene de fábrica; los demás se ganan como
/// premio al cumplir logros (ver features/metas/domain/premios.dart).
enum Acento {
  cristal('cristal', 'Cristal', Color(0xFF4FC3F7), Color(0xFF26C6DA), Color(0xFF38BDF8), Color(0xFF2DD4BF)),
  esmeralda('esmeralda', 'Esmeralda', Color(0xFF10B981), Color(0xFF84CC16), Color(0xFF34D399), Color(0xFFA3E635)),
  atardecer('atardecer', 'Atardecer', Color(0xFFF97316), Color(0xFFF43F5E), Color(0xFFFB923C), Color(0xFFFB7185)),
  violeta('violeta', 'Violeta', Color(0xFF8B5CF6), Color(0xFFEC4899), Color(0xFFA78BFA), Color(0xFFF472B6)),
  oro('oro', 'Oro', Color(0xFFEAB308), Color(0xFFF59E0B), Color(0xFFFACC15), Color(0xFFFBBF24)),
  oceano('oceano', 'Océano', Color(0xFF0891B2), Color(0xFF6366F1), Color(0xFF22D3EE), Color(0xFF818CF8)),
  rubi('rubi', 'Rubí', Color(0xFFDC2626), Color(0xFFDB2777), Color(0xFFF87171), Color(0xFFF472B6)),
  medianoche('medianoche', 'Medianoche', Color(0xFF4F46E5), Color(0xFF0EA5E9), Color(0xFF818CF8), Color(0xFF38BDF8)),
  aurora('aurora', 'Aurora', Color(0xFF0D9488), Color(0xFFA855F7), Color(0xFF2DD4BF), Color(0xFFC084FC)),
  menta('menta', 'Menta', Color(0xFF0D9488), Color(0xFF16A34A), Color(0xFF5EEAD4), Color(0xFF86EFAC)),
  coral('coral', 'Coral', Color(0xFFE85D5D), Color(0xFFF59E0B), Color(0xFFFF8A80), Color(0xFFFFC078)),
  lavanda('lavanda', 'Lavanda', Color(0xFF7C5CE0), Color(0xFF3B82F6), Color(0xFFC4B5FD), Color(0xFF93C5FD)),
  grafito('grafito', 'Grafito', Color(0xFF475569), Color(0xFF64748B), Color(0xFFCBD5E1), Color(0xFF94A3B8));

  const Acento(this.id, this.nombre, this.semilla, this.secundario, this.brillante, this.brillanteSecundario);

  final String id;
  final String nombre;

  /// Semilla del esquema claro y su acento.
  final Color semilla;
  final Color secundario;

  /// Colores vivos que se usan sobre el fondo azul noche (modo oscuro).
  final Color brillante;
  final Color brillanteSecundario;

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
