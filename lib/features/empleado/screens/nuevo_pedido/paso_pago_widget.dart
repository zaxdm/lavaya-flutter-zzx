// lib/features/empleado/screens/nuevo_pedido/paso_pago_widget.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../data/models/models.dart' hide MetodoPago;
import '../../providers/nuevo_pedido_provider.dart';

class PasoPagoWidget extends ConsumerStatefulWidget {
  const PasoPagoWidget({super.key});

  @override
  ConsumerState<PasoPagoWidget> createState() => _PasoPagoWidgetState();
}

class _PasoPagoWidgetState extends ConsumerState<PasoPagoWidget> {
  final _notasCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = ref.read(nuevoPedidoProvider);
    _notasCtrl.text = state.notasInternas;

    // Listen for pedido reset
    ref.listenManual<NuevoPedidoState>(nuevoPedidoProvider, (previous, next) {
      if (previous?.pedidoCreado != null && next.pedidoCreado == null) {
        _notasCtrl.clear();
      }
    });
  }

  @override
  void dispose() {
    _notasCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nuevoPedidoProvider);
    final notifier = ref.read(nuevoPedidoProvider.notifier);

    // Cálculos para el resumen
    final showRecargo = notifier.tienePrendasExtra;
    final descuentoPct = notifier.descuento;
    final bruto = notifier.montoBruto;
    final montoDescuento = bruto * (descuentoPct / 100);

    String nombreCliente = '';
    if (state.modoCliente == ModoCliente.presencial) {
      nombreCliente = '${state.nombrePresencial} ${state.apellidoPresencial}'.trim();
    } else if (state.clienteSel != null) {
      nombreCliente = '${state.clienteSel!['nombre']} ${state.clienteSel!['apellido'] ?? ''}'.trim();
    }

    String direccionTexto = '';
    if (state.requiereEntrega) {
      if (state.modoCliente == ModoCliente.registrado && state.modoDireccion == ModoDireccion.existente) {
        DireccionModel? dir;
        if (state.direccionesGuardadas.isNotEmpty) {
          dir = state.direccionesGuardadas.firstWhere(
            (d) => d.id == state.direccionSelId,
            orElse: () => state.direccionesGuardadas.first,
          );
        }
        direccionTexto = dir?.direccionCorta ?? '';
      } else {
        direccionTexto = '${state.nuevaDireccion.calle} ${state.nuevaDireccion.numero}, ${state.nuevaDireccion.colonia}';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Método de Pago', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildPagoCard(
                titulo: 'Efectivo',
                icon: Icons.payments_outlined,
                isSelected: state.metodoPago == MetodoPago.efectivo,
                onTap: () => notifier.setMetodoPago(MetodoPago.efectivo),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPagoCard(
                titulo: 'PayPal',
                icon: Icons.credit_card_outlined,
                isSelected: state.metodoPago == MetodoPago.paypal,
                onTap: () => notifier.setMetodoPago(MetodoPago.paypal),
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 24),
        const Text('Notas internas (opcional)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        const SizedBox(height: 12),
        TextField(
          controller: _notasCtrl,
          maxLines: 3,
          onChanged: (v) => notifier.setNotasInternas(v),
          decoration: InputDecoration(
            hintText: 'Ej. Cuidado con manchas especiales...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),

        const SizedBox(height: 32),
        const Text('Resumen del Pedido', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        const SizedBox(height: 16),
        
        // Tarjeta de resumen
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResumenRow('Cliente:', nombreCliente.isEmpty ? 'Sin especificar' : nombreCliente),
              if (state.requiereEntrega) ...[
                const SizedBox(height: 8),
                _buildResumenRow('Entrega en:', direccionTexto.isEmpty ? 'Sin especificar' : direccionTexto),
              ],
              const Divider(height: 24),
              
              // Prendas
              const Text('Prendas:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ...state.lineas.map((l) {
                double precioU = l.prenda.precioUnitario.toDouble();
                if (showRecargo) precioU += l.prenda.precioExtra.toDouble();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${l.cantidad}x ${l.prenda.nombre}', style: TextStyle(color: Colors.grey.shade700)),
                      Text(FormatUtils.currency(precioU * l.cantidad), style: TextStyle(color: Colors.grey.shade700)),
                    ],
                  ),
                );
              }),
              
              const Divider(height: 24),
              
              // Totales
              _buildTotalesRow('Subtotal', FormatUtils.currency(bruto)),
              if (descuentoPct > 0) ...[
                const SizedBox(height: 4),
                _buildTotalesRow('Descuento (${descuentoPct.toInt()}%)', '-${FormatUtils.currency(montoDescuento)}', color: Colors.green),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Final', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(FormatUtils.currency(notifier.montoTotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primary)),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed: state.guardando
                ? null
                : () async {
                    final error = await notifier.registrarPedido();
                    if (error != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error), backgroundColor: Colors.red),
                      );
                    }
                    // Si error == null, no hacemos nada. El widget padre escuchará state.pedidoCreado != null y navegará automáticamente a la pantalla de éxito.
                  },
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: state.guardando
                ? const SizedBox(
                    height: 24, width: 24,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Registrar Pedido', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildResumenRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 80, child: Text(label, style: TextStyle(color: Colors.grey.shade600))),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
      ],
    );
  }

  Widget _buildTotalesRow(String label, String value, {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: color ?? Colors.grey.shade600)),
        Text(value, style: TextStyle(fontWeight: FontWeight.w500, color: color)),
      ],
    );
  }

  Widget _buildPagoCard({required String titulo, required IconData icon, required bool isSelected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.05) : Colors.white,
          border: Border.all(color: isSelected ? AppColors.primary : Colors.grey.shade300, width: isSelected ? 2 : 1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? AppColors.primary : Colors.grey.shade500, size: 28),
            const SizedBox(height: 8),
            Text(titulo, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? AppColors.primary : Colors.grey.shade700)),
          ],
        ),
      ),
    );
  }
}
