// features/repartidor/screens/repartidor_perfil_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/repartidor_provider.dart';

class RepartidorPerfilScreen extends ConsumerWidget {
  const RepartidorPerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user  = ref.watch(authStateProvider).valueOrNull?.user;
    final state = ref.watch(repartidorProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ─── Avatar + info ──────────────────────────────────────
          Center(
            child: Column(children: [
              Container(
                width: 80, height: 80,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, Color(0xFF6366F1)],
                  ),
                ),
                child: Center(
                  child: Text(
                    '${(user?.nombre ?? '').isNotEmpty ? user!.nombre[0] : ''}${(user?.apellido ?? '').isNotEmpty ? user!.apellido[0] : ''}',
                    style: const TextStyle(
                      color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${user?.nombre ?? ''} ${user?.apellido ?? ''}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                user?.email ?? '',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Repartidor LavaYa',
                  style: TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 24),

          // ─── Stats de rendimiento ───────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text(
                  'Mi rendimiento',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  _statItem('Activos', '${state.misPedidos.length}',
                      Icons.local_shipping_outlined, AppColors.primary),
                  _statItem('Disponibles', '${state.pedidosDisponibles.length}',
                      Icons.inbox_outlined, AppColors.success),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 14),

          // ─── Opciones ───────────────────────────────────────────
          Card(
            child: Column(children: [
              _opcion(
                Icons.notifications_outlined,
                'Notificaciones',
                onTap: () => _abrirNotificaciones(context),
              ),
              _opcion(
                Icons.help_outline,
                'Ayuda y soporte',
                onTap: () => _abrirAyuda(context),
              ),
              _opcion(
                Icons.privacy_tip_outlined,
                'Política de privacidad',
                onTap: () => _abrirPoliticas(context),
              ),
            ]),
          ),
          const SizedBox(height: 14),

          // ─── Cerrar sesión ──────────────────────────────────────
          Card(
            child: _opcion(
              Icons.logout,
              'Cerrar sesión',
              color: AppColors.error,
              onTap: () => ref.read(authStateProvider.notifier).logout(),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Notificaciones ──────────────────────────────────────────
  void _abrirNotificaciones(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _NotificacionesSheet(),
    );
  }

  // ─── Ayuda y soporte ─────────────────────────────────────────
  void _abrirAyuda(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _AyudaScreen()),
    );
  }

  // ─── Política de privacidad ───────────────────────────────────
  void _abrirPoliticas(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _PoliticasScreen()),
    );
  }
}

// ─── Widgets reutilizables ────────────────────────────────────

Widget _statItem(String label, String value, IconData icon, Color color) =>
    Expanded(
      child: Column(children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ]),
    );

Widget _opcion(
  IconData icon,
  String label, {
  Color? color,
  required VoidCallback onTap,
}) =>
    ListTile(
      leading: Icon(icon, color: color ?? AppColors.textSecondary, size: 22),
      title: Text(label,
          style: TextStyle(color: color ?? AppColors.textPrimary, fontSize: 14)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
      onTap: onTap,
    );

// ════════════════════════════════════════════════════════════════
// NOTIFICACIONES BOTTOM SHEET
// ════════════════════════════════════════════════════════════════

class _NotificacionesSheet extends StatefulWidget {
  const _NotificacionesSheet();

  @override
  State<_NotificacionesSheet> createState() => _NotificacionesSheetState();
}

class _NotificacionesSheetState extends State<_NotificacionesSheet> {
  bool _nuevoPedido   = true;
  bool _cambioEstado  = true;
  bool _sonido        = true;
  bool _vibracion     = true;

  static const _kNuevoPedido  = 'rep_notif_nuevo_pedido';
  static const _kCambioEstado = 'rep_notif_cambio_estado';
  static const _kSonido       = 'rep_notif_sonido';
  static const _kVibracion    = 'rep_notif_vibracion';

  @override
  void initState() {
    super.initState();
    _cargarPrefs();
  }

  Future<void> _cargarPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _nuevoPedido  = p.getBool(_kNuevoPedido)  ?? true;
      _cambioEstado = p.getBool(_kCambioEstado) ?? true;
      _sonido       = p.getBool(_kSonido)       ?? true;
      _vibracion    = p.getBool(_kVibracion)    ?? true;
    });
  }

  Future<void> _guardar(String key, bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Container(
          width: 40, height: 4,
          decoration: BoxDecoration(
            color: AppColors.divider,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Notificaciones',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        const Text(
          'Elige qué alertas deseas recibir',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        _switchTile(
          icon: Icons.local_shipping_outlined,
          titulo: 'Nuevo pedido disponible',
          subtitulo: 'Aviso cuando haya pedidos sin asignar',
          valor: _nuevoPedido,
          onChanged: (v) {
            setState(() => _nuevoPedido = v);
            _guardar(_kNuevoPedido, v);
          },
        ),
        _switchTile(
          icon: Icons.sync_outlined,
          titulo: 'Cambio de estado',
          subtitulo: 'Actualización del estado de tus pedidos',
          valor: _cambioEstado,
          onChanged: (v) {
            setState(() => _cambioEstado = v);
            _guardar(_kCambioEstado, v);
          },
        ),
        const Divider(height: 24),
        _switchTile(
          icon: Icons.volume_up_outlined,
          titulo: 'Sonido',
          subtitulo: 'Reproducir sonido al recibir alertas',
          valor: _sonido,
          onChanged: (v) {
            setState(() => _sonido = v);
            _guardar(_kSonido, v);
          },
        ),
        _switchTile(
          icon: Icons.vibration_outlined,
          titulo: 'Vibración',
          subtitulo: 'Vibrar al recibir alertas',
          valor: _vibracion,
          onChanged: (v) {
            setState(() => _vibracion = v);
            _guardar(_kVibracion, v);
          },
        ),
      ]),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String titulo,
    required String subtitulo,
    required bool valor,
    required ValueChanged<bool> onChanged,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              Text(subtitulo,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ),
          Switch(
            value: valor,
            onChanged: onChanged,
            activeThumbColor: AppColors.primary,
          ),
        ]),
      );
}

// ════════════════════════════════════════════════════════════════
// AYUDA Y SOPORTE
// ════════════════════════════════════════════════════════════════

class _AyudaScreen extends StatelessWidget {
  const _AyudaScreen();

  static const _faqs = [
    (
      q: '¿Cómo acepto un pedido?',
      a: 'En el Dashboard verás los pedidos disponibles. Toca "Aceptar pedido" en cualquiera de ellos. El pedido pasará a estado CONFIRMADO y aparecerá en tu lista de pedidos activos.',
    ),
    (
      q: '¿Qué hago si no puedo recoger un pedido?',
      a: 'Contacta al soporte de LavaYa a través de WhatsApp o correo para reasignar el pedido. No canceles el pedido por tu cuenta sin avisar primero.',
    ),
    (
      q: '¿Cómo cambio mi estado a Disponible?',
      a: 'Ve al Dashboard y en la tarjeta "Disponibilidad" toca el botón "Disponible". Solo puedes cambiarlo si no tienes pedidos activos pendientes.',
    ),
    (
      q: '¿Qué significa cada estado del pedido?',
      a: 'CONFIRMADO: aceptaste el pedido.\nRECOLECTADO: recogiste la ropa del cliente y la entregaste en lavandería (quedas libre).\nEN CAMINO: llevas la ropa al cliente.\nENTREGADO: completaste la entrega.',
    ),
    (
      q: '¿Cómo registro el pago en efectivo?',
      a: 'Al marcar el pedido como ENTREGADO, si el método de pago es efectivo el sistema lo registra automáticamente. Asegúrate de cobrar el monto indicado en el detalle del pedido.',
    ),
    (
      q: 'Mi cuenta aparece como inactiva, ¿qué hago?',
      a: 'El administrador puede cambiar tu estado. Contacta a tu coordinador de LavaYa para que reactive tu cuenta.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Ayuda y soporte')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ─── Contacto directo ─────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF1D4ED8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(
                'Contacto directo',
                style: TextStyle(
                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Lunes a viernes 8:00 – 03:00',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Row(children: [
                _contactBtn(
                  context,
                  icon: Icons.chat_outlined,
                  label: 'WhatsApp',
                  color: const Color(0xFF25D366),
                ),
                const SizedBox(width: 10),
                _contactBtn(
                  context,
                  icon: Icons.email_outlined,
                  label: 'Correo',
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 24),

          // ─── Preguntas frecuentes ─────────────────────────────
          const Text(
            'Preguntas frecuentes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ..._faqs.map((faq) => _FaqTile(pregunta: faq.q, respuesta: faq.a)),
          const SizedBox(height: 20),

          // ─── Versión ──────────────────────────────────────────
          Center(
            child: Text(
              'LavaYa Repartidor v1.0.0',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textHint,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactBtn(BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
  }) =>
      Expanded(
        child: GestureDetector(
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Abriendo $label...')),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13,
                  )),
            ]),
          ),
        ),
      );
}

class _FaqTile extends StatefulWidget {
  final String pregunta;
  final String respuesta;
  const _FaqTile({required this.pregunta, required this.respuesta});

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _abierto = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(children: [
        ListTile(
          title: Text(
            widget.pregunta,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          trailing: AnimatedRotation(
            turns: _abierto ? 0.5 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
          ),
          onTap: () => setState(() => _abierto = !_abierto),
        ),
        if (_abierto)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Text(
              widget.respuesta,
              style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary, height: 1.5,
              ),
            ),
          ),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// POLÍTICA DE PRIVACIDAD
// ════════════════════════════════════════════════════════════════

class _PoliticasScreen extends StatelessWidget {
  const _PoliticasScreen();

  static const _secciones = [
    (
      titulo: '1. Información que recopilamos',
      contenido:
          'LavaYa recopila la siguiente información de los repartidores:\n\n'
          '• Datos de registro: nombre, apellido, correo electrónico y teléfono.\n'
          '• Ubicación GPS: cuando la app está en uso activo para asignar y rastrear pedidos.\n'
          '• Historial de servicios: pedidos completados, calificaciones recibidas y rendimiento.',
    ),
    (
      titulo: '2. Uso de la información',
      contenido:
          'La información recopilada se utiliza para:\n\n'
          '• Gestionar la asignación y seguimiento de pedidos.\n'
          '• Calcular calificaciones y estadísticas de rendimiento.\n'
          '• Contactar al repartidor ante incidencias con clientes.\n'
          '• Mejorar la experiencia de uso de la plataforma.',
    ),
    (
      titulo: '3. Ubicación en tiempo real',
      contenido:
          'La ubicación GPS solo se usa durante la ejecución activa de un pedido. '
          'No se recopila ubicación en segundo plano cuando no hay pedidos activos. '
          'Puedes revocar el permiso de ubicación en cualquier momento desde la configuración '
          'de tu dispositivo, aunque esto puede afectar la funcionalidad de la app.',
    ),
    (
      titulo: '4. Compartición de datos',
      contenido:
          'LavaYa no vende ni alquila tu información personal a terceros. '
          'Los datos pueden compartirse con:\n\n'
          '• Clientes: nombre y número de teléfono para coordinar la entrega.\n'
          '• Administradores de LavaYa: para gestión interna del servicio.\n'
          '• Servicios técnicos: proveedores de infraestructura bajo acuerdos de confidencialidad.',
    ),
    (
      titulo: '5. Retención de datos',
      contenido:
          'Tu información se conserva mientras tu cuenta esté activa. '
          'Al solicitar la eliminación de tu cuenta, tus datos personales serán eliminados '
          'en un plazo de 30 días, salvo los registros requeridos por obligaciones legales.',
    ),
    (
      titulo: '6. Tus derechos',
      contenido:
          'Tienes derecho a:\n\n'
          '• Acceder a los datos que tenemos sobre ti.\n'
          '• Solicitar la corrección de datos incorrectos.\n'
          '• Solicitar la eliminación de tu cuenta y datos asociados.\n'
          '• Revocar permisos de ubicación desde tu dispositivo.\n\n'
          'Para ejercer estos derechos, contacta a soporte@lavaya.com',
    ),
    (
      titulo: '7. Seguridad',
      contenido:
          'Implementamos medidas de seguridad técnicas y organizativas para proteger '
          'tu información, incluyendo cifrado en tránsito (HTTPS/TLS) y almacenamiento '
          'seguro de credenciales. Sin embargo, ningún sistema es 100% seguro y no podemos '
          'garantizar la seguridad absoluta de los datos.',
    ),
    (
      titulo: '8. Cambios en esta política',
      contenido:
          'Podemos actualizar esta política de privacidad periódicamente. '
          'Te notificaremos sobre cambios significativos a través de la app. '
          'El uso continuado de la app después de los cambios constituye tu aceptación.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Política de privacidad')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ─── Encabezado ───────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.privacy_tip_outlined, color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  'Política de Privacidad',
                  style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary,
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                'Última actualización: enero 2025',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              const Text(
                'En LavaYa nos comprometemos a proteger tu privacidad. '
                'Esta política explica cómo recopilamos, usamos y protegemos '
                'tu información como repartidor de nuestra plataforma.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              ),
            ]),
          ),
          const SizedBox(height: 20),

          // ─── Secciones ────────────────────────────────────────
          ..._secciones.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      s.titulo,
                      style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.contenido,
                      style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary, height: 1.5,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),

          // ─── Contacto ─────────────────────────────────────────
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Contacto: soporte@lavaya.com',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              '© 2025 LavaYa. Todos los derechos reservados.',
              style: TextStyle(fontSize: 11, color: AppColors.textHint),
            ),
          ),
        ],
      ),
    );
  }
}
