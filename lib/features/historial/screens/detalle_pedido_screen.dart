// features/historial/screens/detalle_pedido_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../pedido/providers/pedido_provider.dart';

class DetallePedidoScreen extends ConsumerWidget {
  final String pedidoId;
  const DetallePedidoScreen({super.key, required this.pedidoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pedidoDetalleProvider(pedidoId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Detalle del pedido'),
        actions: [
          // Refrescar
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () => ref.invalidate(pedidoDetalleProvider(pedidoId)),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            const Text('No se pudo cargar el pedido',
              style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => ref.invalidate(pedidoDetalleProvider(pedidoId)),
              child: const Text('Reintentar'),
            ),
          ]),
        ),
        data: (pedido) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [

            // ─── Hero: estado + ID ──────────────────────────────
            _HeroEstado(pedido: pedido),
            const SizedBox(height: 16),

            // ─── Timeline de progreso (no cancelados) ───────────
            if (pedido.estado != EstadoPedido.cancelado) ...[
              _TimelinePasos(estado: pedido.estado),
              const SizedBox(height: 16),
            ],

            // ─── Banner cancelado ────────────────────────────────
            if (pedido.estado == EstadoPedido.cancelado)
              _BannerCancelado(pedido: pedido),

            // ─── Fechas clave ────────────────────────────────────
            _FechasCard(pedido: pedido),
            const SizedBox(height: 12),

            // ─── Repartidor asignado ─────────────────────────────
            if (pedido.repartidorRecoleccion != null || pedido.repartidorEntrega != null) ...[
              _RepartidorCard(pedido: pedido),
              const SizedBox(height: 12),
            ],

            // ─── Prendas ────────────────────────────────────────
            if (pedido.prendas.isNotEmpty) ...[
              _PrendasCard(pedido: pedido),
              const SizedBox(height: 12),
            ],

            // ─── Pago ────────────────────────────────────────────
            if (pedido.pago != null) ...[
              _PagoCard(pago: pedido.pago!),
              const SizedBox(height: 12),
            ],

            // ─── Dirección ───────────────────────────────────────
            if (pedido.direccion != null) ...[
              _DireccionCard(direccion: pedido.direccion!),
              const SizedBox(height: 12),
            ],

            // ─── Notas ───────────────────────────────────────────
            if (pedido.notasCliente != null && pedido.notasCliente!.isNotEmpty) ...[
              _InfoCard(
                title: 'Notas para el repartidor',
                icon: Icons.sticky_note_2_outlined,
                child: Text(pedido.notasCliente!,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
              ),
              const SizedBox(height: 12),
            ],

            // ─── Historial de estados ────────────────────────────
            if (pedido.historial.isNotEmpty) ...[
              _HistorialCard(historial: pedido.historial),
              const SizedBox(height: 12),
            ],

            // ─── Foto de entrega (visible para todos) ────────────
            if (pedido.fotoEntrega != null) ...[
              _FotoEntregaCard(url: pedido.fotoEntrega!),
              const SizedBox(height: 12),
            ],

            // ─── Botón: ir al tracking si está activo ────────────
            if (pedido.estaActivo) ...[
              const SizedBox(height: 4),
              FilledButton.icon(
                onPressed: () => context.push('/tracking/${pedido.id}'),
                icon: const Icon(Icons.location_on_outlined),
                label: const Text('Ver seguimiento en tiempo real'),
              ),
            ],

            // ─── Botón: cancelar pedido (solo PENDIENTE) ─────────
            if (pedido.estado == EstadoPedido.pendiente) ...[
              const SizedBox(height: 8),
              _BotonCancelar(pedidoId: pedido.id, ref: ref),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Hero con estado ──────────────────────────────────────────
class _HeroEstado extends StatelessWidget {
  final PedidoModel pedido;
  const _HeroEstado({required this.pedido});

  @override
  Widget build(BuildContext context) {
    final color = FormatUtils.estadoColor(pedido.estado);
    final bg    = FormatUtils.estadoBg(pedido.estado);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(children: [
        // Ícono grande del estado
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(_iconoEstado(pedido.estado), color: color, size: 30),
        ),
        const SizedBox(height: 12),
        Text(pedido.estado.label,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 4),
        Text('#${pedido.id.substring(0, 8).toUpperCase()}',
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text('Creado el ${FormatUtils.date(pedido.createdAt)}',
          style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
      ]),
    );
  }

  IconData _iconoEstado(EstadoPedido e) => switch (e) {
    EstadoPedido.pendiente    => Icons.hourglass_empty_outlined,
    EstadoPedido.confirmado   => Icons.check_circle_outlined,
    EstadoPedido.recolectado  => Icons.directions_bike_outlined,
    EstadoPedido.enProceso    => Icons.local_laundry_service_outlined,
    EstadoPedido.listo        => Icons.done_all_outlined,
    EstadoPedido.enCamino     => Icons.local_shipping_outlined,
    EstadoPedido.entregado    => Icons.home_outlined,
    EstadoPedido.cancelado    => Icons.cancel_outlined,
    EstadoPedido.retrasado    => Icons.access_time_filled_outlined,
    EstadoPedido.reprogramado => Icons.event_repeat_outlined,
  };
}

// ─── Timeline visual de pasos ─────────────────────────────────
class _TimelinePasos extends StatelessWidget {
  final EstadoPedido estado;
  const _TimelinePasos({required this.estado});

  static const _pasos = [
    (icon: Icons.receipt_outlined,         label: 'Pedido\nrecibido',  e: EstadoPedido.pendiente),
    (icon: Icons.check_outlined,           label: 'Confirmado',        e: EstadoPedido.confirmado),
    (icon: Icons.directions_bike_outlined, label: 'Ropa\nrecogida',    e: EstadoPedido.recolectado),
    (icon: Icons.local_laundry_service,    label: 'En\nlavado',        e: EstadoPedido.enProceso),
    (icon: Icons.done_all_outlined,        label: 'Listo',             e: EstadoPedido.listo),
    (icon: Icons.local_shipping_outlined,  label: 'En\ncamino',        e: EstadoPedido.enCamino),
    (icon: Icons.home_outlined,            label: 'Entregado',         e: EstadoPedido.entregado),
  ];

  @override
  Widget build(BuildContext context) {
    final stepActual = estado.step;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Progreso del pedido',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 16),
        Row(
          children: List.generate(_pasos.length * 2 - 1, (i) {
            if (i.isOdd) {
              final completado = (i ~/ 2) < stepActual;
              return Expanded(
                child: Container(height: 3,
                  decoration: BoxDecoration(
                    color: completado ? AppColors.primary : AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }
            final idx     = i ~/ 2;
            final paso    = _pasos[idx];
            final done    = paso.e.step < stepActual;
            final current = paso.e.step == stepActual;

            return Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: current ? 36 : 28,
                height: current ? 36 : 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? AppColors.primary
                      : current
                          ? AppColors.primary
                          : AppColors.divider.withValues(alpha: 0.5),
                  border: current
                      ? Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 3)
                      : null,
                  boxShadow: current ? [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8, spreadRadius: 1),
                  ] : null,
                ),
                child: Icon(
                  done ? Icons.check : paso.icon,
                  size: current ? 18 : 14,
                  color: (done || current) ? Colors.white : AppColors.textHint,
                ),
              ),
              const SizedBox(height: 4),
              Text(paso.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  height: 1.2,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                  color: current ? AppColors.primary : AppColors.textHint,
                ),
              ),
            ]);
          }),
        ),
      ]),
    );
  }
}

// ─── Banner cancelado ─────────────────────────────────────────
class _BannerCancelado extends StatelessWidget {
  final PedidoModel pedido;
  const _BannerCancelado({required this.pedido});

  @override
  Widget build(BuildContext context) {
    final cancelEntry = pedido.historial
        .where((h) => h.estado == EstadoPedido.cancelado)
        .lastOrNull;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.cancel_outlined, color: AppColors.error, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Pedido cancelado',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.error, fontSize: 14)),
          const SizedBox(height: 4),
          Text(
            cancelEntry?.nota ?? 'El pedido fue cancelado.',
            style: const TextStyle(fontSize: 13, color: AppColors.error, height: 1.4),
          ),
          if (cancelEntry?.createdAt != null) ...[
            const SizedBox(height: 4),
            Text(FormatUtils.date(cancelEntry!.createdAt),
              style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
          ],
        ])),
      ]),
    );
  }
}

// ─── Fechas clave ─────────────────────────────────────────────
class _FechasCard extends StatelessWidget {
  final PedidoModel pedido;
  const _FechasCard({required this.pedido});

  @override
  Widget build(BuildContext context) {
    final filas = <(String, String?, IconData, Color)>[
      ('Pedido creado', FormatUtils.date(pedido.createdAt), Icons.receipt_outlined, AppColors.primary),
      if (pedido.fechaRecoleccion != null)
        ('Recojo programado', FormatUtils.date(pedido.fechaRecoleccion), Icons.event_outlined, const Color(0xFF6366F1)),
      if (pedido.fechaEntregaEstimada != null)
        ('Entrega estimada', FormatUtils.dateShort(pedido.fechaEntregaEstimada), Icons.schedule_outlined, AppColors.warning),
      if (pedido.fechaEntregaReal != null)
        ('Entregado el', FormatUtils.date(pedido.fechaEntregaReal), Icons.check_circle_outlined, AppColors.success),
    ];

    return _InfoCard(
      title: 'Fechas',
      icon: Icons.calendar_today_outlined,
      child: Column(
        children: filas.map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: f.$4.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(f.$3, size: 16, color: f.$4),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.$1, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text(f.$2 ?? '—', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ])),
          ]),
        )).toList(),
      ),
    );
  }
}

// ─── Repartidor ───────────────────────────────────────────────
class _RepartidorCard extends StatelessWidget {
  final PedidoModel pedido;
  const _RepartidorCard({required this.pedido});

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      title: 'Repartidor',
      icon: Icons.directions_bike_outlined,
      child: Column(children: [
        if (pedido.repartidorRecoleccion != null)
          _RepartidorRow('Recolección', pedido.repartidorRecoleccion!),
        if (pedido.repartidorEntrega != null) ...[
          if (pedido.repartidorRecoleccion != null) const SizedBox(height: 10),
          _RepartidorRow('Entrega', pedido.repartidorEntrega!),
        ],
      ]),
    );
  }
}

class _RepartidorRow extends StatelessWidget {
  final String tipo;
  final RepartidorInfoModel repartidor;
  const _RepartidorRow(this.tipo, this.repartidor);

  @override
  Widget build(BuildContext context) => Row(children: [
    CircleAvatar(
      radius: 18,
      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
      child: Text(
        repartidor.nombreCompleto.isNotEmpty ? repartidor.nombreCompleto[0] : '?',
        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
      ),
    ),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tipo, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      Text(repartidor.nombreCompleto,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      if (repartidor.telefono != null)
        Text(repartidor.telefono!,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
    ])),
    if (repartidor.calificacion > 0)
      Row(children: [
        const Icon(Icons.star_rounded, color: AppColors.warning, size: 14),
        const SizedBox(width: 3),
        Text(repartidor.calificacion.toStringAsFixed(1),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
  ]);
}

// ─── Prendas ──────────────────────────────────────────────────
class _PrendasCard extends StatelessWidget {
  final PedidoModel pedido;
  const _PrendasCard({required this.pedido});

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      title: 'Prendas (${pedido.totalPrendas})',
      icon: Icons.checkroom_outlined,
      child: Column(children: [
        ...pedido.prendas.map((p) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text('${p.cantidad}',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 13)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(
              '${p.tipo[0].toUpperCase()}${p.tipo.substring(1)}',
              style: const TextStyle(fontSize: 13),
            )),
            Text(FormatUtils.currency(p.subtotal),
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
        )),
        const Divider(height: 16),
        if (pedido.tienePrendasExtra)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              const Icon(Icons.info_outline, size: 14, color: AppColors.warning),
              const SizedBox(width: 6),
              const Text('Cargo extra por +10 prendas aplicado',
                style: TextStyle(fontSize: 11, color: AppColors.warning)),
            ]),
          ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          Text(
            FormatUtils.currency(pedido.pago?.monto ?? pedido.montoTotal),
            style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary, fontSize: 18),
          ),
        ]),
      ]),
    );
  }
}

// ─── Pago ─────────────────────────────────────────────────────
class _PagoCard extends StatelessWidget {
  final PagoModel pago;
  const _PagoCard({required this.pago});

  @override
  Widget build(BuildContext context) {
    final (color, estadoLabel) = switch (pago.estado) {
      EstadoPago.completado  => (AppColors.success, '✓ Completado'),
      EstadoPago.pendiente   => (AppColors.warning,  '⏳ Pendiente'),
      EstadoPago.fallido     => (AppColors.error,    '✗ Fallido'),
      EstadoPago.reembolsado => (AppColors.primary,  '↩ Reembolsado'),
    };

    return _InfoCard(
      title: 'Pago',
      icon: Icons.receipt_long_outlined,
      child: Column(children: [
        _DetailRow(
          label: 'Método',
          value: pago.metodoPago == MetodoPago.paypal ? 'PayPal' : 'Efectivo',
          icon: pago.metodoPago == MetodoPago.paypal
              ? Icons.account_balance_wallet_outlined
              : Icons.payments_outlined,
        ),
        _DetailRow(
          label: 'Estado',
          value: estadoLabel,
          valueColor: color,
        ),
        _DetailRow(
          label: 'Monto',
          value: FormatUtils.currency(pago.monto),
          valueBold: true,
        ),
        if (pago.createdAt != null)
          _DetailRow(
            label: 'Fecha',
            value: FormatUtils.date(pago.createdAt),
          ),
      ]),
    );
  }
}

// ─── Dirección ────────────────────────────────────────────────
class _DireccionCard extends StatelessWidget {
  final DireccionModel direccion;
  const _DireccionCard({required this.direccion});

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      title: 'Dirección de recojo',
      icon: Icons.location_on_outlined,
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.home_outlined, color: AppColors.success, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(direccion.direccionCorta,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text(direccion.ciudad,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          if (direccion.referencia != null)
            Text(direccion.referencia!,
              style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
        ])),
      ]),
    );
  }
}

// ─── Historial de estados ─────────────────────────────────────
class _HistorialCard extends StatelessWidget {
  final List<HistorialPedidoModel> historial;
  const _HistorialCard({required this.historial});

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      title: 'Historial de estados',
      icon: Icons.history_outlined,
      child: Column(
        children: historial.reversed.map((h) {
          final color = FormatUtils.estadoColor(h.estado);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Column(children: [
                Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                ),
                if (h != historial.first)
                  Container(
                    width: 2, height: 30,
                    color: AppColors.divider,
                  ),
              ]),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(h.estado.label,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: color)),
                Text(FormatUtils.date(h.createdAt),
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                if (h.nota != null && h.nota!.isNotEmpty)
                  Text(h.nota!,
                    style: const TextStyle(fontSize: 12, color: AppColors.textHint, height: 1.4)),
              ])),
            ]),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Widgets base ─────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _InfoCard({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.divider),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      ]),
      const SizedBox(height: 12),
      const Divider(height: 1),
      const SizedBox(height: 12),
      child,
    ]),
  );
}

class _DetailRow extends StatelessWidget {
  final String label, value;
  final Color? valueColor;
  final bool valueBold;
  final IconData? icon;
  const _DetailRow({
    required this.label, required this.value,
    this.valueColor, this.valueBold = false, this.icon,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      if (icon != null) ...[Icon(icon, size: 14, color: AppColors.textSecondary), const SizedBox(width: 6)],
      Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      const Spacer(),
      Text(value, style: TextStyle(
        fontWeight: valueBold ? FontWeight.w800 : FontWeight.w600,
        fontSize: 13,
        color: valueColor ?? AppColors.textPrimary,
      )),
    ]),
  );
}

// ─── Botón cancelar pedido ────────────────────────────────────
class _BotonCancelar extends StatefulWidget {
  final String pedidoId;
  final WidgetRef ref;
  const _BotonCancelar({required this.pedidoId, required this.ref});

  @override
  State<_BotonCancelar> createState() => _BotonCancelarState();
}

class _BotonCancelarState extends State<_BotonCancelar> {
  bool _cancelando = false;

  Future<void> _confirmarCancelacion() async {
    final motivoCtrl = TextEditingController();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.cancel_outlined, color: AppColors.error, size: 22),
          SizedBox(width: 8),
          Text('Cancelar pedido', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
            '¿Estás seguro de que quieres cancelar este pedido? Esta acción no se puede deshacer.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: motivoCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Motivo (opcional)',
              hintText: '¿Por qué deseas cancelar?',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            style: const TextStyle(fontSize: 13),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _cancelando = true);
    try {
      await ApiService.cancelarPedido(widget.pedidoId, motivo: motivoCtrl.text.trim().isEmpty ? null : motivoCtrl.text.trim());
      widget.ref.invalidate(pedidoDetalleProvider(widget.pedidoId));
      widget.ref.invalidate(historialProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pedido cancelado'), backgroundColor: AppColors.error),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelando = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _cancelando ? null : _confirmarCancelacion,
    icon: _cancelando
        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error))
        : const Icon(Icons.cancel_outlined, color: AppColors.error, size: 18),
    label: Text(
      _cancelando ? 'Cancelando...' : 'Cancelar pedido',
      style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700),
    ),
    style: OutlinedButton.styleFrom(
      side: const BorderSide(color: AppColors.error, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      minimumSize: const Size(double.infinity, 44),
    ),
  );
}

// ─── Foto de entrega ──────────────────────────────────────────
class _FotoEntregaCard extends StatelessWidget {
  final String url;
  const _FotoEntregaCard({required this.url});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      boxShadow: [
        BoxShadow(
          color: AppColors.success.withValues(alpha: 0.08),
          blurRadius: 10, offset: const Offset(0, 3),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.camera_alt_outlined,
                  color: AppColors.success, size: 17),
            ),
            const SizedBox(width: 10),
            const Text(
              'Foto de entrega',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Verificado',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.success),
              ),
            ),
          ]),
        ),
        // Imagen
        GestureDetector(
          onTap: () => _verFotoCompleta(context),
          child: Image.network(
            url,
            width: double.infinity,
            height: 220,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 100, color: AppColors.surface,
              child: const Center(child: Icon(Icons.broken_image_outlined, color: AppColors.textHint)),
            ),
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : Container(
                    height: 220, color: AppColors.surface,
                    child: Center(
                      child: CircularProgressIndicator(
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                            : null,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            const Icon(Icons.touch_app_outlined, size: 13, color: AppColors.textHint),
            const SizedBox(width: 4),
            const Text(
              'Toca para ampliar',
              style: TextStyle(fontSize: 11, color: AppColors.textHint),
            ),
          ]),
        ),
      ],
    ),
  );

  void _verFotoCompleta(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Foto de entrega'),
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.network(url, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
