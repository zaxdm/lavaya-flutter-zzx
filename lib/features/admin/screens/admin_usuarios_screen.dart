// features/admin/screens/admin_usuarios_screen.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

// ─── Constantes de planes ──────────────────────────────────────
class _PlanInfo {
  final String tipo;
  final String label;
  final String precio;
  final int descuento;
  final int pedidosGratis;
  final Color color;
  const _PlanInfo({
    required this.tipo, required this.label, required this.precio,
    required this.descuento, required this.pedidosGratis, required this.color,
  });
}

const _planes = [
  _PlanInfo(tipo: 'BASICO',      label: 'Básico',      precio: 'Gratis',    descuento: 0,  pedidosGratis: 0,    color: Color(0xFF64748B)),
  _PlanInfo(tipo: 'PREMIUM',     label: 'Premium',     precio: 'S/149/mes', descuento: 10, pedidosGratis: 3,    color: Color(0xFF2563EB)),
  _PlanInfo(tipo: 'EMPRESARIAL', label: 'Empresarial', precio: 'S/499/mes', descuento: 20, pedidosGratis: 9999, color: Color(0xFF7C3AED)),
];

_PlanInfo _planDeTipo(String? tipo) =>
    _planes.firstWhere((p) => p.tipo == tipo, orElse: () => _planes[0]);

// ─── Pantalla principal ────────────────────────────────────────
class AdminUsuariosScreen extends ConsumerStatefulWidget {
  const AdminUsuariosScreen({super.key});
  @override
  ConsumerState<AdminUsuariosScreen> createState() => _State();
}

class _State extends ConsumerState<AdminUsuariosScreen> {
  List<Map<String, dynamic>> _usuarios = [];
  bool _loading = true;
  String _filtroRol = '';
  String _buscar = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.getUsuariosAdmin(
        rol: _filtroRol.isEmpty ? null : _filtroRol,
      );
      setState(() => _usuarios = res);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar usuarios: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _rolColor(String rol) => switch (rol) {
    'ADMIN'      => AppColors.error,
    'EMPLEADO'   => const Color(0xFF7C3AED),
    'REPARTIDOR' => AppColors.primary,
    _            => AppColors.textSecondary,
  };

  List<Map<String, dynamic>> get _usuariosFiltrados {
    if (_buscar.isEmpty) return _usuarios;
    final q = _buscar.toLowerCase();
    return _usuarios.where((u) {
      final nombre = '${u['nombre']} ${u['apellido']}'.toLowerCase();
      final email  = (u['email'] as String? ?? '').toLowerCase();
      return nombre.contains(q) || email.contains(q);
    }).toList();
  }

  void _abrirDetalle(Map<String, dynamic> usuario) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MembresiaBottomSheet(
        usuario: usuario,
        onChanged: _load,
      ),
    );
  }

  Future<void> _abrirCrearUsuario() async {
    final creado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CrearUsuarioDialog(),
    );
    if (creado == true) _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      title: Text('Usuarios (${_usuariosFiltrados.length})'),
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        PopupMenuButton<String>(
          icon: const Icon(Icons.filter_list),
          onSelected: (v) { setState(() => _filtroRol = v); _load(); },
          itemBuilder: (_) => const [
            PopupMenuItem(value: '',          child: Text('Todos')),
            PopupMenuItem(value: 'CLIENTE',    child: Text('Clientes')),
            PopupMenuItem(value: 'REPARTIDOR', child: Text('Repartidores')),
            PopupMenuItem(value: 'EMPLEADO',   child: Text('Empleados')),
            PopupMenuItem(value: 'ADMIN',      child: Text('Admins')),
          ],
        ),
      ],
    ),
    floatingActionButton: kIsWeb
        ? FloatingActionButton.extended(
            onPressed: _abrirCrearUsuario,
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('Nuevo usuario'),
          )
        : null,
    body: Column(
      children: [
        // ── Buscador ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => _buscar = v),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o email...',
              prefixIcon: const Icon(Icons.search, size: 20),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        // ── Lista ──
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _usuariosFiltrados.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.people_outline, size: 56, color: AppColors.textHint),
                          const SizedBox(height: 12),
                          const Text('No hay usuarios', style: TextStyle(color: AppColors.textSecondary)),
                          if (kIsWeb) ...[
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _abrirCrearUsuario,
                              icon: const Icon(Icons.person_add_outlined),
                              label: const Text('Crear primer usuario'),
                            ),
                          ],
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: _usuariosFiltrados.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (_, i) {
                        final u = _usuariosFiltrados[i];
                        return _UsuarioCard(
                          usuario: u,
                          rolColor: _rolColor(u['rol'] as String? ?? ''),
                          onTap: () => _abrirDetalle(u),
                        );
                      },
                    ),
        ),
      ],
    ),
  );
}

// ─── Card de usuario ──────────────────────────────────────────
class _UsuarioCard extends StatelessWidget {
  final Map<String, dynamic> usuario;
  final Color rolColor;
  final VoidCallback onTap;
  const _UsuarioCard({required this.usuario, required this.rolColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final rol     = usuario['rol']    as String? ?? '';
    final activo  = usuario['activo'] as bool?   ?? true;
    final nombre  = usuario['nombre'] as String? ?? '?';
    final apellido= usuario['apellido'] as String? ?? '';
    final email   = usuario['email']  as String? ?? '';
    final membresias = usuario['membresias'] as List? ?? [];
    final membresiaActiva = membresias.cast<Map<String, dynamic>>()
        .where((m) => (m['estado'] as String? ?? '') == 'ACTIVA')
        .firstOrNull;
    final plan = membresiaActiva != null
        ? _planDeTipo(membresiaActiva['tipo'] as String?)
        : null;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: rolColor.withValues(alpha: 0.15),
                child: Text(
                  '${nombre[0]}${apellido.isNotEmpty ? apellido[0] : ''}',
                  style: TextStyle(color: rolColor, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$nombre $apellido',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(email,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    // Membresía activa (si la hay)
                    if (plan != null)
                      Row(children: [
                        Icon(Icons.card_membership, size: 12, color: plan.color),
                        const SizedBox(width: 4),
                        Text(
                          plan.label,
                          style: TextStyle(fontSize: 11, color: plan.color, fontWeight: FontWeight.w700),
                        ),
                        if (plan.descuento > 0) ...[
                          const SizedBox(width: 6),
                          Text('${plan.descuento}% desc.',
                              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                        ],
                      ])
                    else
                      const Text('Sin membresía',
                          style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Badges rol + estado
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: rolColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(rol,
                        style: TextStyle(fontSize: 10, color: rolColor, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 4),
                  Icon(
                    activo ? Icons.check_circle : Icons.cancel,
                    size: 14,
                    color: activo ? AppColors.success : AppColors.error,
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 16, color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Bottom sheet de membresía ────────────────────────────────
class _MembresiaBottomSheet extends StatefulWidget {
  final Map<String, dynamic> usuario;
  final VoidCallback onChanged;
  const _MembresiaBottomSheet({required this.usuario, required this.onChanged});
  @override
  State<_MembresiaBottomSheet> createState() => _MembresiaBottomSheetState();
}

class _MembresiaBottomSheetState extends State<_MembresiaBottomSheet> {
  List<MembresiaModel> _membresias = [];
  bool _loading = true;
  String? _activando;

  MembresiaModel? get _activa =>
      _membresias.where((m) => m.activa).firstOrNull;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getMembresiasCliente(widget.usuario['id'] as String);
      setState(() => _membresias = data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _activar(String tipo) async {
    if (_activando != null) return;
    if (_activa?.tipo.name.toUpperCase() == tipo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este plan ya está activo')),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Confirmar cambio de plan'),
        content: Text(
          _activa != null
              ? 'Se reemplazará el plan actual (${_planDeTipo(_activa!.tipo.name.toUpperCase()).label}) por ${_planDeTipo(tipo).label}.'
              : 'Se activará el plan ${_planDeTipo(tipo).label} para este usuario.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogCtx).pop(false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(dialogCtx).pop(true),  child: const Text('Confirmar')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _activando = tipo);
    try {
      await ApiService.activarMembresia(widget.usuario['id'] as String, tipo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Plan ${_planDeTipo(tipo).label} activado'),
          backgroundColor: AppColors.success,
        ),
      );
      widget.onChanged();
      await _cargar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _activando = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nombre   = widget.usuario['nombre']   as String? ?? '';
    final apellido = widget.usuario['apellido'] as String? ?? '';
    final email    = widget.usuario['email']    as String? ?? '';
    final rol      = widget.usuario['rol']      as String? ?? '';
    final esCliente = rol == 'CLIENTE';

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            // Header usuario
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Row(children: [
                CircleAvatar(
                  radius: 22,
                  backgroundImage: null,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: Text(
                    '${nombre.isNotEmpty ? nombre[0] : '?'}${apellido.isNotEmpty ? apellido[0] : ''}',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$nombre $apellido',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                          overflow: TextOverflow.ellipsis),
                      Text(email,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(rol,
                      style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
            const Divider(height: 1),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      children: [
                        // ── Membresía activa ──
                        const Text('MEMBRESÍA ACTUAL',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8)),
                        const SizedBox(height: 10),
                        if (_activa != null) _buildActivaCard(_activa!)
                        else _buildSinMembresia(),
                        const SizedBox(height: 24),

                        // ── Cambiar plan (solo clientes) ──
                        if (esCliente) ...[
                          const Text('CAMBIAR PLAN',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8)),
                          const SizedBox(height: 10),
                          ..._planes.map((plan) => _buildPlanTile(plan)),
                          const SizedBox(height: 24),
                        ],

                        // ── Historial ──
                        if (_membresias.isNotEmpty) ...[
                          const Text('HISTORIAL',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8)),
                          const SizedBox(height: 10),
                          ..._membresias.map(_buildHistorialItem),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivaCard(MembresiaModel m) {
    final plan = _planDeTipo(m.tipo.name.toUpperCase());
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: plan.color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: plan.color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.card_membership, color: plan.color, size: 18),
            const SizedBox(width: 8),
            Text(plan.label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: plan.color)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('ACTIVA',
                  style: TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (m.descuento > 0)
              _chip('${m.descuento.toInt()}% descuento', plan.color),
            if (m.pedidosGratis > 0)
              _chip(
                m.pedidosGratis >= 9999 ? 'Pedidos ilimitados' : '${m.pedidosGratis} ped. gratis',
                plan.color,
              ),
            _chip('Desde ${_fmt(m.fechaInicio)}', AppColors.textSecondary),
            _chip('Vence ${_fmt(m.fechaFin)}', AppColors.textSecondary),
          ]),
        ],
      ),
    );
  }

  Widget _buildSinMembresia() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.divider),
    ),
    child: const Row(children: [
      Icon(Icons.credit_card_off_outlined, color: AppColors.textHint, size: 20),
      SizedBox(width: 10),
      Text('Sin membresía activa', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
    ]),
  );

  Widget _buildPlanTile(_PlanInfo plan) {
    final esActivo  = _activa?.tipo.name.toUpperCase() == plan.tipo;
    final cargando  = _activando == plan.tipo;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: _activando != null ? null : () => _activar(plan.tipo),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: esActivo ? plan.color.withValues(alpha: 0.07) : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: esActivo ? plan.color.withValues(alpha: 0.4) : AppColors.divider,
              width: esActivo ? 1.5 : 1,
            ),
          ),
          child: Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: plan.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.card_membership, color: plan.color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(plan.label,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: plan.color)),
                  if (esActivo) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.check_circle, color: plan.color, size: 14),
                  ],
                ]),
                Text(
                  '${plan.precio}${plan.descuento > 0 ? ' · ${plan.descuento}% desc.' : ''}${plan.pedidosGratis > 0 ? ' · ${plan.pedidosGratis >= 9999 ? '∞' : plan.pedidosGratis} ped. gratis' : ''}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ]),
            ),
            if (cargando)
              const SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
              )
            else if (!esActivo)
              Icon(Icons.chevron_right, size: 18, color: AppColors.textHint),
          ]),
        ),
      ),
    );
  }

  Widget _buildHistorialItem(MembresiaModel m) {
    final plan   = _planDeTipo(m.tipo.name.toUpperCase());
    final estado = m.estado.toUpperCase();
    final estadoColor = estado == 'ACTIVA'
        ? AppColors.success
        : estado == 'CANCELADA'
            ? AppColors.error
            : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(children: [
          Icon(Icons.card_membership_outlined, color: plan.color, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(plan.label,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: plan.color)),
              Text('${_fmt(m.fechaInicio)} – ${_fmt(m.fechaFin)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: estadoColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(estado,
                style: TextStyle(fontSize: 10, color: estadoColor, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(text, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
  );

  String _fmt(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}

// ─── Diálogo crear usuario ────────────────────────────────────
class _CrearUsuarioDialog extends StatefulWidget {
  const _CrearUsuarioDialog();
  @override
  State<_CrearUsuarioDialog> createState() => _CrearUsuarioDialogState();
}

class _CrearUsuarioDialogState extends State<_CrearUsuarioDialog> {
  final _form         = GlobalKey<FormState>();
  final _nombreCtrl   = TextEditingController();
  final _apellidoCtrl = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _passCtrl     = TextEditingController();
  String _rol         = 'CLIENTE';
  bool   _obscure     = true;
  bool   _loading     = false;
  String? _error;

  static const _roles = ['CLIENTE', 'REPARTIDOR', 'EMPLEADO', 'ADMIN'];

  @override
  void dispose() {
    _nombreCtrl.dispose(); _apellidoCtrl.dispose(); _emailCtrl.dispose();
    _telefonoCtrl.dispose(); _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await ApiService.crearUsuarioAdmin(
        nombre: _nombreCtrl.text.trim(), apellido: _apellidoCtrl.text.trim(),
        email: _emailCtrl.text.trim(), password: _passCtrl.text,
        rol: _rol, telefono: _telefonoCtrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      String msg = e.toString();
      if (msg.contains('error:')) msg = msg.split('error:').last.trim().replaceAll('}', '').trim();
      setState(() { _error = msg; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.person_add_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                const Expanded(child: Text('Crear nuevo usuario', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                IconButton(icon: const Icon(Icons.close), onPressed: _loading ? null : () => Navigator.of(context).pop(false)),
              ]),
              const SizedBox(height: 20),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.error.withValues(alpha: 0.3))),
                  child: Row(children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                  ]),
                ),
                const SizedBox(height: 16),
              ],
              Row(children: [
                Expanded(child: TextFormField(controller: _nombreCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nombre *'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null)),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(controller: _apellidoCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Apellido *'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null)),
              ]),
              const SizedBox(height: 14),
              TextFormField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo electrónico *', prefixIcon: Icon(Icons.email_outlined)), validator: (v) { if (v == null || v.trim().isEmpty) return 'Requerido'; if (!v.contains('@')) return 'Inválido'; return null; }),
              const SizedBox(height: 14),
              TextFormField(controller: _telefonoCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono (opcional)', prefixIcon: Icon(Icons.phone_outlined))),
              const SizedBox(height: 14),
              TextFormField(controller: _passCtrl, obscureText: _obscure, decoration: InputDecoration(labelText: 'Contraseña *', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _obscure = !_obscure))), validator: (v) { if (v == null || v.isEmpty) return 'Requerida'; if (v.length < 6) return 'Mínimo 6 caracteres'; return null; }),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(value: _rol, decoration: const InputDecoration(labelText: 'Rol *', prefixIcon: Icon(Icons.badge_outlined)), items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(), onChanged: (v) => setState(() => _rol = v ?? 'CLIENTE')),
              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(onPressed: _loading ? null : () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: _loading ? null : _submit,
                  icon: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check, size: 18),
                  label: Text(_loading ? 'Creando...' : 'Crear usuario'),
                ),
              ]),
            ],
          ),
        ),
      ),
    ),
  );
}
