// features/pedido/screens/seleccionar_prendas_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../providers/pedido_provider.dart';

class SeleccionarPrendasScreen extends ConsumerStatefulWidget {
  const SeleccionarPrendasScreen({super.key});
  @override
  ConsumerState<SeleccionarPrendasScreen> createState() => _State();
}

class _State extends ConsumerState<SeleccionarPrendasScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(nuevoPedidoProvider.notifier).cargarCatalogo();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nuevoPedidoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Selecciona las prendas')),
      body: state.cargandoCatalogo
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Aviso > 10 prendas
                if (state.tienePrendasExtra)
                  Container(
                    color: AppColors.warning.withOpacity(0.1),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: const Row(children: [
                      Icon(Icons.info_outline, color: AppColors.warning, size: 18),
                      SizedBox(width: 8),
                      Expanded(child: Text(
                        'Más de 10 prendas — se aplica un cargo adicional por prenda.',
                        style: TextStyle(fontSize: 12, color: AppColors.warning, fontWeight: FontWeight.w500),
                      )),
                    ]),
                  ),

                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemCount: state.catalogo.length,
                    itemBuilder: (_, i) {
                      final item = state.catalogo[i];
                      final cantidad = state.cantidadPorTipo[item.nombre] ?? 0;
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: cantidad > 0 ? AppColors.primary : AppColors.divider,
                            width: cantidad > 0 ? 1.5 : 1,
                          ),
                        ),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(item.nombre.substring(0, 1).toUpperCase() + item.nombre.substring(1),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(
                              FormatUtils.currency(
                                state.tienePrendasExtra ? item.precioUnitario + item.precioExtra : item.precioUnitario,
                              ) + ' /prenda',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ])),
                          Row(children: [
                            _CounterBtn(
                              icon: Icons.remove,
                              onTap: cantidad > 0
                                  ? () => ref.read(nuevoPedidoProvider.notifier).setCantidad(item.nombre, cantidad - 1)
                                  : null,
                            ),
                            Container(
                              width: 40, alignment: Alignment.center,
                              child: Text('$cantidad',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                            ),
                            _CounterBtn(
                              icon: Icons.add,
                              onTap: () => ref.read(nuevoPedidoProvider.notifier).setCantidad(item.nombre, cantidad + 1),
                            ),
                          ]),
                        ]),
                      );
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: state.totalPrendas > 0
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('${state.totalPrendas} prendas', style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Est. ${FormatUtils.currency(state.montoEstimado)}',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 16)),
                  ]),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => context.push('/pedido/programar'),
                    child: const Text('Continuar'),
                  ),
                ]),
              ),
            )
          : null,
    );
  }
}

class _CounterBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _CounterBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
          color: onTap != null ? AppColors.primary.withOpacity(0.1) : AppColors.divider.withOpacity(0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: onTap != null ? AppColors.primary : AppColors.textHint),
      ),
    );
  }
}
