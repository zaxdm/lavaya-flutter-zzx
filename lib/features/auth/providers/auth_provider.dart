// features/auth/providers/auth_provider.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

// ─── Estado ───────────────────────────────────────────────────
class AuthState {
  final UsuarioModel? user;
  final bool isLoading;
  final String? error;
  /// Email pendiente de verificación (se establece tras registro exitoso)
  final String? pendingVerificationEmail;

  const AuthState({this.user, this.isLoading = false, this.error, this.pendingVerificationEmail});

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    UsuarioModel? user,
    bool? isLoading,
    String? error,
    String? pendingVerificationEmail,
    bool clearUser = false,
    bool clearPendingEmail = false,
  }) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        isLoading: isLoading ?? this.isLoading,
        error: error,
        pendingVerificationEmail: clearPendingEmail
            ? null
            : (pendingVerificationEmail ?? this.pendingVerificationEmail),
      );
}

// ─── Provider ─────────────────────────────────────────────────
class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    // Restaurar sesión
    final userJson = await SecureStorageService.getUser();
    final token = await SecureStorageService.getAccessToken();
    if (userJson != null && token != null) {
      try {
        final user = UsuarioModel.fromJson(jsonDecode(userJson));
        // Registrar token FCM ahora que ya hay sesión activa
        if (user.rol == 'REPARTIDOR') {
          FcmService.instance.registrarTokenSiRepartidor();
        }
        return AuthState(user: user);
      } catch (_) {}
    }
    return const AuthState();
  }

  Future<void> login(String email, String password) async {
    state = AsyncData(state.valueOrNull?.copyWith(isLoading: true) ?? const AuthState(isLoading: true));
    try {
      final data = await ApiService.login(email, password);
      final user = UsuarioModel.fromJson(data['usuario']);
      await SecureStorageService.saveTokens(data['accessToken'], data['refreshToken']);
      await SecureStorageService.saveUser(jsonEncode(user.toJson()));
      state = AsyncData(AuthState(user: user));
      // Si es repartidor, registrar el token FCM en el backend
      if (user.rol == 'REPARTIDOR') {
        await FcmService.instance.registrarTokenSiRepartidor();
      }
    } catch (e) {
      state = AsyncData(AuthState(error: _extractError(e)));
    }
  }

  Future<void> loginGoogle(String idToken) async {
    state = AsyncData(state.valueOrNull?.copyWith(isLoading: true) ?? const AuthState(isLoading: true));
    try {
      final data = await ApiService.loginGoogle(idToken);
      final user = UsuarioModel.fromJson(data['usuario']);
      await SecureStorageService.saveTokens(data['accessToken'], data['refreshToken']);
      await SecureStorageService.saveUser(jsonEncode(user.toJson()));
      state = AsyncData(AuthState(user: user));
      // Si es repartidor, registrar el token FCM en el backend
      if (user.rol == 'REPARTIDOR') {
        await FcmService.instance.registrarTokenSiRepartidor();
      }
    } catch (e) {
      state = AsyncData(AuthState(error: _extractError(e)));
    }
  }

  Future<void> register({
    required String nombre, required String apellido,
    required String email, required String password,
    String? telefono, bool emailPreVerificado = false,
  }) async {
    state = AsyncData(const AuthState(isLoading: true));
    try {
      // El backend retorna { mensaje, requiereVerificacion }
      // Si emailPreVerificado=true, el backend marca emailVerificado=true directamente
      await ApiService.register(
        nombre: nombre, apellido: apellido,
        email: email, password: password, telefono: telefono,
        emailPreVerificado: emailPreVerificado,
      );

      if (emailPreVerificado) {
        // Email ya verificado → hacer login automático
        final loginData = await ApiService.login(email, password);
        final user = UsuarioModel.fromJson(loginData['usuario']);
        await SecureStorageService.saveTokens(loginData['accessToken'], loginData['refreshToken']);
        await SecureStorageService.saveUser(jsonEncode(user.toJson()));
        state = AsyncData(AuthState(user: user));
      } else {
        // Guardar el email pendiente para que la pantalla navegue a verificación
        state = AsyncData(AuthState(pendingVerificationEmail: email));
      }
    } catch (e) {
      state = AsyncData(AuthState(error: _extractError(e)));
    }
  }

  /// Verifica el código OTP recibido por email y autentica al usuario
  Future<void> verificarEmail(String email, String codigo) async {
    state = AsyncData(const AuthState(isLoading: true));
    try {
      final data = await ApiService.verificarEmail(email, codigo);
      final user = UsuarioModel.fromJson(data['usuario']);
      await SecureStorageService.saveTokens(data['accessToken'], data['refreshToken']);
      await SecureStorageService.saveUser(jsonEncode(user.toJson()));
      state = AsyncData(AuthState(user: user));
    } catch (e) {
      // Mantener el email pendiente para que el usuario pueda reintentar
      state = AsyncData(AuthState(error: _extractError(e), pendingVerificationEmail: email));
    }
  }

  Future<void> logout() async {
    await SecureStorageService.clearAll();
    state = const AsyncData(AuthState());
  }

  Future<void> updateUser(UsuarioModel user) async {
    await SecureStorageService.saveUser(jsonEncode(user.toJson()));
    state = AsyncData(AuthState(user: user));
  }

  void clearError() {
    final current = state.valueOrNull;
    if (current != null) state = AsyncData(current.copyWith(error: null));
  }

  String _extractError(dynamic e) {
    // DioException: extraer el mensaje del cuerpo de la respuesta
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('error')) {
        return data['error'].toString();
      }
      // Mensaje según el tipo de error de red
      return switch (e.type) {
        DioExceptionType.connectionTimeout  => 'No se pudo conectar al servidor. Verifica tu conexión.',
        DioExceptionType.receiveTimeout     => 'El servidor tardó demasiado. Intenta de nuevo.',
        DioExceptionType.connectionError    => 'Sin conexión. Verifica que el servidor esté corriendo.',
        DioExceptionType.badResponse => switch (e.response?.statusCode) {
          401 => 'Credenciales incorrectas',
          403 => 'No tienes permiso para esta acción',
          404 => 'Recurso no encontrado',
          422 => 'Datos inválidos. Revisa los campos.',
          500 => 'Error interno del servidor',
          _   => 'Error del servidor (${e.response?.statusCode})',
        },
        _ => 'Error de conexión. Intenta de nuevo.',
      };
    }
    // Cualquier otro tipo de excepción
    final msg = e.toString();
    if (msg.isNotEmpty && msg != 'Exception: null') return msg;
    return 'Ocurrió un error inesperado';
  }
}

final authStateProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(() => AuthNotifier());
