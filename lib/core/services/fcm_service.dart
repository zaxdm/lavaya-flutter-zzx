// core/services/fcm_service.dart
//
// Gestiona el ciclo de vida completo de FCM + notificaciones locales:
//   1. Crear el canal Android de alta prioridad (requerido en Android 8+)
//   2. Solicitar permisos de notificación al usuario
//   3. Obtener el token del dispositivo y enviarlo al backend
//   4. Mostrar banner nativo en FOREGROUND con flutter_local_notifications
//   5. Manejar tap en notificación (foreground, background y app terminada)
//   6. Refrescar el token automáticamente cuando FCM lo rota
//
// IMPORTANTE: el token se registra en el backend SOLO cuando hay sesión activa.
// Llamar también a `registrarTokenSiRepartidor()` justo después del login.

import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../storage/secure_storage.dart';
import '../../data/services/api_service.dart';

// ── Canal Android de alta prioridad ──────────────────────────────────────────
const _androidChannel = AndroidNotificationChannel(
  'lavaya_pedidos',           // debe coincidir con AndroidManifest y backend
  'Pedidos LavaYa',
  description: 'Notificaciones de nuevos pedidos y entregas',
  importance: Importance.max, // heads-up (banner flotante)
  playSound: true,
  enableVibration: true,
);

// ── Handler de background — función top-level obligatoria ────────────────────
@pragma('vm:entry-point')
Future<void> _backgroundMessageHandler(RemoteMessage message) async {
  // FCM ya muestra el banner automáticamente en background/terminada.
  debugPrint('[FCM BG] tipo=${message.data['tipo']} id=${message.data['pedidoId']}');
}

// ────────────────────────────────────────────────────────────────────────────
class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  final _messaging   = FirebaseMessaging.instance;
  final _localNotifs = FlutterLocalNotificationsPlugin();

  // Stream que emite el pedidoId cuando llega un pedido disponible.
  // La shell del repartidor lo escucha para navegar y refrescar.
  final _pedidoListoCtrl = StreamController<String>.broadcast();
  Stream<String> get onPedidoListo => _pedidoListoCtrl.stream;

  /// Inicializa FCM y las notificaciones locales.
  /// Llamar UNA sola vez desde main() tras Firebase.initializeApp().
  Future<void> init() async {
    // 1. Registrar handler de background (antes de cualquier await)
    FirebaseMessaging.onBackgroundMessage(_backgroundMessageHandler);

    // 2. Crear canal Android (sin esto no hay heads-up en Android 8+)
    await _localNotifs
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);

    // 3. Inicializar flutter_local_notifications
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false, // lo pedimos con FCM abajo
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _localNotifs.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onTapLocalNotif,
    );

    // 4. Solicitar permisos (iOS muestra diálogo, Android 13+ también)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('[FCM] Permisos denegados por el usuario');
      return;
    }

    // 5. En iOS: mostrar banners en foreground
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 6. Intentar registrar token (puede fallar si aún no hay sesión)
    await _registrarToken();

    // 7. Refrescar token cuando FCM lo rota
    _messaging.onTokenRefresh.listen((nuevoToken) {
      debugPrint('[FCM] Token refrescado, actualizando backend...');
      _guardarTokenEnBackend(nuevoToken);
    });

    // 8. Notificación recibida con app en FOREGROUND → mostrar banner local
    FirebaseMessaging.onMessage.listen(_manejarMensajeForeground);

    // 9. Tap en notificación con app en BACKGROUND
    FirebaseMessaging.onMessageOpenedApp.listen(_manejarTap);

    // 10. Tap en notificación con app TERMINADA
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) _manejarTap(initialMessage);
  }

  // ── Token ──────────────────────────────────────────────────────────────────

  Future<void> _registrarToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null) {
        debugPrint('[FCM] Token null — emulador sin Play Services?');
        return;
      }
      debugPrint('[FCM] Token: ${token.substring(0, 20)}...');
      await _guardarTokenEnBackend(token);
    } catch (e) {
      debugPrint('[FCM] Error obteniendo token: $e');
    }
  }

  Future<void> _guardarTokenEnBackend(String token) async {
    try {
      final accessToken = await SecureStorageService.getAccessToken();
      if (accessToken == null) {
        debugPrint('[FCM] Sin sesión activa, token no enviado al backend');
        return;
      }
      await ApiService.registrarFcmToken(token);
      debugPrint('[FCM] Token guardado en backend ✓');
    } catch (e) {
      debugPrint('[FCM] Error guardando token en backend: $e');
    }
  }

  /// Llamar justo después del login exitoso de un repartidor para asegurar
  /// que el token FCM quede registrado con la sesión recién creada.
  Future<void> registrarTokenSiRepartidor() async {
    await _registrarToken();
  }

  // ── Foreground ─────────────────────────────────────────────────────────────

  void _manejarMensajeForeground(RemoteMessage message) {
    debugPrint('[FCM Foreground] tipo=${message.data['tipo']}');

    final notification = message.notification;

    // Mostrar banner nativo con flutter_local_notifications
    if (notification != null) {
      _localNotifs.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannel.id,
            _androidChannel.name,
            channelDescription: _androidChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data['pedidoId'],
      );
    }

    _procesarDatos(message.data);
  }

  // ── Background / Tap ───────────────────────────────────────────────────────

  void _manejarTap(RemoteMessage message) {
    debugPrint('[FCM Tap] tipo=${message.data['tipo']}');
    _procesarDatos(message.data);
  }

  /// Tap en la notificación local (foreground)
  void _onTapLocalNotif(NotificationResponse response) {
    final pedidoId = response.payload;
    if (pedidoId != null && pedidoId.isNotEmpty) {
      _pedidoListoCtrl.add(pedidoId);
    }
  }

  void _procesarDatos(Map<String, dynamic> data) {
    final tipo     = data['tipo'] as String?;
    final pedidoId = data['pedidoId'] as String?;

    if ((tipo == 'pedido_listo_entrega' || tipo == 'pedido_en_camino') &&
        pedidoId != null) {
      _pedidoListoCtrl.add(pedidoId);
    }
  }

  void dispose() {
    _pedidoListoCtrl.close();
  }
}
