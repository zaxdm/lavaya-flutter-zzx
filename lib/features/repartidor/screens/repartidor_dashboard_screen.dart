// features/repartidor/screens/repartidor_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/repartidor_provider.dart';

class RepartidorDashboardScreen extends ConsumerStatefulWidget {
  /// Callback para cambiar de pestaña desde el shell
  final ValueChanged<int>? onTabChange;
  const RepartidorDashboardScreen({super.key, this.onTabChange});
  @override
  ConsumerState<RepartidorDashboardScreen> createState() => _State();
}

class _State extends ConsumerState<RepartidorDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await ref.read(repartidorProvider.notifier).cargar();
  }

  Color _estadoColor(EstadoRepartidor e) => switch (e) {
    EstadoRepartidor.disponible => AppColors.success,
    EstadoRepartidor.ocupado    => AppColors.warning,
    EstadoRepartidor.inactivo   => AppColors.textSecondary,
  };

  String _estadoLabel(EstadoRepartidor e) => switch (e) {
    EstadoRepartidor.disponible => 'Disponible',
    EstadoRepartidor.ocupado    => 'Ocupado',
    EstadoRepartidor.inactivo   => 'Inactivo',
  };

  @override
  Widget build(BuildContext context) {
    final user     = ref.watch(authStateProvider).valueOrNull?.user;
    final repState = ref.watch(repartidorProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            // ─── App bar con estado ───────────────────────────────
            SliverAppBar(
              expandedHeight: 140,
              pinned: true,
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [AppColors.primary, Color(0xFF1D4ED8)],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Hola, ${user?.nombre ?? ''} 👋',
                          style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 4),
                        Row(children: [
                          const Text('Mi estado: ',
                            style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(width: 8, height: 8, decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _estadoColor(repState.estadoActual),
                              )),
                              const SizedBox(width: 6),
                              Text(_estadoLabel(repState.estadoActual),
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [

                  // ─── Error banner ─────────────────────────────────
                  if (repState.error != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(
                          'Error al cargar datos. Desliza hacia abajo para reintentar.',
                          style: const TextStyle(fontSize: 13, color: AppColors.error),
                        )),
                      ]),
                    ),
                  ],

                  // ─── Cambiar disponibilidad ───────────────────────
                  // Solo mostrar DISPONIBLE/INACTIVO (OCUPADO lo gestiona el sistema)
                  if (repState.estadoActual != EstadoRepartidor.ocupado)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Disponibilidad',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                              child: _EstadoBtn(
                                label: 'Disponible',
                                color: AppColors.success,
                                activo: repState.estadoActual == EstadoRepartidor.disponible,
                                onTap: () => ref.read(repartidorProvider.notifier).cambiarDisponibilidad('DISPONIBLE'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _EstadoBtn(
                                label: 'Inactivo',
                                color: AppColors.textSecondary,
                                activo: repState.estadoActual == EstadoRepartidor.inactivo,
                                onTap: () => ref.read(repartidorProvider.notifier).cambiarDisponibilidad('INACTIVO'),
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    )
                  else
                    // Si está OCUPADO, mostrar aviso informativo
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                      ),
                      child: const Row(children: [
                        Icon(Icons.local_shipping, color: AppColors.warning, size: 20),
                        SizedBox(width: 10),
                        Expanded(child: Text(
                          'Estás ocupado con pedidos activos. Completa tus entregas para cambiar disponibilidad.',
                          style: TextStyle(fontSize: 13, color: AppColors.warning),
                        )),
                      ]),
                    ),
                  const SizedBox(height: 14),

                  // ─── Stats ────────────────────────────────────────
                  Row(children: [
                    _statCard('Disponibles', repState.pedidosDisponibles.length.toString(), Icons.inbox_outlined, AppColors.primary),
                    const SizedBox(width: 10),
                    _statCard('Mis activos', repState.misPedidos.length.toString(), Icons.local_shipping_outlined, AppColors.warning),
                  ]),
                  const SizedBox(height: 10),
                  // ─── Puntos ganados ───────────────────────────────
                  _PuntosRepartidorCard(
                      usuarioId: ref.watch(authStateProvider).valueOrNull?.user?.id ?? ''),
                  const SizedBox(height: 14),

                  // ─── Pedidos disponibles ──────────────────────────
                  if (repState.cargando)
                    const Center(child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ))
                  else if (repState.estadoActual == EstadoRepartidor.ocupado)
                    // Repartidor ocupado: no puede aceptar otro pedido
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                      ),
                      child: const Row(children: [
                        Icon(Icons.lock_clock, color: AppColors.warning, size: 22),
                        SizedBox(width: 12),
                        Expanded(child: Text(
                          'Tienes un pedido activo. Completa tu entrega para poder aceptar uno nuevo.',
                          style: TextStyle(fontSize: 13, color: AppColors.warning, fontWeight: FontWeight.w500),
                        )),
                      ]),
                    )
                  else if (repState.pedidosDisponibles.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: const Text('Pedidos disponibles para aceptar',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 10),
                    ...repState.pedidosDisponibles.take(5).map((p) => _PedidoDisponibleCard(pedido: p)),
                  ] else
                    _emptyCard('No hay pedidos disponibles ahora mismo', Icons.hourglass_empty),

                  const SizedBox(height: 14),

                  // ─── Mis pedidos activos ──────────────────────────
                  if (repState.misPedidos.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Mis pedidos activos',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        TextButton(
                          onPressed: () => widget.onTabChange?.call(1),
                          child: const Text('Ver todos'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...repState.misPedidos.map((p) => _MiPedidoCard(
                      pedido: p,
                      onTap: () => widget.onTabChange?.call(1),
                    )),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Widgets locales ──────────────────────────────────────────

class _EstadoBtn extends StatelessWidget {
  final String label;
  final Color color;
  final bool activo;
  final VoidCallback onTap;
  const _EstadoBtn({required this.label, required this.color, required this.activo, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: activo ? color : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: activo ? color : AppColors.divider),
      ),
      alignment: Alignment.center,
      child: Text(label, style: TextStyle(
        color: activo ? Colors.white : AppColors.textSecondary,
        fontWeight: FontWeight.w600, fontSize: 13,
      )),
    ),
  );
}

Widget _statCard(String label, String value, IconData icon, Color color) => Expanded(
  child: Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: 0.2)),
    ),
    child: Row(children: [
      Icon(icon, color: color, size: 28),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ]),
    ]),
  ),
);

Widget _emptyCard(String msg, IconData icon) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: AppColors.divider),
  ),
  child: Column(children: [
    Icon(icon, color: AppColors.textHint, size: 36),
    const SizedBox(height: 8),
    Text(msg, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13), textAlign: TextAlign.center),
  ]),
);

class _PedidoDisponibleCard extends ConsumerWidget {
  final PedidoModel pedido;
  const _PedidoDisponibleCard({required this.pedido});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('#${pedido.id.substring(0, 8).toUpperCase()}',
              style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600, fontSize: 13)),
            Text('${pedido.totalPrendas} prendas',
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
          ]),
          if (pedido.direccion != null) ...[
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(child: Text(pedido.direccion!.direccionCorta,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
            ]),
          ],
          if (pedido.fechaRecoleccion != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.schedule, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(FormatUtils.date(pedido.fechaRecoleccion),
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                final notifier = ref.read(repartidorProvider.notifier);
                final ok = await notifier.aceptarPedido(pedido.id);
                if (context.mounted) {
                  final errorMsg = ref.read(repartidorProvider).error;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(ok
                        ? '¡Pedido aceptado!'
                        : (errorMsg ?? 'No se pudo aceptar el pedido')),
                    backgroundColor: ok ? AppColors.success : AppColors.error,
                  ));
                }
              },
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('Aceptar pedido'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                minimumSize: const Size(0, 40),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _MiPedidoCard extends StatelessWidget {
  final PedidoModel pedido;
  final VoidCallback? onTap;
  const _MiPedidoCard({required this.pedido, this.onTap});
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: FormatUtils.estadoColor(pedido.estado).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.local_shipping, color: FormatUtils.estadoColor(pedido.estado), size: 22),
        ),
        title: Text('${pedido.totalPrendas} prendas · #${pedido.id.substring(0, 8)}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(pedido.estado.label,
          style: TextStyle(color: FormatUtils.estadoColor(pedido.estado), fontWeight: FontWeight.w500, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

// ─── Card de puntos del repartidor ───────────────────────────
class _PuntosRepartidorCard extends ConsumerWidget {
  final String usuarioId;
  const _PuntosRepartidorCard({required this.usuarioId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final puntosAsync = ref.watch(_puntosRepartidorProvider(usuarioId));

    return puntosAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (puntos) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7C3AED), Color(0xFF2563EB)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.stars_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Mis puntos', style: TextStyle(color: Colors.white70, fontSize: 12)),
            Text(
              '${puntos['saldo'] ?? 0} puntos',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('+5 por recolección', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
            const SizedBox(height: 2),
            Text('+10 por entrega',    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
          ]),
        ]),
      ),
    );
  }
}

// Provider para los puntos del repartidor (cacheado por usuarioId)
final _puntosRepartidorProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, usuarioId) async {
  if (usuarioId.isEmpty) return {'saldo': 0};
  try {
    return await ApiService.getPuntosRepartidor(usuarioId);
  } catch (_) {
    return {'saldo': 0};
  }
});
