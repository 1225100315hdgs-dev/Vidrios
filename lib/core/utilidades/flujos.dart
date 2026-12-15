import 'dart:async';

/// Como `switchMap` de Rx: por cada valor de [fuente] se escucha el flujo que
/// devuelve [mapear] y se cancela el anterior. Se usa para que la sesión
/// cambie de documentos de Firestore cuando cambia el usuario.
Stream<R> cambiarFlujo<T, R>(Stream<T> fuente, Stream<R> Function(T) mapear) {
  late StreamController<R> ctrl;
  StreamSubscription<T>? subFuente;
  StreamSubscription<R>? subInterno;

  ctrl = StreamController<R>(
    onListen: () {
      subFuente = fuente.listen(
        (valor) {
          subInterno?.cancel();
          subInterno = mapear(valor).listen(ctrl.add, onError: ctrl.addError);
        },
        onError: ctrl.addError,
        onDone: () async {
          await subInterno?.cancel();
          await ctrl.close();
        },
      );
    },
    onPause: () {
      subFuente?.pause();
      subInterno?.pause();
    },
    onResume: () {
      subFuente?.resume();
      subInterno?.resume();
    },
    onCancel: () async {
      await subInterno?.cancel();
      await subFuente?.cancel();
    },
  );
  return ctrl.stream;
}
