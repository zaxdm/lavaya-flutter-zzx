// core/network/dio_client.dart — Dio con interceptor JWT + refresh automático
import 'package:dio/dio.dart';
import '../constants/app_constants.dart';
import '../storage/secure_storage.dart';

class DioClient {
  static Dio? _instance;
  static bool _isRefreshing = false;

  static Dio get instance {
    _instance ??= _createDio();
    return _instance!;
  }

  static Dio _createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl, // getter — detecta plataforma
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );

    return dio;
  }

  static Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SecureStorageService.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  static Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401 && !_isRefreshing) {
      _isRefreshing = true;
      try {
        final refreshToken = await SecureStorageService.getRefreshToken();
        if (refreshToken == null) {
          _isRefreshing = false;
          return handler.next(err);
        }

        // Usar dio sin interceptores para el refresh
        final refreshDio = Dio(BaseOptions(baseUrl: AppConstants.baseUrl));
        final res = await refreshDio.post(
          '/auth/refresh',
          data: {'refreshToken': refreshToken},
        );

        final newToken = res.data['accessToken'] as String;
        await SecureStorageService.saveAccessToken(newToken);

        // Reintentar la petición original con el nuevo token
        err.requestOptions.headers['Authorization'] = 'Bearer $newToken';
        final retryRes = await instance.fetch(err.requestOptions);
        handler.resolve(retryRes);
      } catch (_) {
        await SecureStorageService.clearAll();
        handler.next(err);
      } finally {
        _isRefreshing = false;
      }
      return;
    }
    handler.next(err);
  }
}

// ─── Extensión helper para manejar errores de API ─────────────
extension DioErrorExtension on DioException {
  String get userMessage {
    final data = response?.data;
    if (data is Map && data.containsKey('error')) {
      return data['error'] as String;
    }
    return switch (type) {
      DioExceptionType.connectionTimeout => 'Sin conexión. Verifica tu internet.',
      DioExceptionType.receiveTimeout    => 'El servidor tardó demasiado. Intenta de nuevo.',
      DioExceptionType.connectionError   => 'No se pudo conectar al servidor.',
      _                                  => 'Ocurrió un error. Intenta de nuevo.',
    };
  }
}
