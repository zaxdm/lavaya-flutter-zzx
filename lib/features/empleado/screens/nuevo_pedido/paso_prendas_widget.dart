import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../data/models/models.dart';
import '../../providers/nuevo_pedido_provider.dart';

class PasoPrendasWidget extends ConsumerStatefulWidget {
  const PasoPrendasWidget({super.key});

  @override
  ConsumerState<PasoPrendasWidget> createState() => _PasoPrendasWidgetState();
}

class _PasoPrendasWidgetState extends ConsumerState<PasoPrendasWidget> {
  CatalogoPrendaModel? _selectedPrenda;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nuevoPedidoProvider);
    final notifier = ref.read(nuevoPedidoProvider.notifier);

    // Banners
    final showRecargo = notifier.tienePrendasExtra;
    final showDescuento = state.membresiaActiva != null && state.membresiaActiva!.estado == 'ACTIVA';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.loadingCatalogo)
          const Center(child: Padding(
            padding: EdgeInsets.all(16.0),
            child: CircularProgressIndicator(),
          ))
        else if (state.catalogo.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Text('No hay prendas disponibles en el catálogo'),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<CatalogoPrendaModel>(
                  decoration: InputDecoration(
                    labelText: 'Seleccionar prenda',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  value: _selectedPrenda,
                  items: state.catalogo.map((prenda) {
                    return DropdownMenuItem(
                      value: prenda,
                      child: Text('${prenda.nombre} - ${FormatUtils.currency(prenda.precioUnitario)}'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedPrenda = val);
                  },
                ),
              ),
              const SizedBox(width: 12),
              // ✅ SOLUCIÓN: Envuelve el botón en Expanded
              Expanded(
                child: FilledButton.icon(
                  onPressed: _selectedPrenda == null
                      ? null
                      : () {
                          notifier.agregarPrenda(_selectedPrenda!);
                          setState(() => _selectedPrenda = null);
                        },
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 16),

        // Banners
        if (showRecargo)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              border: Border.all(color: Colors.orange.shade200),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Más de 10 prendas — se aplica cargo extra por prenda',
                    style: TextStyle(color: Colors.orange.shade900, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

        if (showDescuento)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              border: Border.all(color: Colors.green.shade200),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.celebration, color: Colors.green.shade800, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Membresía ${state.membresiaActiva!.tipoLabel} — ${notifier.descuento.toInt()}% de descuento aplicado!',
                    style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

        // Lista de prendas
        if (state.lineas.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: const Column(
              children: [
                Icon(Icons.checkroom, size: 32, color: Colors.grey),
                SizedBox(height: 8),
                Text('Aún no has agregado prendas', style: TextStyle(color: Colors.grey)),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.lineas.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (ctx, i) {
              final linea = state.lineas[i];
              // Subtotal de la línea: (precioUnitario + (recargo ? precioExtra : 0)) * cantidad
              double precioU = linea.prenda.precioUnitario.toDouble();
              if (showRecargo) {
                precioU += linea.prenda.precioExtra.toDouble();
              }
              final subtotalLinea = precioU * linea.cantidad;

              return Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(linea.prenda.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          '${FormatUtils.currency(precioU)} c/u${showRecargo && linea.prenda.precioExtra > 0 ? ' (incl. extra)' : ''}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  // Controles de cantidad
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove, size: 16),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          onPressed: () => notifier.cambiarCantidadPrenda(i, -1),
                        ),
                        Text('${linea.cantidad}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        IconButton(
                          icon: const Icon(Icons.add, size: 16),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          onPressed: () => notifier.cambiarCantidadPrenda(i, 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 70,
                    child: Text(
                      FormatUtils.currency(subtotalLinea),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => notifier.removerPrenda(i),
                  ),
                ],
              );
            },
          ),

        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Total parcial:', style: TextStyle(fontSize: 16, color: Colors.grey)),
            Text(
              FormatUtils.currency(notifier.montoTotal),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ],
        ),
      ],
    );
  }
}