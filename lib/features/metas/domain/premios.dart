import '../../../core/theme/acentos.dart';
import 'metas.dart';

enum TipoPremio { color, vidrin, trofeo }

/// Algo que se gana al cumplir un logro o la meta del mes: un color nuevo
/// para la app, un accesorio para Vidrín o un trofeo para la vitrina.
class Premio {
  const Premio({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.tipo,
    required this.logroId,
    this.acento,
    this.accesorio,
  });

  final String id;
  final String titulo;
  final String descripcion;
  final TipoPremio tipo;

  /// Logro que lo desbloquea ('meta' = cumplir la meta del mes).
  final String logroId;
  final Acento? acento;
  final AccesorioVidrin? accesorio;
}

/// Estado de un premio para la pantalla.
enum EstadoPremio { bloqueado, porAbrir, abierto }

class Premios {
  Premios._();

  static const catalogo = [
    Premio(
      id: 'color_esmeralda',
      titulo: 'Color Esmeralda',
      descripcion: 'Pinta tu app de verde esmeralda.',
      tipo: TipoPremio.color,
      logroId: 'primera',
      acento: Acento.esmeralda,
    ),
    Premio(
      id: 'vidrin_casco',
      titulo: 'Casco de obra',
      descripcion: 'Vidrín se pone su casco para ir a instalar.',
      tipo: TipoPremio.vidrin,
      logroId: 'diez',
      accesorio: AccesorioVidrin.casco,
    ),
    Premio(
      id: 'color_atardecer',
      titulo: 'Color Atardecer',
      descripcion: 'Naranja y rosa para celebrar tu primera venta.',
      tipo: TipoPremio.color,
      logroId: 'venta',
      acento: Acento.atardecer,
    ),
    Premio(
      id: 'vidrin_lentes',
      titulo: 'Lentes de sol',
      descripcion: 'Vidrín con lentes, por estar en racha.',
      tipo: TipoPremio.vidrin,
      logroId: 'racha3',
      accesorio: AccesorioVidrin.lentes,
    ),
    Premio(
      id: 'color_violeta',
      titulo: 'Color Violeta',
      descripcion: 'Violeta y rosa por tener 10 clientes.',
      tipo: TipoPremio.color,
      logroId: 'clientes',
      acento: Acento.violeta,
    ),
    Premio(
      id: 'vidrin_corona',
      titulo: 'Corona de Vidrín',
      descripcion: 'Por cumplir tu meta de ventas del mes.',
      tipo: TipoPremio.vidrin,
      logroId: 'meta',
      accesorio: AccesorioVidrin.corona,
    ),
    Premio(
      id: 'color_oro',
      titulo: 'Color Oro',
      descripcion: 'El color de los mejores: 10 cotizaciones aprobadas.',
      tipo: TipoPremio.color,
      logroId: 'cierres',
      acento: Acento.oro,
    ),
    Premio(
      id: 'vidrin_gorra',
      titulo: 'Gorra de la vidriería',
      descripcion: 'Vidrín estrena gorra por cumplir el reto del día.',
      tipo: TipoPremio.vidrin,
      logroId: 'reto',
      accesorio: AccesorioVidrin.gorra,
    ),
    Premio(
      id: 'vidrin_mono',
      titulo: 'Moño elegante',
      descripcion: 'Vidrín se arregla para atender a tus clientes fieles.',
      tipo: TipoPremio.vidrin,
      logroId: 'fieles',
      accesorio: AccesorioVidrin.mono,
    ),
    Premio(
      id: 'vidrin_medalla',
      titulo: 'Medalla de oro',
      descripcion: 'Por cerrar una venta de \$10,000 o más.',
      tipo: TipoPremio.vidrin,
      logroId: 'ticket',
      accesorio: AccesorioVidrin.medalla,
    ),
    Premio(
      id: 'color_oceano',
      titulo: 'Color Océano',
      descripcion: 'Turquesa e índigo por llegar a 50 cotizaciones.',
      tipo: TipoPremio.color,
      logroId: 'cincuenta',
      acento: Acento.oceano,
    ),
    Premio(
      id: 'vidrin_audifonos',
      titulo: 'Audífonos',
      descripcion: 'Música para un mes de 20 cotizaciones.',
      tipo: TipoPremio.vidrin,
      logroId: 'mes20',
      accesorio: AccesorioVidrin.audifonos,
    ),
    Premio(
      id: 'color_medianoche',
      titulo: 'Color Medianoche',
      descripcion: 'Índigo profundo para un vendedor estrella.',
      tipo: TipoPremio.color,
      logroId: 'cierres25',
      acento: Acento.medianoche,
    ),
    Premio(
      id: 'color_aurora',
      titulo: 'Color Aurora',
      descripcion: 'Verde y violeta por cotizar 30 días seguidos.',
      tipo: TipoPremio.color,
      logroId: 'racha30',
      acento: Acento.aurora,
    ),
    Premio(
      id: 'color_rubi',
      titulo: 'Color Rubí',
      descripcion: 'El color de las leyendas: 100 cotizaciones.',
      tipo: TipoPremio.color,
      logroId: 'cien',
      acento: Acento.rubi,
    ),
  ];

  /// Trofeo que se gana cada mes que se cumple la meta.
  static Premio trofeoDelMes(DateTime mes) => Premio(
    id: 'trofeo_${Metas.claveMes(mes)}',
    titulo: 'Trofeo de ${Metas.nombreMes(mes)} ${mes.year}',
    descripcion: 'Cumpliste tu meta de ventas de ${Metas.nombreMes(mes)}. ¡Va a tu vitrina!',
    tipo: TipoPremio.trofeo,
    logroId: 'meta',
  );

  /// Nombre del trofeo a partir de su id ('trofeo_2026-12').
  static String? nombreTrofeo(String id) {
    final m = RegExp(r'^trofeo_(\d{4})-(\d{2})$').firstMatch(id);
    if (m == null) return null;
    final fecha = DateTime(int.parse(m.group(1)!), int.parse(m.group(2)!));
    return '${Metas.nombreMes(fecha)} ${fecha.year}';
  }

  /// Un premio queda abierto para siempre. Si aún no se abre, está "por
  /// abrir" mientras su logro esté cumplido.
  static EstadoPremio estado(Premio p, List<Logro> logros, Set<String> abiertos) {
    if (abiertos.contains(p.id)) return EstadoPremio.abierto;
    final logro = logros.where((l) => l.id == p.logroId).firstOrNull;
    return (logro?.logrado ?? false) ? EstadoPremio.porAbrir : EstadoPremio.bloqueado;
  }

  /// Premios ganados que faltan por abrir (incluye el trofeo del mes).
  static List<Premio> porAbrir(List<Logro> logros, Set<String> abiertos, DateTime ahora) => [
    for (final p in catalogo)
      if (estado(p, logros, abiertos) == EstadoPremio.porAbrir) p,
    if (logros.any((l) => l.id == 'meta' && l.logrado) && !abiertos.contains(trofeoDelMes(ahora).id))
      trofeoDelMes(ahora),
  ];

  /// El siguiente premio por ganar (el primero bloqueado), con su logro.
  static ({Premio premio, Logro logro})? siguiente(List<Logro> logros, Set<String> abiertos) {
    for (final p in catalogo) {
      if (estado(p, logros, abiertos) != EstadoPremio.bloqueado) continue;
      final l = logros.where((l) => l.id == p.logroId).firstOrNull;
      if (l != null) return (premio: p, logro: l);
    }
    return null;
  }

  /// Colores que ya se pueden usar: los gratuitos y los ganados.
  static List<Acento> coloresDisponibles(Set<String> abiertos) => [
    ...Acento.gratis,
    for (final p in catalogo)
      if (p.acento != null && abiertos.contains(p.id)) p.acento!,
  ];

  /// Accesorios de Vidrín que ya se pueden usar.
  static List<AccesorioVidrin> accesoriosDisponibles(Set<String> abiertos) => [
    AccesorioVidrin.ninguno,
    for (final p in catalogo)
      if (p.accesorio != null && abiertos.contains(p.id)) p.accesorio!,
  ];

  /// Trofeos ganados, del más nuevo al más viejo.
  static List<String> trofeos(Set<String> abiertos) =>
      abiertos.where((id) => id.startsWith('trofeo_')).toList()..sort((a, b) => b.compareTo(a));

  /// Premio que desbloquea un color (null si es gratis).
  static Premio? premioDeColor(Acento a) => catalogo.where((p) => p.acento == a).firstOrNull;
}
