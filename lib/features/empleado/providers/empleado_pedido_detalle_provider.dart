// lib/features/empleado/providers/empleado_pedido_detalle_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

class EmpleadoPedidoDetalleState {
  final PedidoModel? pedido;
  final bool isLoading;
  final String? error;
  
  final List<Map<String, dynamic>>? repartidoresDisponibles;
  final bool isAssigning;
  final String? asignarError;

  EmpleadoPedidoDetalleState({
    this.pedido,
    this.isLoading = true,
    this.error,
    this.repartidoresDisponibles,
    this.isAssigning = false,
    this.asignarError,
  });

  EmpleadoPedidoDetalleState copyWith({
    PedidoModel? pedido,
    bool? isLoading,
    String? error,
    List<Map<String, dynamic>>? repartidoresDisponibles,
    bool? isAssigning,
    String? asignarError,
    bool clearAsignarError = false,
  }) {
    return EmpleadoPedidoDetalleState(
      pedido: pedido ?? this.pedido,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      repartidoresDisponibles: repartidoresDisponibles ?? this.repartidoresDisponibles,
      isAssigning: isAssigning ?? this.isAssigning,
      asignarError: clearAsignarError ? null : (asignarError ?? this.asignarError),
    );
  }
}

class EmpleadoPedidoDetalleNotifier extends StateNotifier<EmpleadoPedidoDetalleState> {
  final String pedidoId;

  EmpleadoPedidoDetalleNotifier(this.pedidoId) : super(EmpleadoPedidoDetalleState()) {
    loadPedido();
  }

  Future<void> loadPedido() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final p = await ApiService.getPedidoCompleto(pedidoId);
      state = state.copyWith(isLoading: false, pedido: p);
      _evaluarCargaRepartidores(p);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void _evaluarCargaRepartidores(PedidoModel p) {
    bool necesitaRecoleccion = (p.estado == EstadoPedido.pendiente || p.estado == EstadoPedido.confirmado) && p.repartidorRecoleccion == null;
    bool necesitaEntrega = p.estado == EstadoPedido.listo && p.repartidorEntrega == null;

    if (necesitaRecoleccion || necesitaEntrega) {
      loadRepartidoresDisponibles();
    } else {
      state = state.copyWith(repartidoresDisponibles: null);
    }
  }

  Future<void> loadRepartidoresDisponibles() async {
    try {
      final list = await ApiService.getRepartidoresEmpleado(estado: 'DISPONIBLE');
      state = state.copyWith(repartidoresDisponibles: list);
    } catch (e) {
      // En caso de error, inicializa vacío para no romper la UI
      state = state.copyWith(repartidoresDisponibles: []);
    }
  }

  Future<bool> asignarRepartidor(String repartidorId, String tipo) async {
    state = state.copyWith(isAssigning: true, clearAsignarError: true);
    try {
      await ApiService.asignarRepartidorEmpleado(pedidoId, repartidorId, tipo);
      state = state.copyWith(isAssigning: false);
      // Recargar el pedido actualizará todo el árbol y ocultará la sección si ya se asignó
      await loadPedido();
      return true;
    } catch (e) {
      state = state.copyWith(isAssigning: false, asignarError: e.toString());
      return false;
    }
  }
}

final empleadoPedidoDetalleProvider = StateNotifierProvider.autoDispose.family<EmpleadoPedidoDetalleNotifier, EmpleadoPedidoDetalleState, String>(
  (ref, pedidoId) => EmpleadoPedidoDetalleNotifier(pedidoId),
);
