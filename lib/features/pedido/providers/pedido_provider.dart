// features/pedido/providers/pedido_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

// ─── Estado de creación de pedido (wizard) ────────────────────
class NuevoPedidoState {
  final DireccionModel? direccion;
  final List<CatalogoPrendaModel> catalogo;
  final Map<String, int> cantidadPorTipo; // tipo -> cantidad
  final DateTime? fechaRecoleccion;
  final String? notas;
  final MetodoPago? metodoPago;
  final bool cargandoCatalogo;
  final String? error;
  final int puntosACanjear;   // múltiplos de 50; 50 pts = S/5
  final int saldoPuntos;      // saldo actual del cliente
  final String? franjaRecoleccion; // "08:00-10:00", etc.

  const NuevoPedidoState({
    this.direccion, this.catalogo = const [],
    this.cantidadPorTipo = const {}, this.fechaRecoleccion,
    this.notas, this.metodoPago, this.cargandoCatalogo = false, this.error,
    this.puntosACanjear = 0, this.saldoPuntos = 0,
    this.franjaRecoleccion,
  });

  int get totalPrendas => cantidadPorTipo.values.fold(0, (a, b) => a + b);
  bool get tienePrendasExtra => totalPrendas > 10;

  double get montoEstimado {
    double total = 0;
    for (final entry in cantidadPorTipo.entries) {
      final item = catalogo.firstWhere(
        (c) => c.nombre == entry.key,
        orElse: () => const CatalogoPrendaModel(id: '', nombre: '', precioUnitario: 0),
      );
      final precio = tienePrendasExtra
          ? item.precioUnitario + item.precioExtra
          : item.precioUnitario;
      total += precio * entry.value;
    }
    return total;
  }

  // Descuento por puntos: 50 pts = S/5 → 10 pts = S/1
  double get descuentoPuntos => puntosACanjear / 10.0;

  double get montoFinal => (montoEstimado - descuentoPuntos).clamp(0.5, double.infinity);

  List<Map<String, dynamic>> get prendasPayload => cantidadPorTipo.entries
      .where((e) => e.value > 0)
      .map((e) => {'tipo': e.key, 'cantidad': e.value})
      .toList();

  NuevoPedidoState copyWith({
    DireccionModel? direccion,
    List<CatalogoPrendaModel>? catalogo,
    Map<String, int>? cantidadPorTipo,
    DateTime? fechaRecoleccion,
    String? notas,
    MetodoPago? metodoPago,
    bool? cargandoCatalogo,
    String? error,
    bool clearDireccion = false,
    int? puntosACanjear,
    int? saldoPuntos,
    String? franjaRecoleccion,
    bool clearFranja = false,
  }) => NuevoPedidoState(
    direccion: clearDireccion ? null : (direccion ?? this.direccion),
    catalogo: catalogo ?? this.catalogo,
    cantidadPorTipo: cantidadPorTipo ?? this.cantidadPorTipo,
    fechaRecoleccion: fechaRecoleccion ?? this.fechaRecoleccion,
    notas: notas ?? this.notas,
    metodoPago: metodoPago ?? this.metodoPago,
    cargandoCatalogo: cargandoCatalogo ?? this.cargandoCatalogo,
    error: error,
    puntosACanjear: puntosACanjear ?? this.puntosACanjear,
    saldoPuntos: saldoPuntos ?? this.saldoPuntos,
    franjaRecoleccion: clearFranja ? null : (franjaRecoleccion ?? this.franjaRecoleccion),
  );
}

class NuevoPedidoNotifier extends Notifier<NuevoPedidoState> {
  @override
  NuevoPedidoState build() => const NuevoPedidoState();

  Future<void> cargarCatalogo() async {
    state = state.copyWith(cargandoCatalogo: true);
    try {
      final catalogo = await ApiService.getCatalogo();
      state = state.copyWith(catalogo: catalogo, cargandoCatalogo: false);
    } catch (e) {
      state = state.copyWith(cargandoCatalogo: false, error: 'Error cargando catálogo');
    }
  }

  /// Carga el saldo de puntos del cliente para mostrarlo en el resumen
  Future<void> cargarSaldoPuntos() async {
    try {
      final data = await ApiService.getPuntos();
      state = state.copyWith(saldoPuntos: data.saldo);
    } catch (_) {}
  }

  void setDireccion(DireccionModel d) => state = state.copyWith(direccion: d);

  void setCantidad(String tipo, int cantidad) {
    final nueva = Map<String, int>.from(state.cantidadPorTipo);
    if (cantidad <= 0) nueva.remove(tipo); else nueva[tipo] = cantidad;
    state = state.copyWith(cantidadPorTipo: nueva);
  }

  void setFechaRecoleccion(DateTime? fecha) => state = state.copyWith(fechaRecoleccion: fecha);
  void setFranjaRecoleccion(String? franja) => state = franja == null
      ? state.copyWith(clearFranja: true)
      : state.copyWith(franjaRecoleccion: franja);
  void setNotas(String notas) => state = state.copyWith(notas: notas);
  void setMetodoPago(MetodoPago m) => state = state.copyWith(metodoPago: m);

  void setPuntosACanjear(int puntos) {
    // Asegurar múltiplo de 50, no superar el saldo
    final redondeado = (puntos ~/ 50) * 50;
    final limitado = redondeado.clamp(0, state.saldoPuntos);
    state = state.copyWith(puntosACanjear: limitado);
  }

  void reset() => state = const NuevoPedidoState();

  Future<PedidoModel?> confirmarPedido() async {
    if (state.direccion == null || state.totalPrendas == 0 || state.metodoPago == null) {
      state = state.copyWith(error: 'Faltan datos del pedido');
      return null;
    }
    try {
      final pedido = await ApiService.crearPedido(
        direccionId: state.direccion!.id,
        prendas: state.prendasPayload,
        metodoPago: state.metodoPago == MetodoPago.paypal ? 'PAYPAL' : 'EFECTIVO',
        fechaRecoleccion: state.fechaRecoleccion,
        franjaRecoleccion: state.franjaRecoleccion,
        notasCliente: state.notas,
        puntosACanjear: state.puntosACanjear > 0 ? state.puntosACanjear : null,
      );
      reset();
      return pedido;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }
}

final nuevoPedidoProvider = NotifierProvider<NuevoPedidoNotifier, NuevoPedidoState>(
  NuevoPedidoNotifier.new,
);

// ─── Pedido activo ────────────────────────────────────────────
final pedidoActivoProvider = FutureProvider<PedidoModel?>((ref) async {
  try {
    final pedidos = await ApiService.getPedidos();
    return pedidos.where((p) => p.estaActivo).firstOrNull;
  } catch (_) {
    return null;
  }
});

// ─── Detalle de pedido ────────────────────────────────────────
final pedidoDetalleProvider = FutureProvider.family<PedidoModel, String>((ref, id) async {
  return ApiService.getPedido(id);
});

// ─── Historial ────────────────────────────────────────────────
final historialProvider = FutureProvider<List<PedidoModel>>((ref) async {
  return ApiService.getPedidos();
});
