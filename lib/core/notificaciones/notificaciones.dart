import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_datos;
import 'package:timezone/timezone.dart' as tz;

import '../../features/presupuestos/domain/presupuesto.dart';
import '../theme/app_palette.dart';
import 'recordatorios.dart';

/// Notificaciones de la app (solo Android/iOS):
///
/// - **Recordatorios automáticos** (locales, gratis, sin servidor): seguimiento
///   a los 2 días y "vence mañana" de cada cotización pendiente o enviada.
///   Los programa el propio teléfono, funcionan sin internet.
/// - **Notificaciones push** (Firebase Cloud Messaging): el teléfono se
///   suscribe a los temas "todos" y "negocio_<id>". Se envían gratis desde la
///   consola de Firebase > Messaging. Enviarlas automáticamente desde un
///   servidor (Cloud Functions) requiere el plan Blaze.
///
/// Si [inicializar] no se llamó (pruebas, plataforma sin soporte), todos los
/// métodos no hacen nada.
class Notificaciones {
  Notificaciones._();

  static final Notificaciones instancia = Notificaciones._();

  static const String canalRecordatorios = 'recordatorios';
  static const String canalAvisos = 'avisos';
  static const String _clave = 'notif_ids_programados';
  static const String _claveVisitas = 'notif_ids_visitas';
  static const int _idPrueba = 1;
  static const int _idAvisoPush = 2;

  final _plugin = FlutterLocalNotificationsPlugin();
  final _toques = StreamController<String>.broadcast();
  bool _listo = false;
  bool _pushDisponible = false;
  String? _toquePendiente;
  String? _temaNegocio;

  bool get disponible => _listo;

  /// Id de cotización de cada notificación que se toca.
  Stream<String> get toques => _toques.stream;

  /// Toque que abrió la app (se entrega una sola vez).
  String? tomarToquePendiente() {
    final t = _toquePendiente;
    _toquePendiente = null;
    return t;
  }

  /// Se llama en el arranque, después de inicializar Firebase.
  Future<void> inicializar() async {
    if (_listo || kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    tz_datos.initializeTimeZones();

    await _plugin.initialize(
      settings: const InitializationSettings(
        // Silueta de una ventana (res/drawable): Android pinta de blanco
        // cualquier ícono a color.
        android: AndroidInitializationSettings('ic_notificacion'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => _tocar(r.payload),
    );

    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        canalRecordatorios,
        'Recordatorios de cotizaciones',
        description: 'Seguimiento y cotizaciones por vencer',
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        canalAvisos,
        'Avisos',
        description: 'Notificaciones push del negocio',
        importance: Importance.high,
      ),
    );

    // ¿La app se abrió tocando un recordatorio?
    final lanzamiento = await _plugin.getNotificationAppLaunchDetails();
    if (lanzamiento?.didNotificationLaunchApp ?? false) {
      _toquePendiente = _limpiar(lanzamiento!.notificationResponse?.payload);
    }

    // Los recordatorios locales ya funcionan en cualquier teléfono.
    _listo = true;

    // Push de Firebase: necesita los servicios de Google. En teléfonos Huawei
    // sin ellos falla, y no debe apagar los recordatorios locales.
    try {
      // Con la app abierta Android no las muestra solo; se muestran aquí.
      FirebaseMessaging.onMessage.listen(_mostrarPush, onError: (_) {});
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _tocar(m.data['presupuestoId'] as String?), onError: (_) {});
      final inicial = await FirebaseMessaging.instance.getInitialMessage();
      _toquePendiente ??= _limpiar(inicial?.data['presupuestoId'] as String?);
      _pushDisponible = true;
    } catch (e) {
      debugPrint('Push de Firebase no disponible en este teléfono: $e');
    }
  }

  /// false en teléfonos sin servicios de Google (p. ej. Huawei recientes):
  /// ahí solo hay recordatorios locales.
  bool get pushDisponible => _pushDisponible;

  String? _limpiar(String? id) => (id == null || id.isEmpty) ? null : id;

  void _tocar(String? id) {
    final limpio = _limpiar(id);
    if (limpio != null) _toques.add(limpio);
  }

  NotificationDetails _detalles(String canal, String nombre) => NotificationDetails(
    android: AndroidNotificationDetails(
      canal,
      nombre,
      importance: Importance.high,
      priority: Priority.high,
      color: AppPalette.vidrioDia,
    ),
    iOS: const DarwinNotificationDetails(),
  );

  Future<void> _mostrarPush(RemoteMessage m) async {
    final n = m.notification;
    if (n == null) return;
    await _plugin.show(
      id: _idAvisoPush,
      title: n.title,
      body: n.body,
      notificationDetails: _detalles(canalAvisos, 'Avisos'),
      payload: m.data['presupuestoId'] as String?,
    );
  }

  /// Pide permiso para mostrar notificaciones (Android 13+ / iOS).
  /// Devuelve true si quedó permitido (o no hace falta pedirlo).
  Future<bool> pedirPermiso() async {
    if (!_listo) return false;
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    }
    try {
      final r = await FirebaseMessaging.instance.requestPermission();
      return r.authorizationStatus == AuthorizationStatus.authorized ||
          r.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      return false;
    }
  }

  /// Suscribe este teléfono a los temas de push de su negocio. Sin internet
  /// tarda hasta reconectar: no hay que esperarla para seguir.
  Future<void> suscribirNegocio(String? negocioId) async {
    if (!_pushDisponible || negocioId == null || negocioId.isEmpty) return;
    final tema = 'negocio_$negocioId';
    if (_temaNegocio == tema) return;
    final anterior = _temaNegocio;
    // Desde ya: si cierra sesión antes de terminar, también se da de baja.
    _temaNegocio = tema;
    try {
      final m = FirebaseMessaging.instance;
      if (anterior != null) await m.unsubscribeFromTopic(anterior);
      await m.subscribeToTopic('todos');
      await m.subscribeToTopic(tema);
    } catch (e) {
      if (_temaNegocio == tema) _temaNegocio = null;
      // Sin internet: se reintenta la próxima vez que se abra la app.
      debugPrint('No se pudo suscribir a push: $e');
    }
  }

  /// Al cerrar sesión: deja de recibir push del negocio y borra recordatorios.
  /// Nunca falla ni se queda esperando: sin internet, Firebase guarda la baja
  /// y la termina al reconectar.
  Future<void> salir(SharedPreferences? prefs) async {
    if (!_listo) return;
    final tema = _temaNegocio;
    _temaNegocio = null;
    Future<void> intenta(Future<void> Function() f) async {
      try {
        await f().timeout(const Duration(seconds: 3));
      } catch (_) {}
    }

    await intenta(() => sincronizar(const [], prefs, activos: false));
    await intenta(() => sincronizarVisitas(const [], prefs, activos: false));
    if (_pushDisponible && tema != null) {
      await intenta(() => FirebaseMessaging.instance.unsubscribeFromTopic(tema));
    }
  }

  /// Deja programados exactamente los recordatorios que tocan: cancela los
  /// que ya no aplican (cotización aceptada, rechazada, vencida o borrada) y
  /// programa o reprograma el resto.
  Future<void> sincronizar(List<Presupuesto> presupuestos, SharedPreferences? prefs, {required bool activos}) async {
    if (!_listo || prefs == null) return;
    final plan = activos ? PlanRecordatorios.calcular(presupuestos, DateTime.now()) : const <Recordatorio>[];
    await _programar(plan, prefs, _clave, 'Recordatorios de cotizaciones');
  }

  /// Igual que [sincronizar], para las visitas técnicas de la agenda.
  Future<void> sincronizarVisitas(List<Recordatorio> plan, SharedPreferences? prefs, {required bool activos}) async {
    if (!_listo || prefs == null) return;
    await _programar(activos ? plan : const [], prefs, _claveVisitas, 'Recordatorios de cotizaciones');
  }

  Future<void> _programar(List<Recordatorio> plan, SharedPreferences prefs, String clave, String nombreCanal) async {
    final nuevos = {for (final r in plan) r.id};
    final anteriores = (prefs.getStringList(clave) ?? const <String>[]).map(int.tryParse).whereType<int>();
    for (final id in anteriores) {
      if (!nuevos.contains(id)) await _plugin.cancel(id: id);
    }
    final detalles = _detalles(canalRecordatorios, nombreCanal);
    for (final r in plan) {
      await _plugin.zonedSchedule(
        id: r.id,
        // Instante absoluto: se convierte la hora local del teléfono a UTC.
        scheduledDate: tz.TZDateTime.from(r.cuando, tz.UTC),
        notificationDetails: detalles,
        // Inexacta: no necesita el permiso de "alarmas exactas"; puede
        // llegar unos minutos tarde, suficiente para un recordatorio.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: r.titulo,
        body: r.cuerpo,
        payload: r.presupuestoId,
      );
    }
    await prefs.setStringList(clave, [for (final id in nuevos) '$id']);
  }

  /// Notificación inmediata para comprobar que todo funciona.
  /// Aviso al momento de un pago (el cliente avisó que pagó, o se confirmó su
  /// pago). Se muestra con la app abierta o en segundo plano; tocarlo abre la
  /// cotización. Gratis: lo genera el teléfono al ver el cambio en Firestore.
  Future<void> avisoPago({required String titulo, required String cuerpo, required String presupuestoId}) async {
    if (!_listo) return;
    await _plugin.show(
      id: 700000 + presupuestoId.hashCode.abs() % 99999,
      title: titulo,
      body: cuerpo,
      notificationDetails: _detalles(canalAvisos, 'Avisos'),
      payload: presupuestoId,
    );
  }

  Future<bool> probar() async {
    if (!_listo) return false;
    await _plugin.show(
      id: _idPrueba,
      title: 'Notificaciones activas',
      body: 'Así te avisaremos cuando una cotización necesite seguimiento.',
      notificationDetails: _detalles(canalRecordatorios, 'Recordatorios de cotizaciones'),
    );
    return true;
  }
}
