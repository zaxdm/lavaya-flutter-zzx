// lib/features/empleado/screens/empleado_nuevo_pedido_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../providers/nuevo_pedido_provider.dart';
import 'nuevo_pedido/nuevo_pedido_stepper.dart';

class EmpleadoNuevoPedidoScreen extends ConsumerStatefulWidget {
  const EmpleadoNuevoPedidoScreen({super.key});

  @override
  ConsumerState<EmpleadoNuevoPedidoScreen> createState() =>
      _EmpleadoNuevoPedidoScreenState();
}

class _EmpleadoNuevoPedidoScreenState
    extends ConsumerState<EmpleadoNuevoPedidoScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nuevoPedidoProvider);

    // Si el pedido fue creado exitosamente, mostramos la pantalla de éxito
    if (state.pedidoCreado != null) {
      return _buildSuccessScreen(context, ref, state.pedidoCreado!);
    }

    // Pantalla normal del Stepper
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Nuevo Pedido Presencial', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: AppColors.empleadoPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: const SafeArea(
        child: Column(
          children: [
            Expanded(
              child: NuevoPedidoStepper(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessScreen(BuildContext context, WidgetRef ref, PedidoCreadoExito exito) {
    final bool isEfectivo = exito.metodoPago == MetodoPago.efectivo;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 48.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle, color: AppColors.success, size: 80),
              ),
              const SizedBox(height: 32),
              const Text(
                '¡Pedido Registrado!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(
                'ID del Pedido: #${exito.id.toUpperCase()}',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 32),
              
              // Tarjeta de instrucciones de cobro o pago
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isEfectivo ? Colors.orange.shade50 : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isEfectivo ? Colors.orange.shade200 : Colors.blue.shade200),
                ),
                child: Column(
                  children: [
                    Icon(
                      isEfectivo ? Icons.payments_outlined : Icons.paypal,
                      color: isEfectivo ? Colors.orange.shade800 : Colors.blue.shade800,
                      size: 32,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      FormatUtils.currency(exito.montoTotal),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isEfectivo ? Colors.orange.shade900 : Colors.blue.shade900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isEfectivo 
                          ? 'Cobra en efectivo al cliente en el mostrador o al entregar las prendas.'
                          : 'Avisa al cliente que debe completar su pago mediante PayPal desde su app.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: isEfectivo ? Colors.orange.shade900 : Colors.blue.shade900,
                      ),
                    ),
                  ],
                ),
              ),
              
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    // Limpia el estado para empezar un nuevo pedido desde cero
                    ref.read(nuevoPedidoProvider.notifier).reset();
                  },
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Nuevo Pedido', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () {
                    // Limpia el estado por sanidad y navega al dashboard
                    context.go('/empleado/dashboard');
                    ref.read(nuevoPedidoProvider.notifier).reset();
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Ir al Dashboard', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
