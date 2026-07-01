// features/pedido/screens/resumen_pedido_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../providers/pedido_provider.dart';

class ResumenPedidoScreen extends ConsumerStatefulWidget {
  const ResumenPedidoScreen({super.key});
  @override
  ConsumerState<ResumenPedidoScreen> createState() => _State();
}

class _State extends ConsumerState<ResumenPedidoScreen> {
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Cargar saldo de puntos al entrar al resumen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(nuevoPedidoProvider.notifier).cargarSaldoPuntos();
    });
  }

  Future<void> _confirmar() async {
    final state = ref.read(nuevoPedidoProvider);
    if (state.metodoPago == null) {
      setState(() => _error = 'Selecciona un método de pago');
      return;
    }
    setState(() { _enviando = true; _error = null; });
    final pedido = await ref.read(nuevoPedidoProvider.notifier).confirmarPedido();
    if (!mounted) return;
    if (pedido != null) {
      if (state.metodoPago == MetodoPago.paypal) {
        context.pushReplacement('/pago/${pedido.id}');
      } else {
        context.pushReplacement('/tracking/${pedido.id}');
      }
    } else {
      setState(() { _enviando = false; _error = ref.read(nuevoPedidoProvider).error; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nuevoPedidoProvider);
    final notifier = ref.read(nuevoPedidoProvider.notifier);

    // Puntos: 50 pts = S/5 → máximo aplicable en múltiplos de 50
    final saldo = state.saldoPuntos;
    final maxPuntos = (saldo ~/ 50) * 50;

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen del pedido')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [

          // ─── Dirección ───────────────────────────────────────────
          _Section(
            icon: Icons.location_on_outlined, color: AppColors.primary, title: 'Dirección de recojo',
            child: Text(state.direccion?.direccionCompleta ?? '—',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),

          const SizedBox(height: 14),

          // ─── Prendas ─────────────────────────────────────────────
          _Section(
            icon: Icons.checkroom_outlined, color: const Color(0xFF7C3AED), title: 'Prendas',
            child: Column(children: [
              ...state.catalogo
                  .where((c) => (state.cantidadPorTipo[c.nombre] ?? 0) > 0)
                  .map((c) {
                    final cant = state.cantidadPorTipo[c.nombre]!;
                    final precio = state.tienePrendasExtra
                        ? c.precioUnitario + c.precioExtra
                        : c.precioUnitario;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(
                          '${c.nombre.substring(0, 1).toUpperCase()}${c.nombre.substring(1)} x$cant',
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                        Text(FormatUtils.currency(precio * cant),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ]),
                    );
                  }),
              const Divider(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(
                  '${state.totalPrendas} prendas${state.tienePrendasExtra ? ' (cargo extra)' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                Text(FormatUtils.currency(state.montoEstimado),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.primary)),
              ]),
            ]),
          ),

          const SizedBox(height: 14),

          // ─── Fecha ───────────────────────────────────────────────
          _Section(
            icon: Icons.calendar_today_outlined, color: AppColors.success, title: 'Recojo',
            child: Text(
              state.fechaRecoleccion != null
                  ? FormatUtils.date(state.fechaRecoleccion)
                  : 'Coordinar con el repartidor',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),

          const SizedBox(height: 14),

          // ─── Canje de puntos ─────────────────────────────────────
          if (saldo >= 50) ...[
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: state.puntosACanjear > 0
                    ? AppColors.warning.withValues(alpha: 0.06)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: state.puntosACanjear > 0
                      ? AppColors.warning
                      : AppColors.divider,
                  width: state.puntosACanjear > 0 ? 1.5 : 1,
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.star_rounded, color: AppColors.warning, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Usar puntos — tienes $saldo pts',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ]),
                const SizedBox(height: 4),
                const Text(
                  '50 puntos = S/5.00 de descuento',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.warning,
                        thumbColor: AppColors.warning,
                        inactiveTrackColor: AppColors.divider,
                        overlayColor: AppColors.warning.withValues(alpha: 0.15),
                        trackHeight: 4,
                      ),
                      child: Slider(
                        value: state.puntosACanjear.toDouble(),
                        min: 0,
                        max: maxPuntos.toDouble(),
                        divisions: maxPuntos ~/ 50,
                        onChanged: (v) => notifier.setPuntosACanjear(v.round()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 72,
                    child: Text(
                      state.puntosACanjear > 0
                          ? '−${FormatUtils.currency(state.descuentoPuntos)}'
                          : '0 pts',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: state.puntosACanjear > 0
                            ? AppColors.warning
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ]),
                if (state.puntosACanjear > 0)
                  GestureDetector(
                    onTap: () => notifier.setPuntosACanjear(0),
                    child: const Text(
                      'Quitar descuento de puntos',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 14),
          ] else if (saldo > 0) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(children: [
                const Icon(Icons.star_outline, color: AppColors.textHint, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tienes $saldo pts — necesitas al menos 50 para canjear.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),
          ],

          // ─── Resumen de total ─────────────────────────────────────
          if (state.puntosACanjear > 0) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Subtotal',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  Text(FormatUtils.currency(state.montoEstimado),
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ]),
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('⭐ ${state.puntosACanjear} puntos',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.warning, fontWeight: FontWeight.w600)),
                  Text('−${FormatUtils.currency(state.descuentoPuntos)}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.warning, fontWeight: FontWeight.w600)),
                ]),
                const Divider(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Total a pagar',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  Text(FormatUtils.currency(state.montoFinal),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primary)),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
          ],

          // ─── Método de pago ──────────────────────────────────────
          const Text('Método de pago',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          _MetodoPagoSelector(
            seleccionado: state.metodoPago,
            onChanged: (m) => notifier.setMetodoPago(m),
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
          ],

          const SizedBox(height: 24),

          if (state.tienePrendasExtra)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(children: [
                Icon(Icons.warning_amber_outlined, color: AppColors.warning, size: 18),
                SizedBox(width: 8),
                Expanded(child: Text(
                    'Más de 10 prendas: se aplica cargo adicional por prenda.',
                    style: TextStyle(fontSize: 12, color: AppColors.warning))),
              ]),
            ),

          FilledButton(
            onPressed: _enviando ? null : _confirmar,
            child: _enviando
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text('Confirmar pedido — ${FormatUtils.currency(state.montoFinal)}'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final Widget child;
  const _Section(
      {required this.icon, required this.color, required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ]),
          const SizedBox(height: 10),
          child,
        ]),
      );
}

class _MetodoPagoSelector extends StatelessWidget {
  final MetodoPago? seleccionado;
  final void Function(MetodoPago) onChanged;
  const _MetodoPagoSelector({this.seleccionado, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: _PagoTile(
          icon: Icons.account_balance_wallet_outlined,
          label: 'PayPal',
          selected: seleccionado == MetodoPago.paypal,
          onTap: () => onChanged(MetodoPago.paypal),
        )),
        const SizedBox(width: 12),
        Expanded(child: _PagoTile(
          icon: Icons.payments_outlined,
          label: 'Efectivo',
          selected: seleccionado == MetodoPago.efectivo,
          onTap: () => onChanged(MetodoPago.efectivo),
        )),
      ]);
}

class _PagoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PagoTile(
      {required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary.withValues(alpha: 0.05) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected ? AppColors.primary : AppColors.divider,
                width: selected ? 2 : 1),
          ),
          child: Column(children: [
            Icon(icon,
                color: selected ? AppColors.primary : AppColors.textSecondary, size: 28),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: selected ? AppColors.primary : AppColors.textPrimary)),
          ]),
        ),
      );
}
