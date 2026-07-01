// features/perfil/screens/perfil_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';

// ─── Datos de contacto reales de LavaYa ──────────────────────────
// Número en formato internacional SIN '+', SIN espacios, SIN guiones.
// Ej: Perú +51 987 654 321 -> '51987654321'
const String kWhatsappNumero = '51906706274';
const String kCorreoSoporte  = 'stebandioses@gmail.com';

class PerfilScreen extends ConsumerWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull?.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        children: [
          // ─── Header ───────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(24),
            color: Colors.white,
            child: Row(children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  '${user?.nombre[0] ?? ''}${user?.apellido[0] ?? ''}',
                  style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user?.nombreCompleto ?? '',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                Text(user?.email ?? '',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                if (user?.telefono != null)
                  Text(user!.telefono!,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ])),
              IconButton(
                onPressed: () => context.push('/perfil/editar'),
                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              ),
            ]),
          ),

          const SizedBox(height: 12),

          _Section(items: [
            _Item('Mis direcciones', Icons.location_on_outlined,
                () => context.push('/perfil/direcciones')),
            _Item('Mis pedidos', Icons.receipt_long_outlined,
                () => context.push('/historial')),
            _Item('Mis puntos', Icons.star_outline,
                () => context.push('/fidelizacion')),
          ]),

          const SizedBox(height: 8),

          _Section(items: [
            _Item('Notificaciones', Icons.notifications_outlined,
                () => _abrirNotificaciones(context)),
            _Item('Ayuda y soporte', Icons.help_outline,
                () => _abrirAyuda(context)),
            _Item('Términos y privacidad', Icons.privacy_tip_outlined,
                () => _abrirTerminos(context)),
          ]),

          const SizedBox(height: 8),

          _Section(items: [
            _Item('Eliminar cuenta', Icons.delete_forever_outlined,
                () => _confirmarEliminarCuenta(context, ref),
                color: AppColors.error),
            _Item('Cerrar sesión', Icons.logout, () async {
              await ref.read(authStateProvider.notifier).logout();
            }, color: AppColors.error),
          ]),

          const SizedBox(height: 32),
          const Center(
            child: Text('LavaYa v1.0.0',
              style: TextStyle(color: AppColors.textHint, fontSize: 12)),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ─── Notificaciones ───────────────────────────────────────────
  void _abrirNotificaciones(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _NotificacionesSheet(),
    );
  }

  // ─── Ayuda ────────────────────────────────────────────────────
  void _abrirAyuda(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _AyudaScreen()),
    );
  }

  // ─── Términos ─────────────────────────────────────────────────
  void _abrirTerminos(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _TerminosScreen()),
    );
  }

  void _confirmarEliminarCuenta(BuildContext context, WidgetRef ref) {
    final rootContext = context;
    var eliminando = false;

    showDialog<void>(
      context: rootContext,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Eliminar cuenta'),
          content: const Text(
            'Solo puedes eliminar tu cuenta si no tienes pedidos pendientes o activos. '
            'Esta accion cerrara tu sesion y no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: eliminando ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: eliminando ? null : () async {
                setDialogState(() => eliminando = true);
                try {
                  await ApiService.eliminarCuenta();
                  await ref.read(authStateProvider.notifier).logout();
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  if (rootContext.mounted) {
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      const SnackBar(content: Text('Cuenta eliminada correctamente')),
                    );
                  }
                } catch (e) {
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  if (rootContext.mounted) {
                    ScaffoldMessenger.of(rootContext).showSnackBar(
                      SnackBar(content: Text(_mensajeEliminarCuenta(e))),
                    );
                  }
                }
              },
              child: eliminando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Eliminar'),
            ),
          ],
        ),
      ),
    );
  }

  String _mensajeEliminarCuenta(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] != null) return data['error'].toString();
    }
    return 'No se pudo eliminar la cuenta. Intenta nuevamente.';
  }
}

// ════════════════════════════════════════════════════════════════
// HELPERS DE CONTACTO (WhatsApp / Email)
// ════════════════════════════════════════════════════════════════

/// Abre un chat de WhatsApp con [kWhatsappNumero], opcionalmente
/// con un mensaje precargado.
Future<void> abrirWhatsApp(BuildContext context, {String? mensaje}) async {
  final texto = mensaje != null ? '?text=${Uri.encodeComponent(mensaje)}' : '';
  final uri = Uri.parse('https://wa.me/$kWhatsappNumero$texto');

  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir WhatsApp')),
    );
  }
}

/// Abre la app de correo predeterminada con destinatario, asunto
/// y cuerpo precargados.
Future<void> abrirCorreo(BuildContext context, {String? asunto, String? cuerpo}) async {
  final uri = Uri(
    scheme: 'mailto',
    path: kCorreoSoporte,
    queryParameters: {
      if (asunto != null) 'subject': asunto,
      if (cuerpo != null) 'body': cuerpo,
    },
  );

  final ok = await launchUrl(uri);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir la app de correo')),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// NOTIFICACIONES
// ════════════════════════════════════════════════════════════════
class _NotificacionesSheet extends StatefulWidget {
  const _NotificacionesSheet();
  @override
  State<_NotificacionesSheet> createState() => _NotificacionesSheetState();
}

class _NotificacionesSheetState extends State<_NotificacionesSheet> {
  bool _pedidoActualizado = true;
  bool _promociones       = false;
  bool _recordatorios     = true;
  bool _sonido            = true;

  static const _kPedido   = 'notif_pedido';
  static const _kPromo    = 'notif_promo';
  static const _kRecord   = 'notif_record';
  static const _kSonido   = 'notif_sonido';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _pedidoActualizado = p.getBool(_kPedido)  ?? true;
      _promociones       = p.getBool(_kPromo)   ?? false;
      _recordatorios     = p.getBool(_kRecord)  ?? true;
      _sonido            = p.getBool(_kSonido)  ?? true;
    });
  }

  Future<void> _guardar(String key, bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4,
          decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        const Text('Notificaciones',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Elige qué alertas deseas recibir',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        _toggleRow(Icons.local_shipping_outlined, 'Estado de mis pedidos',
          'Actualizaciones cuando tu pedido cambia de estado',
          _pedidoActualizado, (v) { setState(() => _pedidoActualizado = v); _guardar(_kPedido, v); }),
        _toggleRow(Icons.campaign_outlined, 'Promociones y ofertas',
          'Descuentos especiales y novedades de LavaYa',
          _promociones, (v) { setState(() => _promociones = v); _guardar(_kPromo, v); }),
        _toggleRow(Icons.alarm_outlined, 'Recordatorios de recojo',
          'Te avisamos 1 hora antes de la recolección',
          _recordatorios, (v) { setState(() => _recordatorios = v); _guardar(_kRecord, v); }),
        const Divider(height: 24),
        _toggleRow(Icons.volume_up_outlined, 'Sonido',
          'Reproducir sonido con las notificaciones',
          _sonido, (v) { setState(() => _sonido = v); _guardar(_kSonido, v); }),
      ]),
    );
  }

  Widget _toggleRow(IconData icon, String titulo, String sub, bool value, ValueChanged<bool> onChange) =>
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
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ])),
        Switch(
          value: value,
          onChanged: onChange,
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
    (q: '¿Cómo hago un pedido?',
     a: 'Desde la pantalla de inicio toca "Nuevo pedido". Selecciona la dirección donde recogeremos tu ropa, elige las prendas, programa la fecha y hora de recojo, revisa el resumen y confirma el pago.'),
    (q: '¿Cuánto tiempo tarda?',
     a: 'El tiempo estándar es de 24 a 48 horas desde la recolección hasta la entrega. Para pedidos urgentes contacta a nuestro soporte.'),
    (q: '¿Cómo se calcula el precio?',
     a: 'El precio base es de S/25 por prenda para pedidos de hasta 10 prendas. Para pedidos mayores se aplica un cargo extra que puedes ver en el catálogo de prendas.'),
    (q: '¿Puedo cancelar mi pedido?',
     a: 'Puedes cancelar tu pedido mientras esté en estado "Pendiente" o "Confirmado". Una vez recolectado ya no es posible cancelar. Ve a Mis pedidos → toca el pedido → Cancelar.'),
    (q: '¿Cómo funciona PayPal?',
     a: 'Al seleccionar PayPal serás redirigido al portal seguro de PayPal. Puedes pagar con tu cuenta PayPal o con tarjeta. El cargo se procesa al confirmar el pedido.'),
    (q: '¿Qué son los puntos?',
     a: 'Ganas 1 punto por cada prenda lavada. Con 50 puntos obtienes S/5 de descuento en tu próximo pedido. Los puntos se acumulan y nunca expiran con membresía activa.'),
    (q: '¿Cómo me comunico con el repartidor?',
     a: 'En la pantalla de seguimiento verás el nombre y teléfono de tu repartidor asignado. Puedes llamarle directamente desde ahí.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Ayuda y soporte')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Contacto directo
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF1D4ED8)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Contacto directo',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Lunes a sábado 8:00 – 03:00',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 14),
              Row(children: [
                _contactBtn(
                  icon: Icons.chat_outlined,
                  label: 'WhatsApp',
                  color: const Color(0xFF25D366),
                  onTap: () => abrirWhatsApp(
                    context,
                    mensaje: 'Hola, necesito ayuda con mi pedido en LavaYa.',
                  ),
                ),
                const SizedBox(width: 10),
                _contactBtn(
                  icon: Icons.email_outlined,
                  label: 'Correo',
                  color: Colors.white.withValues(alpha: 0.25),
                  onTap: () => abrirCorreo(
                    context,
                    asunto: 'Soporte LavaYa',
                  ),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 24),
          const Text('Preguntas frecuentes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ..._faqs.map((f) => _FaqTile(pregunta: f.q, respuesta: f.a)),
          const SizedBox(height: 20),
          const Center(child: Text('LavaYa v1.0.0',
            style: TextStyle(fontSize: 12, color: AppColors.textHint))),
        ],
      ),
    );
  }

  Widget _contactBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
    Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
        ),
      ),
    );
}

class _FaqTile extends StatefulWidget {
  final String pregunta, respuesta;
  const _FaqTile({required this.pregunta, required this.respuesta});
  @override
  State<_FaqTile> createState() => _FaqTileState();
}
class _FaqTileState extends State<_FaqTile> {
  bool _open = false;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: Column(children: [
      ListTile(
        title: Text(widget.pregunta,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        trailing: AnimatedRotation(
          turns: _open ? 0.5 : 0,
          duration: const Duration(milliseconds: 200),
          child: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
        ),
        onTap: () => setState(() => _open = !_open),
      ),
      if (_open)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Text(widget.respuesta,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
        ),
    ]),
  );
}

// ════════════════════════════════════════════════════════════════
// TÉRMINOS Y PRIVACIDAD
// ════════════════════════════════════════════════════════════════
class _TerminosScreen extends StatelessWidget {
  const _TerminosScreen();

  static const _secciones = [
    (t: 'Términos del servicio', c:
      'Al usar LavaYa aceptas estos términos. El servicio consiste en la recolección, '
      'lavado y entrega de ropa a domicilio. LavaYa se reserva el derecho de modificar '
      'los precios y condiciones con previo aviso de 7 días.'),
    (t: 'Responsabilidad de prendas', c:
      'LavaYa trata cada prenda con cuidado profesional. En caso de daño comprobado '
      'causado por nuestro servicio, se reembolsará hasta el valor declarado de la prenda. '
      'No nos hacemos responsables de daños preexistentes no reportados al momento de la recolección.'),
    (t: 'Pagos y cancelaciones', c:
      'El pago se procesa al confirmar el pedido (PayPal) o al momento de la entrega (efectivo). '
      'Las cancelaciones son gratuitas antes de la recolección. Una vez recolectado no hay reembolso '
      'excepto por falla comprobada del servicio.'),
    (t: 'Datos personales', c:
      'Recopilamos nombre, correo, teléfono y dirección para brindar el servicio. '
      'Usamos ubicación GPS solo durante el seguimiento activo de pedidos. '
      'No vendemos tus datos a terceros bajo ningún concepto.'),
    (t: 'Ubicación y GPS', c:
      'La app solicita permiso de ubicación para facilitar la selección de direcciones '
      'y el seguimiento del repartidor. Puedes revocar el permiso en cualquier momento '
      'desde la configuración de tu dispositivo.'),
    (t: 'Puntos y membresías', c:
      'Los puntos acumulados no tienen valor monetario directo y solo aplican como descuento '
      'en pedidos de LavaYa. Las membresías son renovaciones mensuales y pueden cancelarse '
      'en cualquier momento sin penalización adicional.'),
    (t: 'Contacto', c:
      'Para ejercer derechos de privacidad (acceso, rectificación, cancelación u oposición) '
      'o reportar incidencias, escríbenos a soporte@lavaya.com'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Términos y privacidad')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.privacy_tip_outlined, color: AppColors.primary, size: 18),
                SizedBox(width: 8),
                Text('Términos y Política de Privacidad',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ]),
              const SizedBox(height: 6),
              Text('Última actualización: enero 2025',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              const Text(
                'Al usar LavaYa aceptas nuestros términos y política de privacidad. '
                'Tu confianza es nuestra prioridad.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          ..._secciones.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.t, style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 8),
                  Text(s.c, style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
                ]),
              ),
            ),
          )),
          const SizedBox(height: 8),
          const Center(child: Text('soporte@lavaya.com',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary))),
          const SizedBox(height: 4),
          const Center(child: Text('© 2026 LavaYa. Todos los derechos reservados.',
            style: TextStyle(fontSize: 11, color: AppColors.textHint))),
        ],
      ),
    );
  }
}

// ─── Widgets ─────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final List<_Item> items;
  const _Section({required this.items});
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: Column(
      children: items.map((item) => ListTile(
        leading: Icon(item.icon, color: item.color ?? AppColors.textSecondary, size: 22),
        title: Text(item.label,
          style: TextStyle(fontSize: 14, color: item.color ?? AppColors.textPrimary)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
        onTap: item.onTap,
      )).toList(),
    ),
  );
}

class _Item {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  const _Item(this.label, this.icon, this.onTap, {this.color});
}
