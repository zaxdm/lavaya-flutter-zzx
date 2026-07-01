// lib/features/empleado/screens/nuevo_pedido/paso_cliente_widget.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/nuevo_pedido_provider.dart';

class PasoClienteWidget extends ConsumerStatefulWidget {
  const PasoClienteWidget({super.key});

  @override
  ConsumerState<PasoClienteWidget> createState() => _PasoClienteWidgetState();
}

class _PasoClienteWidgetState extends ConsumerState<PasoClienteWidget> {
  Timer? _debounce;
  final _searchCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _apellidoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = ref.read(nuevoPedidoProvider);
    _nombreCtrl.text = state.nombrePresencial;
    _apellidoCtrl.text = state.apellidoPresencial;
    _telefonoCtrl.text = state.telefonoPresencial;

    // Listen for pedido reset
    ref.listenManual<NuevoPedidoState>(nuevoPedidoProvider, (previous, next) {
      // Detectar reset global desde pantalla de éxito
      if (previous?.pedidoCreado != null && next.pedidoCreado == null) {
        _nombreCtrl.clear();
        _apellidoCtrl.clear();
        _telefonoCtrl.clear();
        _searchCtrl.clear();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _nombreCtrl.dispose();
    _apellidoCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(nuevoPedidoProvider.notifier).buscarClientes(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nuevoPedidoProvider);
    final notifier = ref.read(nuevoPedidoProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Toggle Modo Cliente
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              _buildSegmentBtn(
                title: 'Cliente nuevo',
                icon: Icons.person_add_alt_1_outlined,
                isSelected: state.modoCliente == ModoCliente.presencial,
                onTap: () => notifier.setModoCliente(ModoCliente.presencial),
              ),
              _buildSegmentBtn(
                title: 'Registrado',
                icon: Icons.search,
                isSelected: state.modoCliente == ModoCliente.registrado,
                onTap: () => notifier.setModoCliente(ModoCliente.registrado),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Formulario según modo
        if (state.modoCliente == ModoCliente.presencial) ...[
          const Text('Datos del cliente', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 16),
          _buildTextField(
            label: 'Nombre *',
            controller: _nombreCtrl,
            onChanged: (v) => notifier.setPresencialData(nombre: v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  label: 'Apellido',
                  controller: _apellidoCtrl,
                  onChanged: (v) => notifier.setPresencialData(apellido: v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  label: 'Teléfono',
                  keyboardType: TextInputType.phone,
                  controller: _telefonoCtrl,
                  onChanged: (v) => notifier.setPresencialData(telefono: v),
                ),
              ),
            ],
          ),
        ] else ...[
          // Modo Registrado
          if (state.clienteSel != null) ...[
            // Cliente Seleccionado Card
            Card(
              elevation: 0,
              color: AppColors.primary.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.primary,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${state.clienteSel!['nombre']} ${state.clienteSel!['apellido'] ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          if (state.membresiaActiva != null) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Membresía ${state.membresiaActiva!.tipoLabel}',
                                style: TextStyle(fontSize: 10, color: Colors.green.shade800, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () {
                        _searchCtrl.clear();
                        notifier.limpiarClienteSeleccionado();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Búsqueda
            TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                labelText: 'Buscar cliente por nombre o teléfono...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: state.buscando
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            if (state.sugeridos.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.sugeridos.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final c = state.sugeridos[i];
                    return ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text('${c['nombre']} ${c['apellido'] ?? ''}'),
                      subtitle: c['telefono'] != null ? Text(c['telefono']) : null,
                      onTap: () {
                        _searchCtrl.text = '${c['nombre']} ${c['apellido'] ?? ''}';
                        notifier.seleccionarCliente(c);
                        // Cerrar teclado
                        FocusScope.of(context).unfocus();
                      },
                    );
                  },
                ),
              ),
            ] else if (!state.buscando && _searchCtrl.text.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'No se encontró ningún cliente.\nIntenta cambiar a "Cliente nuevo".',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            ],
          ]
        ],

        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 16),

        // Toggle Entrega
        SwitchListTile(
          title: const Text('¿Entrega a domicilio?', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Si se activa, el repartidor llevará la ropa terminada.'),
          value: state.requiereEntrega,
          activeColor: AppColors.primary,
          onChanged: (v) => notifier.setRequiereEntrega(v),
        ),
      ],
    );
  }

  Widget _buildSegmentBtn({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? AppColors.primary : Colors.grey.shade600),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isSelected ? AppColors.primary : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required Function(String) onChanged,
    TextEditingController? controller,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
