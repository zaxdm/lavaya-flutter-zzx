// features/auth/screens/register_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/api_service.dart';
import '../providers/auth_provider.dart';
import '../../../shared/widgets/map_picker_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nombreCtrl   = TextEditingController();
  final _apellidoCtrl = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl  = TextEditingController();
  final _codigoCtrl   = TextEditingController();
  bool _obscure = true;

  // ── Estado de verificación inline ──
  bool _enviandoCodigo = false;
  bool _codigoEnviado  = false;
  bool _verificandoCodigo = false;
  bool _emailVerificado = false;
  int  _cooldown = 0;

  @override
  void dispose() {
    for (final c in [_nombreCtrl, _apellidoCtrl, _emailCtrl, _telefonoCtrl,
                     _passwordCtrl, _confirmCtrl, _codigoCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Enviar código al email ──────────────────────────────────
  Future<void> _enviarCodigo() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un correo electrónico válido')),
      );
      return;
    }
    setState(() => _enviandoCodigo = true);
    try {
      await ApiService.enviarCodigoPreRegistro(email);
      if (!mounted) return;
      setState(() {
        _codigoEnviado = true;
        _cooldown = 45;
      });
      _iniciarCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Código enviado a $email. Revisa tu bandeja.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _enviandoCodigo = false);
    }
  }

  void _iniciarCooldown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _cooldown = (_cooldown - 1).clamp(0, 45));
      return _cooldown > 0;
    });
  }

  // ── Verificar código ingresado ──────────────────────────────
  Future<void> _verificarCodigo(String codigo) async {
    if (codigo.length != 6) return;
    setState(() => _verificandoCodigo = true);
    try {
      await ApiService.verificarCodigoPrevio(_emailCtrl.text.trim(), codigo);
      if (!mounted) return;
      setState(() => _emailVerificado = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Correo verificado!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _codigoCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Código incorrecto'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _verificandoCodigo = false);
    }
  }

  // ── Crear cuenta ────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_emailVerificado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes verificar tu correo primero')),
      );
      return;
    }
    ref.read(authStateProvider.notifier).clearError();
    await ref.read(authStateProvider.notifier).register(
      nombre:   _nombreCtrl.text.trim(),
      apellido: _apellidoCtrl.text.trim(),
      email:    _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      telefono: _telefonoCtrl.text.trim().isEmpty ? null : _telefonoCtrl.text.trim(),
      emailPreVerificado: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = authState.valueOrNull?.isLoading ?? false;
    final error     = authState.valueOrNull?.error;

    ref.listen(authStateProvider, (_, next) {
      final state = next.valueOrNull;
      if (state == null) return;
      if (state.isAuthenticated) {
        _mostrarDialogoAgregarDireccion(context);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Crear cuenta'),
        leading: const BackButton(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Error global ──
                if (error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(error,
                        style: const TextStyle(color: AppColors.error, fontSize: 13)),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Nombre y Apellido ──
                Row(children: [
                  Expanded(child: _field(_nombreCtrl, 'Nombre', Icons.person_outline, next: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _field(_apellidoCtrl, 'Apellido', Icons.person_outline, next: true)),
                ]),
                const SizedBox(height: 14),

                // ── Email + botón enviar código ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        enabled: !_emailVerificado,
                        onChanged: (_) {
                          if (_codigoEnviado) {
                            setState(() {
                              _codigoEnviado = false;
                              _emailVerificado = false;
                              _codigoCtrl.clear();
                            });
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Correo electrónico',
                          prefixIcon: Icon(
                            _emailVerificado
                                ? Icons.check_circle
                                : Icons.email_outlined,
                            color: _emailVerificado
                                ? AppColors.success
                                : null,
                          ),
                          enabledBorder: _emailVerificado
                              ? OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: AppColors.success, width: 1.5),
                                )
                              : null,
                          focusedBorder: _emailVerificado
                              ? OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: AppColors.success, width: 2),
                                )
                              : null,
                          filled: _emailVerificado,
                          fillColor: _emailVerificado
                              ? AppColors.success.withValues(alpha: 0.06)
                              : null,
                          suffixIcon: _emailVerificado
                              ? const Padding(
                                  padding: EdgeInsets.only(right: 4),
                                  child: Chip(
                                    label: Text('Verificado',
                                        style: TextStyle(fontSize: 10)),
                                    backgroundColor: AppColors.success,
                                    labelStyle: TextStyle(color: Colors.white),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                              : null,
                        ),
                        validator: (v) =>
                            (v == null || !v.contains('@'))
                                ? 'Correo inválido'
                                : null,
                      ),
                    ),
                    if (!_emailVerificado) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: (_enviandoCodigo || _cooldown > 0)
                                ? null
                                : _enviarCodigo,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  AppColors.primary.withValues(alpha: 0.4),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              minimumSize: const Size(72, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _enviandoCodigo
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2),
                                  )
                                : Text(
                                    _cooldown > 0
                                        ? '${_cooldown}s'
                                        : _codigoEnviado
                                            ? 'Reenviar'
                                            : 'Enviar\ncódigo',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                // ── Campo de código (aparece tras enviar) ──
                if (_codigoEnviado && !_emailVerificado) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.info_outline,
                          color: AppColors.primary, size: 14),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Enviamos el código a ${_emailCtrl.text.trim()}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _codigoCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    autofocus: true,
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 14),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '• • • • • •',
                      hintStyle: const TextStyle(
                          color: AppColors.textHint, letterSpacing: 14),
                      suffixIcon: _verificandoCodigo
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    color: AppColors.primary, strokeWidth: 2),
                              ),
                            )
                          : null,
                    ),
                    onChanged: (val) {
                      final digits = val.replaceAll(RegExp(r'\D'), '');
                      if (digits != val) {
                        _codigoCtrl.value = TextEditingValue(
                          text: digits,
                          selection:
                              TextSelection.collapsed(offset: digits.length),
                        );
                      }
                      if (digits.length == 6) _verificarCodigo(digits);
                    },
                  ),
                ],
                const SizedBox(height: 14),

                // ── Teléfono ──
                _field(_telefonoCtrl, 'Teléfono (opcional)', Icons.phone_outlined,
                    type: TextInputType.phone, next: true, required: false),
                const SizedBox(height: 14),

                // ── Contraseña ──
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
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
                    if (v == null || v.length < 8) return 'Mínimo 8 caracteres';
                    if (!v.contains(RegExp(r'[A-Z]')))
                      return 'Debe tener al menos una mayúscula';
                    if (!v.contains(RegExp(r'[0-9]')))
                      return 'Debe tener al menos un número';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // ── Confirmar contraseña ──
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Confirmar contraseña',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) => v != _passwordCtrl.text
                      ? 'Las contraseñas no coinciden'
                      : null,
                ),
                const SizedBox(height: 8),

                // ── Aviso si no verificó email ──
                if (!_emailVerificado)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      const Icon(Icons.warning_amber_rounded,
                          size: 14, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 4),
                      Text(
                        _codigoEnviado
                            ? 'Ingresa el código para continuar'
                            : 'Debes verificar tu correo para crear la cuenta',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFFF59E0B)),
                      ),
                    ]),
                  ),
                const SizedBox(height: 8),

                // ── Botón crear cuenta ──
                FilledButton(
                  onPressed: (isLoading || !_emailVerificado) ? null : _submit,
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Crear cuenta'),
                ),
                const SizedBox(height: 16),

                // ── Ir al login ──
                Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: const Text.rich(TextSpan(children: [
                      TextSpan(
                          text: '¿Ya tienes cuenta? ',
                          style: TextStyle(color: AppColors.textSecondary)),
                      TextSpan(
                          text: 'Inicia sesión',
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
      ),
    );
  }

  // ── Diálogo post-registro: agregar dirección ─────────────────
  void _mostrarDialogoAgregarDireccion(BuildContext ctx) {
    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Icon(Icons.location_on, color: AppColors.primary),
          SizedBox(width: 8),
          Text('Agregar dirección', style: TextStyle(fontSize: 18)),
        ]),
        content: const Text(
          '¿Quieres agregar tu dirección ahora? Puedes ubicarla en el mapa o usar tu ubicación actual.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () { Navigator.pop(ctx); ctx.go('/home'); },
            child: const Text('Más tarde'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () { Navigator.pop(ctx); _abrirMapaYGuardar(ctx); },
            child: const Text('Agregar ahora'),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirMapaYGuardar(BuildContext ctx) async {
    final result = await abrirMapaPicker(ctx);
    if (!ctx.mounted) return;
    if (result == null) { ctx.go('/home'); return; }
    await _guardarDireccionYNavegar(ctx, result);
  }

  Future<void> _guardarDireccionYNavegar(BuildContext ctx, MapPickerResult result) async {
    try {
      await ApiService.agregarDireccion({
        'calle':        result.calle.isEmpty ? 'Sin calle' : result.calle,
        'numero':       result.numero.isEmpty ? 'S/N' : result.numero,
        'colonia':      result.colonia.isEmpty ? 'Sin colonia' : result.colonia,
        'ciudad':       result.ciudad.isEmpty ? 'Sin ciudad' : result.ciudad,
        'estado':       result.estado.isEmpty ? 'Sin estado' : result.estado,
        'codigoPostal': result.codigoPostal.isEmpty ? '00000' : result.codigoPostal,
        'latitud':      result.latitud,
        'longitud':     result.longitud,
        'esPrincipal':  true,
      });
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          const SnackBar(content: Text('Dirección guardada correctamente')),
        );
        ctx.go('/home');
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(content: Text('No se pudo guardar la dirección: $e')),
        );
        ctx.go('/home');
      }
    }
  }

  Widget _field(
    TextEditingController ctrl, String label, IconData icon, {
    TextInputType type = TextInputType.text,
    bool next = false, bool required = true,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      textInputAction: next ? TextInputAction.next : TextInputAction.done,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: validator ??
          (v) => (required && (v == null || v.trim().isEmpty))
              ? '$label obligatorio'
              : null,
    );
  }
}
