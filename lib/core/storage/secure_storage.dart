// core/storage/secure_storage.dart
//
// En Flutter Web: FlutterSecureStorage usa Web Crypto API que requiere HTTPS
// y falla en localhost con OperationError. Por eso usamos SharedPreferences
// (localStorage del navegador) en web, y FlutterSecureStorage en móvil/desktop.
//
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

class SecureStorageService {
  // Solo instanciar FlutterSecureStorage en plataformas que la soportan
  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // ─── Escritura ────────────────────────────────────────────────
  static Future<void> _write(String key, String value) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } else {
      await _secureStorage.write(key: key, value: value);
    }
  }

  // ─── Lectura ──────────────────────────────────────────────────
  static Future<String?> _read(String key) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } else {
      return _secureStorage.read(key: key);
    }
  }

  // ─── Eliminación ──────────────────────────────────────────────
  static Future<void> _delete(String key) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } else {
      await _secureStorage.delete(key: key);
    }
  }

  // ─── Limpiar todo ─────────────────────────────────────────────
  static Future<void> _clearAll() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(AppConstants.accessTokenKey),
        prefs.remove(AppConstants.refreshTokenKey),
        prefs.remove(AppConstants.userKey),
      ]);
    } else {
      await _secureStorage.deleteAll();
    }
  }

  // ─── API pública ──────────────────────────────────────────────

  static Future<void> saveTokens(String access, String refresh) async {
    await Future.wait([
      _write(AppConstants.accessTokenKey,  access),
      _write(AppConstants.refreshTokenKey, refresh),
    ]);
  }

  static Future<String?> getAccessToken()  => _read(AppConstants.accessTokenKey);
  static Future<String?> getRefreshToken() => _read(AppConstants.refreshTokenKey);

  static Future<void> saveAccessToken(String token) =>
      _write(AppConstants.accessTokenKey, token);

  static Future<void> clearTokens() async {
    await Future.wait([
      _delete(AppConstants.accessTokenKey),
      _delete(AppConstants.refreshTokenKey),
    ]);
  }

  static Future<void> saveUser(String userJson) =>
      _write(AppConstants.userKey, userJson);

  static Future<String?> getUser() => _read(AppConstants.userKey);

  static Future<void> clearUser() => _delete(AppConstants.userKey);

  static Future<void> clearAll() => _clearAll();
}

class PreferencesService {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static bool get onboardingDone =>
      _prefs?.getBool(AppConstants.onboardingKey) ?? false;

  static Future<void> setOnboardingDone() async {
    // Acceder directamente si _prefs no se inicializó (ej: en web sin init previo)
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.onboardingKey, true);
  }

  // ─── Estado del repartidor ────────────────────────────────────
  // Se persiste localmente para que el banner de "cuenta inactiva"
  // se muestre de inmediato al abrir la app, sin esperar al primer fetch.
  static const _repartidorEstadoKey = 'repartidor_estado';

  static String get repartidorEstado =>
      _prefs?.getString(_repartidorEstadoKey) ?? 'DISPONIBLE';

  static Future<void> setRepartidorEstado(String estado) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(_repartidorEstadoKey, estado);
  }
}
