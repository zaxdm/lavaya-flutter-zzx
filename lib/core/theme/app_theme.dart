// core/theme/app_theme.dart
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const primary    = Color(0xFF2563EB); // blue-600
  static const primaryDark= Color(0xFF1D4ED8); // blue-700
  static const secondary  = Color(0xFF0EA5E9); // sky-500
  static const success    = Color(0xFF22C55E); // green-500
  static const warning    = Color(0xFFF59E0B); // amber-500
  static const error      = Color(0xFFEF4444); // red-500
  static const surface    = Color(0xFFF8FAFC); // slate-50
  static const card       = Color(0xFFFFFFFF);
  static const textPrimary   = Color(0xFF0F172A); // slate-900
  static const textSecondary = Color(0xFF64748B); // slate-500
  static const textHint      = Color(0xFFCBD5E1); // slate-300
  static const divider    = Color(0xFFE2E8F0); // slate-200
  static const Color border = Color(0xFFE0E0E0);

  // Empleado colors
  static const empleadoPrimary = Color(0xFF7C3AED); // violet-600
  static const empleadoPrimaryDark = Color(0xFF6D28D9); // violet-700
  static const empleadoSurface = Color(0xFF120A2E);
  static const empleadoTextPrimary = Color(0xFFFFFFFF);
  static const empleadoTextSecondary = Color(0x99FFFFFF);
  static const empleadoTextHint = Color(0x4DFFFFFF);
  static const empleadoBorder = Color(0x1FFFFFFF);
  static const empleadoCard = Color(0xD9120A2E);

  // Admin colors
  static const adminPrimary = Color(0xFF2563EB); // blue-600
  static const adminPrimaryDark = Color(0xFF1D4ED8); // blue-700
  static const adminSurface = Color(0xFF020817);
  static const adminTextPrimary = Color(0xFFFFFFFF);
  static const adminTextSecondary = Color(0x73FFFFFF);
  static const adminTextHint = Color(0x59FFFFFF);
  static const adminBorder = Color(0x26FFFFFF);
  static const adminCard = Color(0xD90F172A);

  // Estado pedido
  static const estadoPendiente   = Color(0xFFFEF9C3);
  static const estadoConfirmado  = Color(0xFFDBEAFE);
  static const estadoRecolectado = Color(0xFFE0E7FF);
  static const estadoEnProceso   = Color(0xFFF3E8FF);
  static const estadoListo       = Color(0xFFCCFBF1);
  static const estadoEnCamino    = Color(0xFFFFEDD5);
  static const estadoEntregado   = Color(0xFFDCFCE7);
  static const estadoCancelado   = Color(0xFFFEE2E2);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: AppColors.surface,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        fontSize: 18,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.divider),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: const BorderSide(color: AppColors.primary),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      space: 1,
      thickness: 1,
    ),
  );
}
