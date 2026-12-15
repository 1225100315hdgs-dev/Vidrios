import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferencias/preferencias.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../domain/ia.dart';
import 'servicio_ia.dart';

class MensajeVidrin {
  const MensajeVidrin(this.deUsuario, this.texto, {this.error = false});
  final bool deUsuario;
  final String texto;
  final bool error;
}

class ConversacionEstado {
  const ConversacionEstado({this.mensajes = const [], this.respondiendo = false});
  final List<MensajeVidrin> mensajes;
  final bool respondiendo;

  /// Vidrín está "hablando" mientras llega texto, "pensando" antes.
  bool get escribiendo =>
      respondiendo && mensajes.isNotEmpty && mensajes.last.texto.isNotEmpty;
}

/// La conversación con Vidrín vive aquí (no en la pantalla), así que no se
/// pierde al cerrar y volver a abrir su ventana.
class ConversacionVidrin extends Notifier<ConversacionEstado> {
  ChatIA? _chat;

  @override
  ConversacionEstado build() => const ConversacionEstado();

  void reiniciar() {
    if (state.respondiendo) return;
    _chat = null;
    state = const ConversacionEstado();
  }

  ChatIA _crearChat() {
    final config = ref.read(configuracionActualProvider);
    final materiales = ref.read(materialesActivosProvider).value ?? const [];
    final catalogo = contextoCatalogo([
      for (final m in materiales) (m.etiqueta, m.precioCentavos, m.unidad.etiqueta),
    ]);
    return ref
        .read(servicioIAProvider)
        .chat(PromptsIA.sistemaChat(negocio: config.nombre, catalogo: catalogo));
  }

  void _ultimo(MensajeVidrin m) {
    final lista = <MensajeVidrin>[...state.mensajes];
    lista[lista.length - 1] = m;
    state = ConversacionEstado(mensajes: lista, respondiendo: state.respondiendo);
  }

  Future<void> enviar(String texto) async {
    final pregunta = texto.trim();
    if (pregunta.isEmpty || state.respondiendo) return;
    state = ConversacionEstado(
      mensajes: [
        ...state.mensajes,
        MensajeVidrin(true, pregunta),
        const MensajeVidrin(false, ''),
      ],
      respondiendo: true,
    );
    try {
      _chat ??= _crearChat();
      await for (final parcial in _chat!.enviar(pregunta)) {
        _ultimo(MensajeVidrin(false, parcial));
      }
      if (state.mensajes.last.texto.isEmpty) {
        _ultimo(const MensajeVidrin(false, 'Mmm, no tengo una respuesta para eso. ¿Me lo dices de otra forma?'));
      }
    } catch (e) {
      _ultimo(MensajeVidrin(false, ErroresIA.mensaje(e), error: true));
    } finally {
      state = ConversacionEstado(mensajes: state.mensajes, respondiendo: false);
    }
  }
}

final conversacionVidrinProvider =
    NotifierProvider<ConversacionVidrin, ConversacionEstado>(ConversacionVidrin.new);

/// Mostrar u ocultar la burbuja de Vidrín (Ajustes).
class VidrinVisible extends Notifier<bool> {
  static const clave = 'vidrin_visible';

  @override
  bool build() => ref.watch(preferenciasProvider)?.getBool(clave) ?? true;

  Future<void> cambiar(bool visible) async {
    state = visible;
    await ref.read(preferenciasProvider)?.setBool(clave, visible);
  }
}

final vidrinVisibleProvider = NotifierProvider<VidrinVisible, bool>(VidrinVisible.new);
