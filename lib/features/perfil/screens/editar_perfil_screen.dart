// features/perfil/screens/editar_perfil_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/api_service.dart';
import '../../../shared/widgets/camera_screen.dart';
import '../../auth/providers/auth_provider.dart';

class EditarPerfilScreen extends ConsumerStatefulWidget {
  const EditarPerfilScreen({super.key});
  @override
  ConsumerState<EditarPerfilScreen> createState() => _State();
}

class _State extends ConsumerState<EditarPerfilScreen> {
  final _form      = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _apellido;
  late final TextEditingController _telefono;

  bool    _saving       = false;
  bool    _subiendoFoto = false;
  String? _fotoUrl;        // URL actual (desde el servidor o recién subida)
  File?   _fotoLocal;      // preview local antes de confirmar

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).valueOrNull?.user;
    _nombre   = TextEditingController(text: user?.nombre   ?? '');
    _apellido = TextEditingController(text: user?.apellido ?? '');
    _telefono = TextEditingController(text: user?.telefono ?? '');
    _fotoUrl  = user?.fotoPerfil;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _telefono.dispose();
    super.dispose();
  }

  // ── Selección de imagen ───────────────────────────────────────
  Future<void> _seleccionarFoto() async {
    // Mostrar bottom sheet para elegir fuente
    final usarCamara = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.pop(ctx, true),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Elegir de la galería'),
            onTap: () => Navigator.pop(ctx, false),
          ),
        ]),
      ),
    );
    if (usarCamara == null) return;

    String? fotoPath;

    if (usarCamara) {
      // ── Cámara: usar CameraScreen (dentro de la misma Activity de Flutter).
      // Así Android no puede matar la Activity mientras la cámara está abierta.
      fotoPath = await CameraScreen.capturar(context, imageQuality: 80);
    } else {
      // ── Galería: image_picker sigue siendo válido aquí porque no hay salto
      // a una Activity de cámara de larga duración.
      final status = await Permission.photos.request();
      if (status.isPermanentlyDenied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Permiso de galería bloqueado. Actívalo en Ajustes.'),
              backgroundColor: AppColors.error,
              action: SnackBarAction(
                label: 'Ajustes',
                textColor: Colors.white,
                onPressed: openAppSettings,
              ),
            ),
          );
        }
        return;
      }
      if (!status.isGranted) return;

      final picker = ImagePicker();
      final foto = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      fotoPath = foto?.path;
    }

    if (fotoPath == null) return;

    setState(() {
      _fotoLocal    = File(fotoPath!);
      _subiendoFoto = true;
    });

    try {
      final url = await ApiService.subirFotoPerfil(fotoPath);
      setState(() {
        _fotoUrl      = url;
        _subiendoFoto = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto actualizada correctamente'),
            backgroundColor: AppColors.success,
          ),
        );
      }
      // Actualizar el estado de auth con la nueva URL
      final user = ref.read(authStateProvider).valueOrNull?.user;
      if (user != null) {
        await ApiService.actualizarPerfil({'fotoPerfil': url});
        await ref.read(authStateProvider.notifier).updateUser(
          user.copyWith(fotoPerfil: url),
        );
      }
    } catch (e) {
      setState(() { _fotoLocal = null; _subiendoFoto = false; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al subir foto: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  // ── Guardar datos de perfil ───────────────────────────────────
  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final actualizado = await ApiService.actualizarPerfil({
        'nombre':   _nombre.text.trim(),
        'apellido': _apellido.text.trim(),
        'telefono': _telefono.text.trim().isEmpty ? null : _telefono.text.trim(),
        if (_fotoUrl != null) 'fotoPerfil': _fotoUrl,
      });
      await ref.read(authStateProvider.notifier).updateUser(actualizado);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil actualizado')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              // ── Foto de perfil ────────────────────────────────
              Center(
                child: GestureDetector(
                  onTap: _subiendoFoto ? null : _seleccionarFoto,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      // Avatar
                      Container(
                        width: 100, height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: _subiendoFoto
                              ? Container(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                )
                              : _fotoLocal != null
                                  ? Image.file(_fotoLocal!, fit: BoxFit.cover)
                                  : _fotoUrl != null
                                      ? Image.network(
                                          _fotoUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => _avatarInicial(),
                                        )
                                      : _avatarInicial(),
                        ),
                      ),
                      // Botón cámara
                      Container(
                        width: 30, height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 6)],
                        ),
                        child: Icon(
                          _subiendoFoto ? Icons.hourglass_bottom : Icons.camera_alt,
                          color: Colors.white, size: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Toca para cambiar foto',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),

              // ── Campos de texto ───────────────────────────────
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _apellido,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Apellido',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _telefono,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Teléfono (opcional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 28),

              // ── Botón guardar ─────────────────────────────────
              FilledButton.icon(
                onPressed: (_saving || _subiendoFoto) ? null : _guardar,
                icon: _saving
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Guardando...' : 'Guardar cambios'),
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarInicial() {
    final user = ref.read(authStateProvider).valueOrNull?.user;
    final ini  = '${user?.nombre?[0] ?? ''}${user?.apellido?[0] ?? ''}';
    return Container(
      color: AppColors.primary.withValues(alpha: 0.12),
      child: Center(
        child: Text(
          ini.isEmpty ? '?' : ini,
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.primary),
        ),
      ),
    );
  }
}
