// features/admin/screens/admin_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  ConsumerState<AdminDashboardScreen> createState() => _State();
}

class _State extends ConsumerState<AdminDashboardScreen> {
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final s = await ApiService.getStatsAdmin();
      setState(() => _stats = s);
    } catch (_) {} finally { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull?.user;
    final pedidos   = _stats['pedidos']  as Map? ?? {};
    final usuarios  = _stats['usuarios'] as Map? ?? {};
    final ingresos  = _stats['ingresos'] as Map? ?? {};
    final rDisp = _stats['repartidoresDisponibles'] ?? 0;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 120,
            backgroundColor: AppColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primary, Color(0xFF1D4ED8)]),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Dashboard Admin', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                      Text('Hola, ${user?.nombre ?? ''} 👋', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ]),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _load),
            ],
          ),

          SliverToBoxAdapter(
            child: _loading
              ? const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [

                    // ─── KPIs ─────────────────────────────────────────
                    GridView.count(
                      crossAxisCount: 2, shrinkWrap: true,
                      crossAxisSpacing: 10, mainAxisSpacing: 10,
                      childAspectRatio: 1.6,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _kpiCard('Pedidos hoy',        '${pedidos['hoy'] ?? 0}',        Icons.shopping_bag_outlined, AppColors.primary),
                        _kpiCard('Ingresos hoy',       FormatUtils.currency((ingresos['hoy'] as num?)?.toDouble() ?? 0), Icons.trending_up, AppColors.success),
                        _kpiCard('Repartidores disp.', '$rDisp',                         Icons.local_shipping_outlined, const Color(0xFF6366F1)),
                        _kpiCard('Clientes totales',   '${usuarios['clientes'] ?? 0}',  Icons.people_outline, AppColors.warning),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // ─── Estado de pedidos ────────────────────────────
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Estado de pedidos', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 14),
                          Row(children: [
                            _estadoItem('Pendientes',  pedidos['pendientes'] ?? 0, AppColors.warning),
                            _estadoItem('En proceso',  pedidos['enProceso']  ?? 0, const Color(0xFF7C3AED)),
                            _estadoItem('Total hoy',   pedidos['hoy']        ?? 0, AppColors.primary),
                            _estadoItem('Este mes',    pedidos['esteMes']    ?? 0, AppColors.success),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ─── Ingresos ─────────────────────────────────────
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Ingresos', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 14),
                          _ingresoRow('Hoy',      (ingresos['hoy']     as num?)?.toDouble() ?? 0),
                          _ingresoRow('Este mes', (ingresos['esteMes'] as num?)?.toDouble() ?? 0),
                          _ingresoRow('Total',    (ingresos['total']   as num?)?.toDouble() ?? 0),
                        ]),
                      ),
                    ),
                  ]),
                ),
          ),
        ]),
      ),
    );
  }
}

Widget _kpiCard(String label, String value, IconData icon, Color color) => Container(
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: color.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: color.withValues(alpha: 0.2)),
  ),
  child: Row(children: [
    Icon(icon, color: color, size: 26),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
    ])),
  ]),
);

Widget _estadoItem(String label, int count, Color color) => Expanded(
  child: Column(children: [
    Text('$count', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
    Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary), textAlign: TextAlign.center),
  ]),
);

Widget _ingresoRow(String label, double monto) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
    Text(FormatUtils.currency(monto),
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
  ]),
);
