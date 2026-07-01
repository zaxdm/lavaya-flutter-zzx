// core/constants/app_constants.dart

class AppConstants {
  AppConstants._();

  // ─── API ──────────────────────────────────────────────────────
  static const String baseUrl = 'https://backend-lavaya.onrender.com/api';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // ─── Storage keys ─────────────────────────────────────────────
  static const String accessTokenKey  = 'lavaya_access_token';
  static const String refreshTokenKey = 'lavaya_refresh_token';
  static const String userKey         = 'lavaya_user';
  static const String onboardingKey   = 'lavaya_onboarding_done';

  // ─── Negocio ──────────────────────────────────────────────────
  static const int precioPorPrenda    = 1;
  static const int umbralPrendasExtra = 10;

  // ─── PayPal ───────────────────────────────────────────────────
  static const String paypalClientId = 'Aeq9Vzr93h2Hy5WOmGWSvJQcPH8HSeMUcr1bNXAjgUESHVb_GWr_3KSOcZNRYu3uVPimq2CiT3fDWfGS';
  static const String paypalSecretId = 'ELeHxfn8kkpoPcJ7Q9aweF4I7a1Fukm9EhKoJy2WrVkJ29zoW4XQKDLSqaWNldLy3gEBCo-QXtjROqCx';
  static const bool   paypalSandbox  = true;


}