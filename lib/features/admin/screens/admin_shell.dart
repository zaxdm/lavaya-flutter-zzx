// features/admin/screens/admin_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'admin_dashboard_screen.dart';
import 'admin_pedidos_screen.dart';
import 'admin_usuarios_screen.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});
  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _tab = 0;
  final _screens = const [
    AdminDashboardScreen(),
    AdminPedidosScreen(),
    AdminUsuariosScreen(),
  ];

  void _abrirPerfil() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // Pasar el callback de logout desde el estado padre, que siempre persiste
      builder: (_) => _AdminPerfilSheet(
        parentContext: context,
        onLogout: () => ref.read(authStateProvider.notifier).logout(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull?.user;

    return Scaffold(
      appBar: AppBar(
        // ── Avatar / perfil en la izquierda ──────────────────────
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: GestureDetector(
            onTap: _abrirPerfil,
            child: Tooltip(
              message: 'Perfil',
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: Text(
                  '${user?.nombre.isNotEmpty == true ? user!.nombre[0] : 'A'}'
                  '${user?.apellido.isNotEmpty == true ? user!.apellido[0] : ''}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${user?.nombre ?? ''} ${user?.apellido ?? ''}'.trim(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
            const Text(
              'Administrador',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          // ── Botón de notificaciones ──────────────────────────
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notificaciones',
            onPressed: () => _mostrarNotificaciones(context),
          ),
          // ── Menú extra ──────────────────────────────────────
          PopupMenuButton<_AdminAction>(
            icon: const Icon(Icons.more_vert),
            onSelected: (action) => _handleAction(action),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _AdminAction.perfil,
                child: ListTile(
                  leading: Icon(Icons.person_outline),
                  title: Text('Ver perfil'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
              PopupMenuItem(
                value: _AdminAction.cambiarPassword,
                child: ListTile(
                  leading: Icon(Icons.lock_outline),
                  title: Text('Cambiar contraseña'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: _AdminAction.cerrarSesion,
                child: ListTile(
                  leading: Icon(Icons.logout, color: Colors.red),
                  title: Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
            ],
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: _screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined),    activeIcon: Icon(Icons.dashboard),    label: 'Dashboard'),
            BottomNavigationBarItem(icon: Icon(Icons.shopping_bag_outlined),  activeIcon: Icon(Icons.shopping_bag), label: 'Pedidos'),
            BottomNavigationBarItem(icon: Icon(Icons.people_outline),         activeIcon: Icon(Icons.people),       label: 'Usuarios'),
          ],
        ),
      ),
    );
  }

  void _handleAction(_AdminAction action) {
    switch (action) {
      case _AdminAction.perfil:
        _abrirPerfil();
      case _AdminAction.cambiarPassword:
        _mostrarCambiarPassword(context);
      case _AdminAction.cerrarSesion:
        _confirmarCerrarSesion(context);
    }
  }

  void _mostrarNotificaciones(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NotificacionesSheet(),
    );
  }

  void _mostrarCambiarPassword(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CambiarPasswordSheet(),
    );
  }

  void _confirmarCerrarSesion(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              ref.read(authStateProvider.notifier).logout();
            },
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

enum _AdminAction { perfil, cambiarPassword, cerrarSesion }

// ─── Bottom sheet de perfil ───────────────────────────────────
// StatelessWidget (sin ref) — recibe callbacks del padre para evitar
// "Cannot use ref after widget was disposed"
class _AdminPerfilSheet extends StatelessWidget {
  final BuildContext parentContext;
  /// Callback de logout provisto por el padre (ConsumerStatefulWidget)
  final VoidCallback onLogout;

  const _AdminPerfilSheet({
    required this.parentContext,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    // Leer el usuario una sola vez del InheritedWidget de Riverpod
    // usando ProviderScope.containerOf, que es seguro incluso en StatelessWidget
    final container = ProviderScope.containerOf(context, listen: false);
    final user = container.read(authStateProvider).valueOrNull?.user;

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40, height: 4,
                decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(99)),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    '${user?.nombre.isNotEmpty == true ? user!.nombre[0] : 'A'}'
                    '${user?.apellido.isNotEmpty == true ? user!.apellido[0] : ''}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    '${user?.nombre ?? ''} ${user?.apellido ?? ''}'.trim(),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  Text(user?.email ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  if (user?.telefono != null)
                    Text(user!.telefono!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ])),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('ADMIN', style: TextStyle(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
            const Divider(height: 24),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                children: [
                  _opcion(
                    icon: Icons.notifications_outlined,
                    label: 'Notificaciones',
                    onTap: () {
                      // Cerrar este sheet y abrir el nuevo desde el padre
                      Navigator.of(context).pop();
                      showModalBottomSheet(
                        context: parentContext,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => const _NotificacionesSheet(),
                      );
                    },
                  ),
                  _opcion(
                    icon: Icons.lock_outline,
                    label: 'Cambiar contraseña',
                    onTap: () {
                      Navigator.of(context).pop();
                      showModalBottomSheet(
                        context: parentContext,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => const _CambiarPasswordSheet(),
                      );
                    },
                  ),
                  _opcion(
                    icon: Icons.info_outline,
                    label: 'Versión de la app',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'LavaYa',
                      applicationVersion: '1.0.0',
                      applicationLegalese: '© 2026 LavaYa',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _opcion(
                    icon: Icons.logout,
                    label: 'Cerrar sesión',
                    color: AppColors.error,
                    onTap: () {
                      Navigator.of(context).pop();
                      showDialog(
                        context: parentContext,
                        builder: (dialogCtx) => AlertDialog(
                          title: const Text('Cerrar sesión'),
                          content: const Text('¿Estás seguro?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(dialogCtx).pop(),
                              child: const Text('Cancelar'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                              onPressed: () {
                                Navigator.of(dialogCtx).pop();
                                onLogout();
                              },
                              child: const Text('Cerrar sesión'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _opcion({required IconData icon, required String label, required VoidCallback onTap, Color? color}) {
    final c = color ?? AppColors.textPrimary;
    return ListTile(
      leading: Icon(icon, color: c, size: 22),
      title: Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}

// ─── Bottom sheet de notificaciones ──────────────────────────
class _NotificacionesSheet extends StatelessWidget {
  const _NotificacionesSheet();

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: 0.5,
    minChildSize: 0.3,
    maxChildSize: 0.85,
    expand: false,
    builder: (_, controller) => Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(99)),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(children: [
              Icon(Icons.notifications_outlined, color: AppColors.primary, size: 22),
              SizedBox(width: 10),
              Text('Notificaciones', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ]),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              children: const [
                Center(
                  child: Column(
                    children: [
                      SizedBox(height: 32),
                      Icon(Icons.notifications_off_outlined, size: 48, color: AppColors.textHint),
                      SizedBox(height: 12),
                      Text('Sin notificaciones', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      SizedBox(height: 6),
                      Text(
                        'Las notificaciones de nuevos pedidos\naparecerán aquí.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppColors.textHint),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

// ─── Bottom sheet de cambiar contraseña ──────────────────────
class _CambiarPasswordSheet extends StatefulWidget {
  const _CambiarPasswordSheet();
  @override
  State<_CambiarPasswordSheet> createState() => _CambiarPasswordSheetState();
}

class _CambiarPasswordSheetState extends State<_CambiarPasswordSheet> {
  final _form       = GlobalKey<FormState>();
  final _actualCtrl = TextEditingController();
  final _nuevaCtrl  = TextEditingController();
  final _confirmCtrl= TextEditingController();
  bool _obscure1 = true, _obscure2 = true, _obscure3 = true;
  bool _loading  = false;
  String? _error;

  @override
  void dispose() {
    _actualCtrl.dispose(); _nuevaCtrl.dispose(); _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await ApiService.cambiarPassword({
        'passwordActual': _actualCtrl.text,
        'nuevaPassword':  _nuevaCtrl.text,
      });
      if (!mounted) return;
      // Capturar messenger ANTES de cerrar el sheet
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Contraseña actualizada correctamente'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      String msg = e.toString();
      if (msg.contains('message:')) msg = msg.split('message:').last.trim().replaceAll('}', '').trim();
      setState(() { _error = msg; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(children: [
                  Icon(Icons.lock_outline, color: AppColors.primary, size: 22),
                  SizedBox(width: 10),
                  Text('Cambiar contraseña', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                    ]),
                  ),
                  const SizedBox(height: 16),
                ],
                _passField(_actualCtrl, 'Contraseña actual', _obscure1, () => setState(() => _obscure1 = !_obscure1),
                    validator: (v) => (v == null || v.isEmpty) ? 'Requerida' : null),
                const SizedBox(height: 14),
                _passField(_nuevaCtrl, 'Nueva contraseña', _obscure2, () => setState(() => _obscure2 = !_obscure2),
                    validator: (v) {
                      if (v == null || v.length < 8) return 'Mínimo 8 caracteres';
                      if (!v.contains(RegExp(r'[A-Z]'))) return 'Debe tener al menos una mayúscula';
                      if (!v.contains(RegExp(r'[0-9]'))) return 'Debe tener al menos un número';
                      return null;
                    }),
                const SizedBox(height: 14),
                _passField(_confirmCtrl, 'Confirmar nueva contraseña', _obscure3, () => setState(() => _obscure3 = !_obscure3),
                    validator: (v) => v != _nuevaCtrl.text ? 'Las contraseñas no coinciden' : null),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _loading ? null : _guardar,
                  child: _loading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Guardar cambios'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _passField(TextEditingController ctrl, String label, bool obscure, VoidCallback toggleObscure, {String? Function(String?)? validator}) =>
    TextFormField(
      controller: ctrl,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: toggleObscure,
        ),
      ),
      validator: validator,
    );
}
