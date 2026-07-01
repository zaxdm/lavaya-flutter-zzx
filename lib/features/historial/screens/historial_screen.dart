// features/historial/screens/historial_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../pedido/providers/pedido_provider.dart';

// ─── Constantes de estado (espejo de Next.js utils.ts) ────────

/// Etiqueta simplificada que ve el cliente — igual que ESTADO_PEDIDO_LABEL_CLIENTE
String estadoLabelCliente(EstadoPedido e) => switch (e) {
  EstadoPedido.pendiente    => 'Por recoger',
  EstadoPedido.confirmado   => 'Por recoger',
  EstadoPedido.recolectado  => 'En lavandería',
  EstadoPedido.enProceso    => 'En lavandería',
  EstadoPedido.listo        => 'En lavandería',
  EstadoPedido.enCamino     => 'En camino',
  EstadoPedido.entregado    => 'Entregado',
  EstadoPedido.cancelado    => 'Cancelado',
  EstadoPedido.retrasado    => 'Recolección retrasada',
  EstadoPedido.reprogramado => 'Reprogramado',
};

/// Descripción amigable para el cliente — igual que ESTADO_PEDIDO_DESC_CLIENTE
String estadoDescCliente(EstadoPedido e) => switch (e) {
  EstadoPedido.pendiente    => 'Recibimos tu pedido y estamos coordinando la recolección',
  EstadoPedido.confirmado   => 'Un repartidor va a recoger tus prendas',
  EstadoPedido.recolectado  => 'Tus prendas están en la lavandería',
  EstadoPedido.enProceso    => 'Tus prendas se están lavando',
  EstadoPedido.listo        => 'Tus prendas están listas para entrega',
  EstadoPedido.enCamino     => 'Tus prendas están en camino hacia ti',
  EstadoPedido.entregado    => '¡Tus prendas fueron entregadas!',
  EstadoPedido.cancelado    => 'El pedido fue cancelado',
  EstadoPedido.retrasado    => 'No pudimos recoger tus prendas en la franja acordada',
  EstadoPedido.reprogramado => 'Tu pedido fue reprogramado para una nueva fecha',
};

/// Color de fondo (bg) por estado — espejo de ESTADO_PEDIDO_COLOR_CLIENTE
Color estadoBgCliente(EstadoPedido e) => switch (e) {
  EstadoPedido.pendiente    => const Color(0xFFFEF9C3), // yellow-100
  EstadoPedido.confirmado   => const Color(0xFFDBEAFE), // blue-100
  EstadoPedido.recolectado  => const Color(0xFFF3E8FF), // purple-100
  EstadoPedido.enProceso    => const Color(0xFFF3E8FF), // purple-100
  EstadoPedido.listo        => const Color(0xFFF3E8FF), // purple-100
  EstadoPedido.enCamino     => const Color(0xFFFFEDD5), // orange-100
  EstadoPedido.entregado    => const Color(0xFFDCFCE7), // green-100
  EstadoPedido.cancelado    => const Color(0xFFFEE2E2), // red-100
  EstadoPedido.retrasado    => const Color(0xFFFECACA), // red-200
  EstadoPedido.reprogramado => const Color(0xFFCFFAFE), // cyan-100
};

/// Color de texto (fg) por estado — espejo de ESTADO_PEDIDO_COLOR_CLIENTE
Color estadoColorCliente(EstadoPedido e) => switch (e) {
  EstadoPedido.pendiente    => const Color(0xFF92400E), // yellow-800
  EstadoPedido.confirmado   => const Color(0xFF1E40AF), // blue-800
  EstadoPedido.recolectado  => const Color(0xFF6B21A8), // purple-800
  EstadoPedido.enProceso    => const Color(0xFF6B21A8), // purple-800
  EstadoPedido.listo        => const Color(0xFF6B21A8), // purple-800
  EstadoPedido.enCamino     => const Color(0xFF9A3412), // orange-800
  EstadoPedido.entregado    => const Color(0xFF166534), // green-800
  EstadoPedido.cancelado    => const Color(0xFF991B1B), // red-800
  EstadoPedido.retrasado    => const Color(0xFF7F1D1D), // red-900
  EstadoPedido.reprogramado => const Color(0xFF155E75), // cyan-800
};

/// Ícono por estado
IconData estadoIconCliente(EstadoPedido e) => switch (e) {
  EstadoPedido.pendiente    => Icons.shopping_bag_outlined,
  EstadoPedido.confirmado   => Icons.shopping_bag_outlined,
  EstadoPedido.recolectado  => Icons.local_laundry_service_outlined,
  EstadoPedido.enProceso    => Icons.local_laundry_service_outlined,
  EstadoPedido.listo        => Icons.local_laundry_service_outlined,
  EstadoPedido.enCamino     => Icons.local_shipping_outlined,
  EstadoPedido.entregado    => Icons.check_circle_outline,
  EstadoPedido.cancelado    => Icons.cancel_outlined,
  EstadoPedido.retrasado    => Icons.access_time_outlined,
  EstadoPedido.reprogramado => Icons.event_repeat_outlined,
};

// ─── Pantalla principal ────────────────────────────────────────

class HistorialScreen extends ConsumerStatefulWidget {
  const HistorialScreen({super.key});
  @override
  ConsumerState<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends ConsumerState<HistorialScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pedidosAsync = ref.watch(historialProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Mis pedidos'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'En curso'),
            Tab(text: 'Entregados'),
            Tab(text: 'Cancelados'),
          ],
        ),
      ),
      body: pedidosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            const Text('Error al cargar pedidos',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => ref.invalidate(historialProvider),
              child: const Text('Reintentar'),
            ),
          ]),
        ),
        data: (pedidos) {
          final activos    = pedidos.where((p) => p.estaActivo).toList();
          final entregados = pedidos.where((p) => p.estado == EstadoPedido.entregado).toList();
          final cancelados = pedidos.where((p) => p.estado == EstadoPedido.cancelado).toList();

          return RefreshIndicator(
            onRefresh: () => ref.refresh(historialProvider.future),
            child: TabBarView(
              controller: _tabs,
              children: [
                _PedidosList(
                  pedidos: activos,
                  emptyIcon: Icons.hourglass_empty,
                  emptyMsg: 'No tienes pedidos en curso',
                  emptySubMsg: 'Haz tu primer pedido desde el inicio',
                ),
                _PedidosList(
                  pedidos: entregados,
                  emptyIcon: Icons.check_circle_outline,
                  emptyMsg: 'Aún no tienes pedidos entregados',
                  emptySubMsg: 'Aquí verás tus pedidos completados',
                ),
                _PedidosList(
                  pedidos: cancelados,
                  emptyIcon: Icons.cancel_outlined,
                  emptyMsg: 'Sin pedidos cancelados',
                  emptySubMsg: '¡Genial! No has cancelado ningún pedido',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─── Lista genérica ───────────────────────────────────────────
class _PedidosList extends StatelessWidget {
  final List<PedidoModel> pedidos;
  final IconData emptyIcon;
  final String emptyMsg, emptySubMsg;

  const _PedidosList({
    required this.pedidos,
    required this.emptyIcon,
    required this.emptyMsg,
    required this.emptySubMsg,
  });

  @override
  Widget build(BuildContext context) {
    if (pedidos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(emptyIcon, size: 56, color: AppColors.textHint),
            const SizedBox(height: 14),
            Text(emptyMsg,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary),
                textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(emptySubMsg,
                style:
                    const TextStyle(fontSize: 13, color: AppColors.textHint),
                textAlign: TextAlign.center),
          ]),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: pedidos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _PedidoCard(pedido: pedidos[i]),
    );
  }
}

// ─── Card de pedido ───────────────────────────────────────────
class _PedidoCard extends StatelessWidget {
  final PedidoModel pedido;
  const _PedidoCard({required this.pedido});

  @override
  Widget build(BuildContext context) {
    final estado  = pedido.estado;
    final fg      = estadoColorCliente(estado);
    final bg      = estadoBgCliente(estado);
    final icono   = estadoIconCliente(estado);
    final label   = estadoLabelCliente(estado);
    final desc    = estadoDescCliente(estado);
    final activo  = pedido.estaActivo;
    final esCancelado = estado == EstadoPedido.cancelado;

    return GestureDetector(
      onTap: () => activo
          ? context.push('/tracking/${pedido.id}')
          : context.push('/historial/${pedido.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: activo
                ? fg.withValues(alpha: 0.35)
                : AppColors.divider,
            width: activo ? 1.5 : 1,
          ),
          boxShadow: activo
              ? [BoxShadow(
                  color: fg.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )]
              : null,
        ),
        child: Column(children: [

          // ── Cuerpo principal ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // Ícono de estado
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icono, color: fg, size: 22),
              ),
              const SizedBox(width: 12),

              // Info central
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  // Fila superior: prendas + badge
                  Row(children: [
                    Text(
                      '${pedido.totalPrendas} prenda${pedido.totalPrendas != 1 ? 's' : ''}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 8),
                    // Badge estado
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(20)),
                      child: Text(label,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: fg)),
                    ),
                  ]),
                  const SizedBox(height: 4),

                  // Descripción amigable (no en cancelados)
                  if (!esCancelado)
                    Text(desc,
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.4),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),

                  // Fecha de creación
                  const SizedBox(height: 4),
                  Text(FormatUtils.dateShort(pedido.createdAt),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint)),

                  // Barra de progreso (no cancelados)
                  if (!esCancelado) ...[
                    const SizedBox(height: 8),
                    _ProgressBar(estado: estado),
                  ],

                  // Motivo cancelación
                  if (esCancelado) ...[
                    const SizedBox(height: 6),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.info_outline,
                          size: 13, color: AppColors.error),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _motivoCancelacion(pedido),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.error),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                  ],
                ]),
              ),

              // Monto + flecha
              const SizedBox(width: 8),
              Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                Text(
                  FormatUtils.currency(
                      pedido.pago?.monto ?? pedido.montoTotal),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                Icon(Icons.chevron_right,
                    size: 16,
                    color: activo
                        ? AppColors.primary
                        : AppColors.textHint),
              ]),
            ]),
          ),

          // ── Footer ───────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(15)),
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(children: [
              // Método de pago
              if (pedido.pago != null) ...[
                Icon(
                  pedido.pago!.metodoPago == MetodoPago.paypal
                      ? Icons.account_balance_wallet_outlined
                      : Icons.payments_outlined,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  pedido.pago!.metodoPago == MetodoPago.paypal
                      ? 'PayPal'
                      : 'Efectivo',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(width: 8),
                _PayBadge(estado: pedido.pago!.estado),
              ],
              const Spacer(),
              // Fecha entrega real si existe
              if (pedido.estado == EstadoPedido.entregado &&
                  pedido.fechaEntregaReal != null)
                Row(children: [
                  const Icon(Icons.check_circle_outline,
                      size: 12, color: AppColors.success),
                  const SizedBox(width: 4),
                  Text(
                    'Entregado ${FormatUtils.dateShort(pedido.fechaEntregaReal)}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.success),
                  ),
                ])
              else
                Text(
                  activo ? 'Ver seguimiento →' : 'Ver detalle →',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: activo
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  String _motivoCancelacion(PedidoModel pedido) {
    final entry = pedido.historial
        .where((h) => h.estado == EstadoPedido.cancelado)
        .lastOrNull;
    return entry?.nota ?? 'Pedido cancelado';
  }
}

// ─── Barra de progreso (4 pasos) — igual que ProgressBar en Next ──

class _ProgressBar extends StatelessWidget {
  final EstadoPedido estado;
  const _ProgressBar({required this.estado});

  static int _step(EstadoPedido e) => switch (e) {
    EstadoPedido.pendiente ||
    EstadoPedido.confirmado ||
    EstadoPedido.retrasado ||
    EstadoPedido.reprogramado => 1,
    EstadoPedido.recolectado ||
    EstadoPedido.enProceso    ||
    EstadoPedido.listo        => 2,
    EstadoPedido.enCamino     => 3,
    EstadoPedido.entregado    => 4,
    EstadoPedido.cancelado    => 0,
  };

  static const _labels = [
    'Por recoger',
    'En lavandería',
    'En camino',
    'Entregado',
  ];

  static const _colors = [
    Color(0xFFF59E0B), // amber — por recoger
    Color(0xFF8B5CF6), // purple — en lavandería
    Color(0xFFF97316), // orange — en camino
    Color(0xFF22C55E), // green — entregado
  ];

  @override
  Widget build(BuildContext context) {
    final step = _step(estado);
    if (step == 0) return const SizedBox.shrink();

    return Row(
      children: List.generate(_labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          // Línea conectora
          final idx  = i ~/ 2;
          final done = idx + 1 < step;
          return Expanded(
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                color: done ? _colors[idx] : AppColors.divider,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          );
        }

        // Círculo del paso
        final idx     = i ~/ 2;
        final done    = idx + 1 <= step;
        final current = idx + 1 == step;
        final color   = _colors[idx];

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20, height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? color : AppColors.divider,
                boxShadow: current
                    ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 6, spreadRadius: 1)]
                    : null,
              ),
              child: done
                  ? Center(
                      child: Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 3),
            Text(
              _labels[idx],
              style: TextStyle(
                fontSize: 8,
                fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                color: done ? color : AppColors.textHint,
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ─── Badge de pago ────────────────────────────────────────────
class _PayBadge extends StatelessWidget {
  final EstadoPago estado;
  const _PayBadge({required this.estado});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (estado) {
      EstadoPago.completado  => (AppColors.success, 'Pagado'),
      EstadoPago.pendiente   => (AppColors.warning, 'Pendiente'),
      EstadoPago.fallido     => (AppColors.error, 'Fallido'),
      EstadoPago.reembolsado => (AppColors.primary, 'Reembolsado'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color)),
    );
  }
}
