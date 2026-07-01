// features/repartidor/providers/repartidor_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

// ─── Estado del repartidor ────────────────────────────────────
class RepartidorState {
  final List<PedidoModel> pedidosDisponibles;
  /// Pedidos activos (sin terminales): se usa para bloquear "aceptar otro pedido"
  final List<PedidoModel> misPedidos;
  /// Todos los pedidos (activos + entregados + cancelados): se usa en la pantalla de historial
  final List<PedidoModel> todosLosPedidos;
  final bool cargando;
  final bool cargandoHistorial;
  final bool actualizandoUbicacion;
  final String? error;
  final EstadoRepartidor estadoActual;

  const RepartidorState({
    this.pedidosDisponibles  = const [],
    this.misPedidos          = const [],
    this.todosLosPedidos     = const [],
    this.cargando            = false,
    this.cargandoHistorial   = false,
    this.actualizandoUbicacion = false,
    this.error,
    this.estadoActual        = EstadoRepartidor.disponible,
  });

  RepartidorState copyWith({
    List<PedidoModel>? pedidosDisponibles,
    List<PedidoModel>? misPedidos,
    List<PedidoModel>? todosLosPedidos,
    bool? cargando,
    bool? cargandoHistorial,
    bool? actualizandoUbicacion,
    String? error,
    EstadoRepartidor? estadoActual,
  }) => RepartidorState(
    pedidosDisponibles:  pedidosDisponibles  ?? this.pedidosDisponibles,
    misPedidos:          misPedidos          ?? this.misPedidos,
    todosLosPedidos:     todosLosPedidos     ?? this.todosLosPedidos,
    cargando:            cargando            ?? this.cargando,
    cargandoHistorial:   cargandoHistorial   ?? this.cargandoHistorial,
    actualizandoUbicacion: actualizandoUbicacion ?? this.actualizandoUbicacion,
    error:               error,
    estadoActual:        estadoActual        ?? this.estadoActual,
  );
}

class RepartidorNotifier extends Notifier<RepartidorState> {
  @override
  RepartidorState build() {
    // Usar el último estado conocido (persistido) como valor inicial
    // para evitar el flash de "disponible" antes de que llegue la respuesta.
    final estadoPersistido = EstadoRepartidor.fromString(
      PreferencesService.repartidorEstado,
    );
    return RepartidorState(estadoActual: estadoPersistido);
  }

  /// Carga completa — solo se usa al iniciar sesión, al reanudar la app
  /// o tras acciones que afectan múltiples secciones.
  Future<void> cargar() async {
    state = state.copyWith(cargando: true, error: null);

    final dashboardFuture    = ApiService.getDashboardRepartidor().catchError((_) => <String, dynamic>{});
    final disponiblesFuture  = ApiService.getPedidosDisponibles().catchError((_) => <PedidoModel>[]);
    final misPedidosFuture   = ApiService.getMisPedidos().catchError((_) => <PedidoModel>[]);
    final todosFuture        = ApiService.getMisPedidosTodos().catchError((_) => <PedidoModel>[]);

    String? errorMsg;

    try {
      final dashboard      = await dashboardFuture;
      final todos          = await disponiblesFuture;
      final misPedidosRaw  = await misPedidosFuture;
      final todosLosPedidos = await todosFuture;

      // Filtrar localmente pedidos terminales por doble protección
      final misPedidos = misPedidosRaw.where((p) =>
        p.estado != EstadoPedido.entregado &&
        p.estado != EstadoPedido.cancelado
      ).toList();

      final estadoStr = (dashboard['repartidor'] as Map<String, dynamic>?)?['estado'] as String?
          ?? state.estadoActual.apiValue;
      final estadoReal = EstadoRepartidor.fromString(estadoStr);

      await PreferencesService.setRepartidorEstado(estadoReal.apiValue);

      // Filtrar: no mostrar pedidos cuya fecha de recolección aún no ha llegado
      final ahora = DateTime.now();
      final disponibles = todos.where((p) {
        if (p.fechaRecoleccion == null) return true;
        return p.fechaRecoleccion!.isBefore(ahora.add(const Duration(minutes: 30)));
      }).toList();

      state = state.copyWith(
        cargando: false,
        pedidosDisponibles: disponibles,
        misPedidos: misPedidos,
        todosLosPedidos: todosLosPedidos,
        estadoActual: estadoReal,
      );
    } catch (e) {
      errorMsg = e.toString();
    }

    if (errorMsg != null) {
      state = state.copyWith(cargando: false, error: errorMsg);
    }
  }

  /// Solo recarga los pedidos disponibles (tab Dashboard — lista de nuevos pedidos).
  /// Excluye pedidos cuya fechaRecoleccion aún no ha llegado: el repartidor
  /// no debe ver ni aceptar un pedido antes de que sea hora de recogerlo.
  Future<void> cargarDisponibles() async {
    try {
      final todos = await ApiService.getPedidosDisponibles();
      final ahora = DateTime.now();
      final disponibles = todos.where((p) {
        // Sin fecha pactada → disponible de inmediato
        if (p.fechaRecoleccion == null) return true;
        // Con fecha pactada → solo mostrar cuando falte ≤ 30 min para la hora acordada
        return p.fechaRecoleccion!.isBefore(ahora.add(const Duration(minutes: 30)));
      }).toList();
      state = state.copyWith(pedidosDisponibles: disponibles);
    } catch (_) {}
  }

  /// Solo recarga mis pedidos activos (tab Pedidos — pedidos asignados al repartidor).
  /// También refresca el historial completo para que el tab "Entregado" esté actualizado.
  Future<void> cargarMisPedidos() async {
    try {
      final results = await Future.wait([
        ApiService.getMisPedidos(),
        ApiService.getMisPedidosTodos(),
      ]);
      final todos     = results[0];
      final historial = results[1];
      // Filtrar localmente también por si acaso llegan pedidos terminales
      final activos = todos.where((p) =>
        p.estado != EstadoPedido.entregado &&
        p.estado != EstadoPedido.cancelado
      ).toList();
      state = state.copyWith(misPedidos: activos, todosLosPedidos: historial);
    } catch (_) {}
  }

  /// Solo recarga el estado del repartidor (activo/inactivo) desde el backend.
  Future<void> cargarEstado() async {
    try {
      final dashboard = await ApiService.getDashboardRepartidor();
      final estadoStr = (dashboard['repartidor'] as Map<String, dynamic>?)?['estado'] as String?
          ?? state.estadoActual.apiValue;
      final estadoReal = EstadoRepartidor.fromString(estadoStr);
      await PreferencesService.setRepartidorEstado(estadoReal.apiValue);
      state = state.copyWith(estadoActual: estadoReal);
    } catch (_) {}
  }

  Future<bool> aceptarPedido(String pedidoId) async {
    // Sincronizar estado y pedidos activos desde el servidor antes de validar,
    // para evitar bloqueos por datos cacheados en disco.
    await Future.wait([cargarEstado(), cargarMisPedidos()]);

    // Un repartidor solo puede tener UN pedido activo a la vez.
    if (state.estadoActual == EstadoRepartidor.ocupado || state.misPedidos.isNotEmpty) {
      state = state.copyWith(
        error: 'Ya tienes un pedido activo. Completa tu entrega actual antes de aceptar otro.',
      );
      return false;
    }
    try {
      await ApiService.aceptarPedido(pedidoId);
      // Aceptar mueve un pedido de "disponibles" a "mis pedidos" — actualizar ambos
      await Future.wait([cargarDisponibles(), cargarMisPedidos(), cargarEstado()]);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> cambiarEstado(String pedidoId, String nuevoEstado, {String? nota, String? fotoUrl}) async {
    try {
      await ApiService.cambiarEstadoPedido(pedidoId, nuevoEstado, nota: nota, fotoUrl: fotoUrl);
      // Cambiar estado solo afecta mis pedidos
      await cargarMisPedidos();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> cancelarPedido(String pedidoId, String motivo) async {
    try {
      await ApiService.cancelarPedidoRepartidor(pedidoId, motivo);
      // Al cancelar, el repartidor queda DISPONIBLE — recargar todo
      await Future.wait([cargarMisPedidos(), cargarDisponibles(), cargarEstado()]);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<void> actualizarUbicacion(double lat, double lng) async {
    state = state.copyWith(actualizandoUbicacion: true);
    try {
      await ApiService.actualizarUbicacionRepartidor(lat, lng);
    } catch (_) {
      // Silencioso — la ubicación es best-effort
    } finally {
      state = state.copyWith(actualizandoUbicacion: false);
    }
  }

  Future<void> cambiarDisponibilidad(String nuevoEstado) async {
    try {
      await ApiService.cambiarDisponibilidadRepartidor(nuevoEstado);
      final estadoEnum = nuevoEstado == 'DISPONIBLE'
          ? EstadoRepartidor.disponible
          : EstadoRepartidor.inactivo;
      await PreferencesService.setRepartidorEstado(estadoEnum.apiValue);
      state = state.copyWith(estadoActual: estadoEnum);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final repartidorProvider = NotifierProvider<RepartidorNotifier, RepartidorState>(
  RepartidorNotifier.new,
);
