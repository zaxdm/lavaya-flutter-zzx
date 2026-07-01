// lib/features/empleado/screens/nuevo_pedido/paso_entrega_widget.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/nuevo_pedido_provider.dart';

class PasoEntregaWidget extends ConsumerStatefulWidget {
  const PasoEntregaWidget({super.key});

  @override
  ConsumerState<PasoEntregaWidget> createState() => _PasoEntregaWidgetState();
}

class _PasoEntregaWidgetState extends ConsumerState<PasoEntregaWidget> {
  final _calleCtrl = TextEditingController();
  final _numeroCtrl = TextEditingController();
  final _coloniaCtrl = TextEditingController();
  final _ciudadCtrl = TextEditingController();
  final _estadoCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = ref.read(nuevoPedidoProvider);
    _calleCtrl.text = state.nuevaDireccion.calle;
    _numeroCtrl.text = state.nuevaDireccion.numero;
    _coloniaCtrl.text = state.nuevaDireccion.colonia;
    _ciudadCtrl.text = state.nuevaDireccion.ciudad;
    _estadoCtrl.text = state.nuevaDireccion.estado;
    _cpCtrl.text = state.nuevaDireccion.codigoPostal;

    // Listen for pedido reset
    ref.listenManual<NuevoPedidoState>(nuevoPedidoProvider, (previous, next) {
      if (previous?.pedidoCreado != null && next.pedidoCreado == null) {
        _calleCtrl.clear();
        _numeroCtrl.clear();
        _coloniaCtrl.clear();
        _ciudadCtrl.clear();
        _estadoCtrl.clear();
        _cpCtrl.clear();
      }
    });
  }

  @override
  void dispose() {
    _calleCtrl.dispose();
    _numeroCtrl.dispose();
    _coloniaCtrl.dispose();
    _ciudadCtrl.dispose();
    _estadoCtrl.dispose();
    _cpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nuevoPedidoProvider);
    final notifier = ref.read(nuevoPedidoProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.modoCliente == ModoCliente.registrado) ...[
          const Text('Dirección de entrega', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 16),
          // Opciones guardadas
          ...state.direccionesGuardadas.map((dir) => RadioListTile<String>(
                title: Text(dir.direccionCorta),
                subtitle: Text('${dir.ciudad}, ${dir.estado}'),
                value: dir.id,
                groupValue: state.modoDireccion == ModoDireccion.existente ? state.direccionSelId : null,
                activeColor: AppColors.primary,
                contentPadding: EdgeInsets.zero,
                onChanged: (v) {
                  notifier.setModoDireccion(ModoDireccion.existente);
                  if (v != null) notifier.setDireccionSelId(v);
                },
              )),
          // Opción nueva
          RadioListTile<String>(
            title: const Text('Agregar nueva dirección'),
            value: 'nueva',
            groupValue: state.modoDireccion == ModoDireccion.nueva ? 'nueva' : null,
            activeColor: AppColors.primary,
            contentPadding: EdgeInsets.zero,
            onChanged: (_) => notifier.setModoDireccion(ModoDireccion.nueva),
          ),
          const SizedBox(height: 16),
        ],
        
        // Formulario de nueva dirección
        if (state.modoCliente == ModoCliente.presencial || state.modoDireccion == ModoDireccion.nueva) ...[
          if (state.modoCliente == ModoCliente.presencial) ...[
            const Text('Dirección de entrega', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 16),
          ],
          _buildTextField(
            label: 'Calle *',
            controller: _calleCtrl,
            onChanged: (v) => notifier.updateNuevaDireccion(calle: v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  label: 'Número *',
                  controller: _numeroCtrl,
                  onChanged: (v) => notifier.updateNuevaDireccion(numero: v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  label: 'Colonia *',
                  controller: _coloniaCtrl,
                  onChanged: (v) => notifier.updateNuevaDireccion(colonia: v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: 'Ciudad *',
            controller: _ciudadCtrl,
            onChanged: (v) => notifier.updateNuevaDireccion(ciudad: v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  label: 'Estado',
                  controller: _estadoCtrl,
                  onChanged: (v) => notifier.updateNuevaDireccion(estadoStr: v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  label: 'C.P.',
                  keyboardType: TextInputType.number,
                  controller: _cpCtrl,
                  onChanged: (v) => notifier.updateNuevaDireccion(cp: v),
                ),
              ),
            ],
          ),
        ],
      ],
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
