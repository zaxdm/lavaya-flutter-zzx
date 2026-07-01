  // features/auth/screens/login_screen.dart
  import 'package:flutter/foundation.dart' show kIsWeb;
  import 'package:flutter/material.dart';
  import 'package:flutter_riverpod/flutter_riverpod.dart';
  import 'package:go_router/go_router.dart';
  import 'package:google_sign_in/google_sign_in.dart';
  import '../../../core/theme/app_theme.dart';
  import '../providers/auth_provider.dart';

  class LoginScreen extends ConsumerStatefulWidget {
    const LoginScreen({super.key});
    @override
    ConsumerState<LoginScreen> createState() => _LoginScreenState();
  }

  class _LoginScreenState extends ConsumerState<LoginScreen> {
    final _form = GlobalKey<FormState>();
    final _emailCtrl = TextEditingController();
    final _passwordCtrl = TextEditingController();
    bool _obscure = true;
    bool _googleLoading = false;

    // GoogleSignIn para versión 6.2.1 con serverClientId para obtener idToken
    final GoogleSignIn _googleSignIn = GoogleSignIn(
      scopes: ['email'],
      serverClientId: '608487070231-77pch564he5rh1tvuu07miipg9u614qq.apps.googleusercontent.com',
    );

    @override
    void dispose() {
      _emailCtrl.dispose();
      _passwordCtrl.dispose();
      super.dispose();
    }

    Future<void> _submit() async {
      if (!_form.currentState!.validate()) return;
      ref.read(authStateProvider.notifier).clearError();
      await ref.read(authStateProvider.notifier).login(
            _emailCtrl.text.trim(),
            _passwordCtrl.text,
          );
    }

    Future<void> _handleGoogleLogin() async {
      if (_googleLoading) return;

      setState(() => _googleLoading = true);
      ref.read(authStateProvider.notifier).clearError();

      try {
        // Primero intentamos desconectar para limpiar sesiones anteriores
        try {
          await _googleSignIn.signOut();
        } catch (_) {
          // Ignoramos errores al cerrar sesión
        }

        // Iniciamos el flujo de login
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

        if (googleUser == null) {
          if (mounted) setState(() => _googleLoading = false);
          return;
        }

        // Obtenemos la autenticación
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final idToken = googleAuth.idToken;

        if (idToken != null) {
          await ref.read(authStateProvider.notifier).loginGoogle(idToken);
        } else {
          throw Exception('No se pudo obtener el idToken de Google');
        }
      } catch (e) {
        if (mounted) {
          String errorMsg = 'Error al iniciar sesión con Google';
          if (e.toString().contains('API') || e.toString().contains('12500')) {
            errorMsg = 'Error de configuración: Verifica SHA-1 y Client ID en Google Cloud Console';
          }
          ref.read(authStateProvider.notifier).state = AsyncData(
            AuthState(error: '$errorMsg: $e'),
          );
          setState(() => _googleLoading = false);
        }
      }
    }

    @override
    Widget build(BuildContext context) {
      final authState = ref.watch(authStateProvider);
      final isLoading = authState.valueOrNull?.isLoading ?? false;
      final error = authState.valueOrNull?.error;

      return Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 48),
                  Center(
                    child: Column(children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.local_laundry_service,
                            size: 40, color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'LavaYa',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Bienvenido de nuevo',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 40),

                  if (error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline,
                            color: AppColors.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            error,
                            style: const TextStyle(color: AppColors.error, fontSize: 13),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                  ],

                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'El correo es obligatorio';
                      }
                      if (!v.contains('@')) return 'Ingresa un correo válido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'La contraseña es obligatoria';
                      }
                      if (v.length < 6) return 'Mínimo 6 caracteres';
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.push('/forgot-password'),
                      child: const Text(
                        '¿Olvidaste tu contraseña?',
                        style: TextStyle(color: AppColors.primary),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  FilledButton(
                    onPressed: isLoading ? null : () => _submit(),
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Iniciar sesión'),
                  ),
                  const SizedBox(height: 16),

                  const Row(
                    children: [
                      Expanded(
                          child: Divider(color: AppColors.border, thickness: 1)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text('o', style: TextStyle(color: AppColors.textSecondary)),
                      ),
                      Expanded(
                          child: Divider(color: AppColors.border, thickness: 1)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  OutlinedButton.icon(
                    icon: _googleLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Image.network(
                            'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
                            height: 24,
                            width: 24,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.g_mobiledata, size: 24),
                          ),
                    onPressed: (isLoading || _googleLoading) ? null : () => _handleGoogleLogin(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    label: Text(
                      _googleLoading ? 'Iniciando sesión...' : 'Iniciar sesión con Google',
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (!kIsWeb)
                    Center(
                      child: TextButton(
                        onPressed: () => context.push('/register'),
                        child: const Text.rich(TextSpan(children: [
                          TextSpan(
                              text: '¿No tienes cuenta? ',
                              style: TextStyle(color: AppColors.textSecondary)),
                          TextSpan(
                              text: 'Regístrate',
                              style: TextStyle(
                                  color: AppColors.primary, fontWeight: FontWeight.w600)),
                        ])),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }
