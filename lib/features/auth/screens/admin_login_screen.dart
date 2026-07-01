// features/auth/screens/admin_login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../../../data/services/api_service.dart';

enum AdminLoginMode { login, forgot }
enum ForgotStep { email, code, password }

class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});
  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _forgotEmailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  AdminLoginMode _mode = AdminLoginMode.login;
  ForgotStep _forgotStep = ForgotStep.email;
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    ref.read(authStateProvider.notifier).clearError();
    setState(() => _isLoading = true);
    try {
      await ref.read(authStateProvider.notifier).login(
            _emailCtrl.text.trim(),
            _passwordCtrl.text,
          );
    } catch (e) {
      // Error handled by provider
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendResetRequest() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await ApiService.requestPasswordReset(_forgotEmailCtrl.text.trim());
      setState(() => _forgotStep = ForgotStep.code);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Se ha enviado el código de recuperación')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyCode() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await ApiService.verifyResetCode(_forgotEmailCtrl.text.trim(), _codeCtrl.text.trim());
      setState(() => _forgotStep = ForgotStep.password);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Código verificado correctamente')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;
    if (_newPasswordCtrl.text != _confirmPasswordCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Las contraseñas no coinciden')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await ApiService.resetPassword(_forgotEmailCtrl.text.trim(), _codeCtrl.text.trim(), _newPasswordCtrl.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contraseña actualizada correctamente')),
        );
        setState(() {
          _mode = AdminLoginMode.login;
          _forgotStep = ForgotStep.email;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _forgotEmailCtrl.dispose();
    _codeCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = authState.valueOrNull?.isLoading ?? _isLoading;
    final error = authState.valueOrNull?.error;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF020817),
              Color(0xFF0F2447),
              Color(0xFF1A3A6B),
              Color(0xFF0A1628),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
            child: Form(
              key: _formKey,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      if (_mode == AdminLoginMode.login)
                        _buildLoginContent(isLoading, error),
                      if (_mode == AdminLoginMode.forgot)
                        _buildForgotContent(isLoading),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginContent(bool isLoading, String? error) {
    return Column(
      children: [
        Center(
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.adminPrimary, AppColors.adminPrimaryDark],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.adminPrimary.withOpacity(0.5),
                      blurRadius: 32,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.shield_outlined, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                'Panel Admin',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'LavaYa · Acceso de administrador',
                style: TextStyle(fontSize: 13, color: AppColors.adminTextSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
        if (error != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error,
                    style: const TextStyle(color: AppColors.error, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'Correo electrónico',
            labelStyle: const TextStyle(color: AppColors.adminTextHint),
            prefixIcon: const Icon(Icons.email_outlined, color: AppColors.adminTextHint),
            filled: true,
            fillColor: Colors.white.withOpacity(0.07),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.adminPrimary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.error),
            ),
            hintStyle: const TextStyle(color: AppColors.adminTextHint),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'El correo es obligatorio';
            if (!v.contains('@')) return 'Ingresa un correo válido';
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _passwordCtrl,
          obscureText: _obscurePassword,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'Contraseña',
            labelStyle: const TextStyle(color: AppColors.adminTextHint),
            prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.adminTextHint),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.adminTextSecondary,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            filled: true,
            fillColor: Colors.white.withOpacity(0.07),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.adminPrimary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.error),
            ),
            hintStyle: const TextStyle(color: AppColors.adminTextHint),
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return 'La contraseña es obligatoria';
            return null;
          },
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() => _mode = AdminLoginMode.forgot),
            child: const Text(
              '¿Olvidaste tu contraseña?',
              style: TextStyle(color: AppColors.adminPrimary, fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: isLoading ? null : _handleLogin,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.adminPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Iniciar sesión'),
        ),
        const SizedBox(height: 20),
        const Text(
          'Acceso exclusivo · Administradores LavaYa',
          style: TextStyle(
            fontSize: 11,
            color: AppColors.adminTextHint,
          ),
        ),
      ],
    );
  }

  Widget _buildForgotContent(bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => setState(() {
            if (_forgotStep == ForgotStep.email) {
              _mode = AdminLoginMode.login;
            } else if (_forgotStep == ForgotStep.code) {
              _forgotStep = ForgotStep.email;
            } else if (_forgotStep == ForgotStep.password) {
              _forgotStep = ForgotStep.code;
            }
          }),
          icon: const Icon(Icons.arrow_back, color: AppColors.adminTextSecondary),
          label: const Text(
            'Volver',
            style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 13),
          ),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        const SizedBox(height: 28),
        if (_forgotStep == ForgotStep.email) ...[
          const Center(
            child: Column(
              children: [
                Icon(Icons.lock_outline, color: AppColors.adminPrimary, size: 32),
                SizedBox(height: 14),
                Text(
                  'Recuperar acceso',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Ingresa tu correo de administrador',
                  style: TextStyle(fontSize: 13, color: AppColors.adminTextSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: _forgotEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'admin@lavaya.com',
              labelStyle: const TextStyle(color: AppColors.adminTextHint),
              prefixIcon: const Icon(Icons.email_outlined, color: AppColors.adminTextHint),
              filled: true,
              fillColor: Colors.white.withOpacity(0.07),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.adminPrimary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.error),
              ),
              hintStyle: const TextStyle(color: AppColors.adminTextHint),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'El correo es obligatorio';
              if (!v.contains('@')) return 'Ingresa un correo válido';
              return null;
            },
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: isLoading ? null : _sendResetRequest,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Solicitar recuperación'),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '¿Problemas técnicos?',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.adminTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () {
                    // Launch email (in real app use url_launcher)
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.chat_bubble_outline, size: 13, color: AppColors.adminPrimary),
                      const SizedBox(width: 6),
                      const Text(
                        'soporte@lavaya.com',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.adminPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ] else if (_forgotStep == ForgotStep.code) ...[
          const Center(
            child: Column(
              children: [
                Icon(Icons.lock_outline, color: Color(0xFFA78BFA), size: 32),
                SizedBox(height: 14),
                Text(
                  'Verifica tu correo',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Ingresa el código de 6 dígitos que te enviamos',
                  style: TextStyle(fontSize: 13, color: AppColors.adminTextSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: _codeCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 8),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              labelText: '123456',
              labelStyle: const TextStyle(color: AppColors.adminTextHint),
              prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.adminTextHint),
              filled: true,
              fillColor: Colors.white.withOpacity(0.07),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.adminPrimary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.error),
              ),
              hintStyle: const TextStyle(color: AppColors.adminTextHint),
              counterText: '',
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'El código es obligatorio';
              if (v.length != 6) return 'El código debe tener 6 dígitos';
              return null;
            },
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: isLoading ? null : _verifyCode,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Verificar código'),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      setState(() => _isLoading = true);
                      try {
                        await ApiService.requestPasswordReset(_forgotEmailCtrl.text.trim());
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Código reenviado')),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _isLoading = false);
                      }
                    },
              child: const Text(
                'Reenviar código',
                style: TextStyle(color: AppColors.adminPrimary, fontSize: 12),
              ),
            ),
          ),
        ] else if (_forgotStep == ForgotStep.password) ...[
          const Center(
            child: Column(
              children: [
                Icon(Icons.check_circle_outline, color: AppColors.success, size: 32),
                SizedBox(height: 14),
                Text(
                  'Restablece tu contraseña',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Ingresa tu nueva contraseña',
                  style: TextStyle(fontSize: 13, color: AppColors.adminTextSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: _newPasswordCtrl,
            obscureText: _obscureNewPassword,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Nueva contraseña',
              labelStyle: const TextStyle(color: AppColors.adminTextHint),
              prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.adminTextHint),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNewPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.adminTextSecondary,
                ),
                onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
              ),
              filled: true,
              fillColor: Colors.white.withOpacity(0.07),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.adminPrimary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.error),
              ),
              hintStyle: const TextStyle(color: AppColors.adminTextHint),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'La contraseña es obligatoria';
              if (v.length < 8) return 'La contraseña debe tener al menos 8 caracteres';
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmPasswordCtrl,
            obscureText: _obscureConfirmPassword,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Confirmar nueva contraseña',
              labelStyle: const TextStyle(color: AppColors.adminTextHint),
              prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.adminTextHint),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.adminTextSecondary,
                ),
                onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
              ),
              filled: true,
              fillColor: Colors.white.withOpacity(0.07),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.adminPrimary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.error),
              ),
              hintStyle: const TextStyle(color: AppColors.adminTextHint),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Confirmar la contraseña es obligatorio';
              if (v != _newPasswordCtrl.text) return 'Las contraseñas no coinciden';
              return null;
            },
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: isLoading ? null : _resetPassword,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Restablecer contraseña'),
          ),
        ],
      ],
    );
  }
}
