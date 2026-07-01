// lib/main.dart
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/router/app_router.dart';
import 'core/services/fcm_service.dart';
import 'core/storage/secure_storage.dart';
import 'core/providers/theme_provider.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // URLs sin # en web
  usePathUrlStrategy();

  await initializeDateFormatting('es_PE', null);

  try {
    await PreferencesService.init();
  } catch (_) {}

  // Inicializar Firebase solo en plataformas compatibles
  final bool firebaseCompatible = kIsWeb || Platform.isAndroid || Platform.isIOS;
  if (firebaseCompatible) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Inicializar FCM (permisos + token + listeners)
    // Se hace aquí para que el background handler quede registrado antes
    // de que la app se renderice.
    await FcmService.instance.init();
  }

  runApp(const ProviderScope(child: LavaYaApp()));
}

class LavaYaApp extends ConsumerWidget {
  const LavaYaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router    = ref.watch(routerProvider);
    final theme     = ref.watch(themeProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'LavaYa',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: themeMode,
      routerConfig: router,
      locale: const Locale('es', 'PE'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'PE'),
        Locale('es'),
        Locale('en'),
      ],
    );
  }
}
