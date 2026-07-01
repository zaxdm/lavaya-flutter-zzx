// features/auth/screens/email_verification_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/api_service.dart';
import '../providers/auth_provider.dart';

class EmailVerificationScreen extends ConsumerStatefulWidget {
  /// Email del usuario que acaba de registrarse
  final String email;

  const EmailVerificationScreen({super.key, required this.email});

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  // Controladores para los 6 dígitos individuales
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _verificando = false;
  bool _reenviando = false;
  int _cooldown = 0;

  @override
  void initState() {
    super.initState();
    // Iniciar cooldown de 45s para el botón de reenviar
    _startCooldown(45);
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _codigo =>
      _controllers.map((c) => c.text).join();

  void _startCooldown(int seconds) {
    setState(() => _cooldown = seconds);
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _cooldown = (_cooldown - 1).clamp(0, seconds));
      return _cooldown > 0;
    });
  }

  void _onDigitChanged(int index, String value) {
    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    // Auto-verificar cuando se completen los 6 dígitos
    if (_codigo.length == 6) {
      _verificar();
    }
  }

  Future<void> _verificar() async {
    final codigo = _codigo;
    if (codigo.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa el código de 6 dígitos')),
      );
      return;
    }
    setState(() => _verificando = true);
    try {
      await ref
          .read(authStateProvider.notifier)
          .verificarEmail(widget.email, codigo);

      final authState = ref.read(authStateProvider).valueOrNull;
      if (!mounted) return;

      if (authState?.isAuthenticated == true) {
        // Verificación exitosa → ir al home
        context.go('/home');
      } else if (authState?.error != null) {
        // Error del servidor
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authState!.error!),
            backgroundColor: AppColors.error,
          ),
        );
        // Limpiar los campos para reintentar
        for (final c in _controllers) {
          c.clear();
        }
        _focusNodes[0].requestFocus();
      }
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
  }

  Future<void> _reenviar() async {
    if (_reenviando || _cooldown > 0) return;
    setState(() => _reenviando = true);
    try {
      await ApiService.reenviarCodigoVerificacion(widget.email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nuevo código enviado a tu correo')),
      );
      _startCooldown(45);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al reenviar el código: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _reenviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Escuchar cambios de auth: si ya está autenticado (por ej. otro tab),
    // navegar al home
    ref.listen(authStateProvider, (_, next) {
      if (next.valueOrNull?.isAuthenticated == true && mounted) {
        context.go('/home');
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Verificar correo'),
        leading: BackButton(
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Ícono ──
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.mark_email_read_outlined,
                    color: AppColors.primary, size: 32),
              ),
              const SizedBox(height: 20),

              // ── Título ──
              const Text(
                'Verifica tu correo',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.5),
                  children: [
                    const TextSpan(
                        text:
                            'Te enviamos un código de 6 dígitos a\n'),
                    TextSpan(
                      text: widget.email,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                    ),
                    const TextSpan(
                        text: '\nIngresa el código para activar tu cuenta.'),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Cajas de dígitos ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 44,
                    height: 52,
                    child: TextFormField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.primary, width: 2),
                        ),
                      ),
                      onChanged: (value) {
                        // Solo permitir dígitos
                        if (value.isNotEmpty &&
                            !RegExp(r'^\d$').hasMatch(value)) {
                          _controllers[index].clear();
                          return;
                        }
                        _onDigitChanged(index, value);
                      },
                    ),
                  );
                }),
              ),
              const SizedBox(height: 28),

              // ── Botón verificar ──
              FilledButton(
                onPressed: (_verificando || _codigo.length != 6)
                    ? null
                    : _verificar,
                child: _verificando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Verificar cuenta'),
              ),
              const SizedBox(height: 20),

              // ── Reenviar código ──
              Center(
                child: _reenviando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: AppColors.primary, strokeWidth: 2),
                      )
                    : TextButton(
                        onPressed: _cooldown > 0 ? null : _reenviar,
                        child: Text(
                          _cooldown > 0
                              ? 'Reenviar código ($_cooldown s)'
                              : 'Reenviar código',
                          style: TextStyle(
                            color: _cooldown > 0
                                ? AppColors.textSecondary
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 16),

              // ── Volver al login ──
              Center(
                child: TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '¿Correo incorrecto? ',
                        style: TextStyle(color: AppColors.textSecondary)),
                    TextSpan(
                        text: 'Volver al inicio de sesión',
                        style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600)),
                  ])),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
