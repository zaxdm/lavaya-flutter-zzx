// features/empleado/screens/empleado_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';

class EmpleadoDashboardScreen extends ConsumerStatefulWidget {
  const EmpleadoDashboardScreen({super.key});
  @override
  ConsumerState<EmpleadoDashboardScreen> createState() => _State();
}

class _State extends ConsumerState<EmpleadoDashboardScreen> {
  List<PedidoModel> _pedidos = [];
  Map<String, dynamic> _resumen = {};
  bool _loading = true;
  String? _actUpdating;

  int get _totalHoy       => (_resumen['totalHoy']       as num?)?.toInt() ?? 0;
  int get _completadosHoy => (_resumen['completadosHoy'] as num?)?.toInt() ?? 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final [pedidos, resumen] = await Future.wait([
        ApiService.getPedidosEnProceso(),
        ApiService.getResumenEmpleado(),
      ]);
      if (mounted) {
        setState(() {
          _pedidos = pedidos as List<PedidoModel>;
          _resumen = resumen as Map<String, dynamic>;
        });
      }
    } catch (_) {
      // handle silently
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _accion(String pedidoId, String accion) async {
    if (mounted) setState(() => _actUpdating = pedidoId);
    try {
      if (accion == 'en-proceso') {
        await ApiService.marcarEnProceso(pedidoId);
      } else {
        await ApiService.marcarListo(pedidoId);
      }
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Estado actualizado'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al actualizar'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _actUpdating = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull?.user;
    final recolectados = _pedidos.where((p) => p.estado == EstadoPedido.recolectado).length;
    final enProceso    = _pedidos.where((p) => p.estado == EstadoPedido.enProceso).length;
    final listos       = _pedidos.where((p) => p.estado == EstadoPedido.listo).length;

    // Agrupar pedidos por estado para el resumen de estados
    final Map<EstadoPedido, int> estadoConteo = {};
    for (final p in _pedidos) {
      estadoConteo[p.estado] = (estadoConteo[p.estado] ?? 0) + 1;
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 120,
            backgroundColor: const Color(0xFF7C3AED),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Hola, ${user?.nombre ?? ''} 👋',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text(
                      'Panel de Lavandería',
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: _load,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                // ── Tarjetas de estado ─────────────────────────────
                Row(children: [
                  _statTile('Por lavar',  recolectados, const Color(0xFF6366F1), Icons.inbox_outlined),
                  const SizedBox(width: 8),
                  _statTile('En lavado',  enProceso,    const Color(0xFF7C3AED), Icons.local_laundry_service_outlined),
                  const SizedBox(width: 8),
                  _statTile('Listos',     listos,        const Color(0xFF0D9488), Icons.check_circle_outline),
                ]),
                const SizedBox(height: 12),

                // ── Resumen del día ────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF7C3AED).withOpacity(0.08),
                        const Color(0xFF0D9488).withOpacity(0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.15)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _SummaryItem('Pedidos hoy',     '$_totalHoy',       const Color(0xFF7C3AED)),
                      Container(width: 1, height: 40, color: Colors.grey.withOpacity(0.2)),
                      _SummaryItem('Completados hoy', '$_completadosHoy', const Color(0xFF0D9488)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Resumen de estados activos ─────────────────────
                if (!_loading && estadoConteo.isNotEmpty)
                  _buildEstadosBadges(estadoConteo),
                if (!_loading && estadoConteo.isNotEmpty)
                  const SizedBox(height: 16),

                // ── Lista de pedidos ───────────────────────────────
                if (_loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_pedidos.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.withOpacity(0.15)),
                    ),
                    child: const Column(children: [
                      Icon(Icons.check_circle_outline, size: 52, color: AppColors.textHint),
                      SizedBox(height: 10),
                      Text(
                        'Sin pedidos en este momento',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                    ]),
                  )
                else ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Pedidos activos (${_pedidos.length})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...(_pedidos.map((p) => _PedidoEmpleadoCard(
                    pedido: p,
                    actualizando: _actUpdating == p.id,
                    onAccion: _accion,
                  ))),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildEstadosBadges(Map<EstadoPedido, int> conteo) {
    final entries = conteo.entries.toList()
      ..sort((a, b) => a.key.step.compareTo(b.key.step));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Estados activos',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: entries.map((e) {
            final color = FormatUtils.estadoColor(e.key);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    e.key.label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${e.value}',
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets auxiliares
// ---------------------------------------------------------------------------

Widget _statTile(String label, int count, Color color, IconData icon) => Expanded(
  child: Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 6),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  ),
);

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SummaryItem(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(value,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      const SizedBox(height: 2),
      Text(label,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
    ],
  );
}

class _PedidoEmpleadoCard extends StatelessWidget {
  final PedidoModel pedido;
  final bool actualizando;
  final Future<void> Function(String id, String accion) onAccion;
  const _PedidoEmpleadoCard({
    required this.pedido,
    required this.actualizando,
    required this.onAccion,
  });

  @override
  Widget build(BuildContext context) {
    final color = FormatUtils.estadoColor(pedido.estado);
    String? accion;
    String? btnLabel;
    IconData? btnIcon;
    Color  btnColor = AppColors.primary;

    if (pedido.estado == EstadoPedido.recolectado) {
      accion   = 'en-proceso';
      btnLabel = 'Iniciar lavado';
      btnIcon  = Icons.local_laundry_service;
      btnColor = const Color(0xFF7C3AED);
    } else if (pedido.estado == EstadoPedido.enProceso) {
      accion   = 'listo';
      btnLabel = 'Marcar listo';
      btnIcon  = Icons.check_circle;
      btnColor = const Color(0xFF0D9488);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.07),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Cabecera: ID + estado badge
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_outlined,
                    size: 15, color: AppColors.textHint),
                const SizedBox(width: 5),
                Text(
                  '#${pedido.id.substring(0, 8).toUpperCase()}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            // Badge de estado con punto de color
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.13),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    pedido.estado.label,
                    style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 8),

          // Info: prendas y cliente
          Row(children: [
            const Icon(Icons.checkroom_outlined, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(
              '${pedido.totalPrendas} prendas',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (pedido.cliente != null) ...[
              const SizedBox(width: 12),
              const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${pedido.cliente!.nombre} ${pedido.cliente!.apellido}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ]),

          // Barra de progreso del estado
          const SizedBox(height: 10),
          _buildProgressBar(pedido.estado, color),

          // Botón de acción
          if (accion != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: actualizando ? null : () => onAccion(pedido.id, accion!),
                icon: actualizando
                    ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2,
                        ),
                      )
                    : Icon(btnIcon, size: 18),
                label: Text(actualizando ? 'Actualizando...' : btnLabel!),
                style: FilledButton.styleFrom(
                  backgroundColor: btnColor,
                  minimumSize: const Size(0, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _buildProgressBar(EstadoPedido estado, Color color) {
    // Flujo: recolectado(2) → enProceso(3) → listo(4) → enCamino(5) → entregado(6)
    const pasos = [
      EstadoPedido.recolectado,
      EstadoPedido.enProceso,
      EstadoPedido.listo,
      EstadoPedido.enCamino,
    ];
    final totalPasos = pasos.length;
    final pasoActual = pasos.indexOf(estado);
    final progreso = pasoActual == -1 ? 0 : pasoActual + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(totalPasos, (i) {
            final done = i < progreso;
            final active = i == pasoActual;
            final c = done || active ? color : Colors.grey.withOpacity(0.2);
            return Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: c,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  if (i < totalPasos - 1) const SizedBox(width: 3),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recol.',   style: TextStyle(fontSize: 9, color: pasoActual >= 0 ? color : AppColors.textHint)),
            Text('Lavado',   style: TextStyle(fontSize: 9, color: pasoActual >= 1 ? color : AppColors.textHint)),
            Text('Listo',    style: TextStyle(fontSize: 9, color: pasoActual >= 2 ? color : AppColors.textHint)),
            Text('Reparto',  style: TextStyle(fontSize: 9, color: pasoActual >= 3 ? color : AppColors.textHint)),
          ],
        ),
      ],
    );
  }
}
