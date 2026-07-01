// features/home/widgets/pedido_activo_card.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';

class PedidoActivoCard extends StatelessWidget {
  final PedidoModel pedido;
  const PedidoActivoCard({super.key, required this.pedido});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/tracking/${pedido.id}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Row(children: [
                Icon(Icons.local_shipping_outlined, color: AppColors.primary, size: 18),
                SizedBox(width: 6),
                Text('Pedido en curso', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 13)),
              ]),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: FormatUtils.estadoColor(pedido.estado).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(pedido.estado.label,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: FormatUtils.estadoColor(pedido.estado))),
              ),
            ]),
            const SizedBox(height: 12),

            // Timeline rápida
            _MiniTimeline(estado: pedido.estado),

            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${pedido.totalPrendas} prendas • ${FormatUtils.currency(pedido.pago?.monto ?? pedido.montoTotal)}',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              const Text('Ver detalles →', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _MiniTimeline extends StatelessWidget {
  final EstadoPedido estado;
  const _MiniTimeline({required this.estado});

  @override
  Widget build(BuildContext context) {
    const steps = [EstadoPedido.pendiente, EstadoPedido.recolectado, EstadoPedido.enProceso, EstadoPedido.entregado];
    final currentStep = estado.step;

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          // Línea
          final stepIdx = steps[(i ~/ 2)].step;
          final done = currentStep > stepIdx;
          return Expanded(child: Container(height: 2, color: done ? AppColors.primary : AppColors.divider));
        }
        final stepEnum = steps[i ~/ 2];
        final done = currentStep >= stepEnum.step;
        return Container(
          width: 24, height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? AppColors.primary : AppColors.divider,
          ),
          child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
        );
      }),
    );
  }
}
