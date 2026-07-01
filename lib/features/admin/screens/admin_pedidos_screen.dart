// features/admin/screens/admin_pedidos_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

class AdminPedidosScreen extends ConsumerStatefulWidget {
  const AdminPedidosScreen({super.key});
  @override
  ConsumerState<AdminPedidosScreen> createState() => _State();
}

class _State extends ConsumerState<AdminPedidosScreen> {
  List<PedidoModel> _pedidos = [];
  bool _loading = true;
  String? _filtroEstado;
  int _page = 1;

  final _estados = ['PENDIENTE','CONFIRMADO','RECOLECTADO','EN_PROCESO','LISTO','EN_CAMINO','ENTREGADO','CANCELADO'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final p = await ApiService.getPedidosAdmin(estado: _filtroEstado, page: _page);
      setState(() => _pedidos = p);
    } finally { setState(() => _loading = false); }
  }

  Future<void> _asignarRepartidor(PedidoModel pedido) async {
    // Cargar repartidores disponibles
    final reps = await ApiService.getRepartidoresAdmin(estado: 'DISPONIBLE');
    if (!mounted || reps.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No hay repartidores disponibles')));
      }
      return;
    }
    final sel = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(padding: EdgeInsets.all(16),
            child: Text('Seleccionar repartidor', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
          ...reps.map((r) {
            final u = r['usuario'] as Map? ?? {};
            return ListTile(
              leading: CircleAvatar(child: Text('${u['nombre']?[0] ?? '?'}')),
              title: Text('${u['nombre']} ${u['apellido']}'),
              subtitle: Text('⭐ ${(r['calificacionPromedio'] as num? ?? 0).toStringAsFixed(1)}'),
              onTap: () => Navigator.pop(sheetCtx, r['id'] as String),
            );
          }),
          const SizedBox(height: 16),
        ],
      ),
    );
    if (sel == null) return;
    try {
      await ApiService.asignarRepartidorAdmin(pedido.id, sel);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Repartidor asignado'), backgroundColor: AppColors.success));
      }
      _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al asignar'), backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      title: const Text('Gestión de Pedidos'),
      actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        PopupMenuButton<String?>(
          icon: const Icon(Icons.filter_list),
          onSelected: (v) { setState(() { _filtroEstado = v; _page = 1; }); _load(); },
          itemBuilder: (_) => [
            const PopupMenuItem(value: null, child: Text('Todos')),
            ..._estados.map((e) => PopupMenuItem(value: e,
              child: Text(EstadoPedido.fromString(e).label))),
          ],
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _pedidos.isEmpty
            ? const Center(child: Text('Sin pedidos', style: TextStyle(color: AppColors.textSecondary)))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _pedidos.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final p = _pedidos[i];
                  final color = FormatUtils.estadoColor(p.estado);
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text('#${p.id.substring(0, 8).toUpperCase()}',
                            style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                            child: Text(p.estado.label,
                              style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        if (p.cliente != null)
                          Text('${p.cliente!.nombre} ${p.cliente!.apellido} · ${p.totalPrendas} prendas',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        if (p.pago != null) ...[
                          const SizedBox(height: 4),
                          Text(FormatUtils.currency(p.pago!.monto),
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                        ],
                        if (['PENDIENTE', 'CONFIRMADO'].contains(p.estado.apiValue)) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _asignarRepartidor(p),
                              icon: const Icon(Icons.person_add_outlined, size: 16),
                              label: const Text('Asignar repartidor'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                side: const BorderSide(color: AppColors.primary),
                              ),
                            ),
                          ),
                        ],
                      ]),
                    ),
                  );
                },
              ),
  );
}
