import '../../../core/utilidades/fechas.dart';

// ProcesadorFoto y FotoPreparada se comparten con las fotos de medidas.
export '../../presupuestos/domain/procesador_foto.dart';

/// Trabajo realizado de la galería (foto de antes y de después).
/// negocios/{n}/trabajos/{id} guarda solo miniaturas; las fotos completas
/// van en trabajos/{id}/fotos/{antes|despues} y se leen al abrir el detalle.
class Trabajo {
  const Trabajo({
    required this.id,
    required this.titulo,
    this.descripcion = '',
    this.clienteNombre = '',
    required this.fecha,
    required this.miniAntes,
    required this.miniDespues,
    required this.creadoPor,
    this.creadoPorNombre = '',
  });

  final String id;
  final String titulo;
  final String descripcion;
  final String clienteNombre;
  final DateTime fecha;

  /// Miniaturas JPEG en Base64 (≤ 40 KB cada una).
  final String miniAntes;
  final String miniDespues;
  final String creadoPor;
  final String creadoPorNombre;

  factory Trabajo.desdeMapa(String id, Map<String, dynamic> m) => Trabajo(
        id: id,
        titulo: Leer.texto(m['titulo']),
        descripcion: Leer.texto(m['descripcion']),
        clienteNombre: Leer.texto(m['clienteNombre']),
        fecha: Fechas.leerOAhora(m['fecha']),
        miniAntes: Leer.texto(m['miniAntes']),
        miniDespues: Leer.texto(m['miniDespues']),
        creadoPor: Leer.texto(m['creadoPor']),
        creadoPorNombre: Leer.texto(m['creadoPorNombre']),
      );
}
