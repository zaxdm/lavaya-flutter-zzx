// features/pagos/screens/pago_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_paypal_payment/flutter_paypal_payment.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/services/api_service.dart';

class PagoScreen extends ConsumerStatefulWidget {
  final String pedidoId;
  const PagoScreen({super.key, required this.pedidoId});
  @override
  ConsumerState<PagoScreen> createState() => _PagoScreenState();
}

class _PagoScreenState extends ConsumerState<PagoScreen> {
  bool _loading = true;
  bool _procesando = false;
  Map<String, dynamic>? _ordenPaypal;
  String? _error;

  @override
  void initState() {
    super.initState();
    _iniciarPago();
  }

  Future<void> _iniciarPago() async {
    try {
      final orden = await ApiService.crearOrdenPaypal(widget.pedidoId);
      setState(() { _ordenPaypal = orden; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _abrirPaypal() async {
    final orden = _ordenPaypal;
    if (orden == null) return;
    setState(() => _procesando = true);

    // Capture the container before entering the async/push context to avoid
    // "No ProviderScope found" when the original context is no longer valid.
    final container = ProviderScope.containerOf(context);

    try {
      Navigator.push(context, MaterialPageRoute(
        builder: (ctx) => ProviderScope(
          parent: container,
          child: PaypalCheckoutView(
            sandboxMode: AppConstants.paypalSandbox,
            clientId: AppConstants.paypalClientId,
            secretKey: AppConstants.paypalSecretId,
            transactions: [
              {
                'amount': {
                  'total': FormatUtils.convertirPenAUsd(orden['monto'].toDouble()).toStringAsFixed(2),
                  'currency': 'USD',
                  'details': {'subtotal': FormatUtils.convertirPenAUsd(orden['monto'].toDouble()).toStringAsFixed(2)},
                },
                'description': orden['descripcion'] ?? 'LavaYa — Pedido',
              },
            ],
            note: 'Pago LavaYa',
            onSuccess: (params) async {
              Navigator.pop(ctx);
              await ApiService.capturarPagoPaypal(
                pedidoId: widget.pedidoId,
                paypalOrderId: params['orderID'] ?? '',
                paypalCaptureId: params['paymentId'] ?? '',
              );
              if (mounted) context.pushReplacement('/tracking/${widget.pedidoId}');
            },
            onError: (e) {
              Navigator.pop(ctx);
              setState(() { _procesando = false; _error = 'Error en PayPal: $e'; });
            },
            onCancel: () {
              Navigator.pop(ctx);
              setState(() => _procesando = false);
            },
            // returnURL y cancelURL no son parámetros de este paquete (v1.0.8)
          ),
        ),
      ));
    } catch (e) {
      setState(() { _procesando = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final monto = (_ordenPaypal?['monto'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Pago con PayPal')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Resumen ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF003087), Color(0xFF009CDE)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.account_balance_wallet, color: Colors.white, size: 24),
                  SizedBox(width: 10),
                  Text('PayPal', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 20),
                const Text('Total a pagar', style: TextStyle(color: Colors.white70, fontSize: 13)),
                Text(FormatUtils.currency(monto),
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Pedido ${widget.pedidoId.substring(0, 8)}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ]),
            ),

            const SizedBox(height: 32),

            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_error!, style: const TextStyle(color: AppColors.error)),
              ),
              const SizedBox(height: 16),
            ],

            const Text('Pago seguro', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 4),
            const Text(
              'Serás redirigido al portal seguro de PayPal para completar el pago.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),

            const Spacer(),

            FilledButton.icon(
              onPressed: _procesando ? null : _abrirPaypal,
              icon: _procesando
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.open_in_new),
              label: Text(_procesando ? 'Procesando...' : 'Pagar con PayPal'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF009CDE)),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.pushReplacement('/tracking/${widget.pedidoId}'),
              child: const Text('Pagar más tarde (acordar con repartidor)'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
