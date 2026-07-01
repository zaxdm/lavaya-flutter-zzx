// lib/features/empleado/providers/nuevo_pedido_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

enum ModoCliente { presencial, registrado }
enum ModoDireccion { existente, nueva }
enum MetodoPago { efectivo, paypal }

class LineaPrenda {
  final CatalogoPrendaModel prenda;
  final int cantidad;
  LineaPrenda({required this.prenda, required this.cantidad});

  LineaPrenda copyWith({CatalogoPrendaModel? prenda, int? cantidad}) {
    return LineaPrenda(
      prenda: prenda ?? this.prenda,
      cantidad: cantidad ?? this.cantidad,
    );
  }
}

class DireccionForm {
  final String calle;
  final String numero;
  final String colonia;
  final String ciudad;
  final String estado;
  final String codigoPostal;

  DireccionForm({
    this.calle = '',
    this.numero = '',
    this.colonia = '',
    this.ciudad = '',
    this.estado = '',
    this.codigoPostal = '',
  });

  DireccionForm copyWith({
    String? calle,
    String? numero,
    String? colonia,
    String? ciudad,
    String? estado,
    String? codigoPostal,
  }) {
    return DireccionForm(
      calle: calle ?? this.calle,
      numero: numero ?? this.numero,
      colonia: colonia ?? this.colonia,
      ciudad: ciudad ?? this.ciudad,
      estado: estado ?? this.estado,
      codigoPostal: codigoPostal ?? this.codigoPostal,
    );
  }
}


class PedidoCreadoExito {
  final String id;
  final double montoTotal;
  final MetodoPago metodoPago;
  PedidoCreadoExito({required this.id, required this.montoTotal, required this.metodoPago});
}

class NuevoPedidoState {
  final int pasoActual;
  final ModoCliente modoCliente;
  final String nombrePresencial;
  final String apellidoPresencial;
  final String telefonoPresencial;
  final String busqueda;
  final List<Map<String, dynamic>> sugeridos;
  final bool buscando;
  final Map<String, dynamic>? clienteSel;
  final MembresiaModel? membresiaActiva;
  final List<DireccionModel> direccionesGuardadas;
  final bool requiereEntrega;
  final ModoDireccion modoDireccion;
  final String? direccionSelId;
  final DireccionForm nuevaDireccion;
  final List<CatalogoPrendaModel> catalogo;
  final bool loadingCatalogo;
  final List<LineaPrenda> lineas;
  final MetodoPago metodoPago;
  final String notasInternas;
  final bool guardando;
  final PedidoCreadoExito? pedidoCreado;

  NuevoPedidoState({
    this.pasoActual = 0,
    this.modoCliente = ModoCliente.presencial,
    this.nombrePresencial = '',
    this.apellidoPresencial = '',
    this.telefonoPresencial = '',
    this.busqueda = '',
    this.sugeridos = const [],
    this.buscando = false,
    this.clienteSel,
    this.membresiaActiva,
    this.direccionesGuardadas = const [],
    this.requiereEntrega = false,
    this.modoDireccion = ModoDireccion.existente,
    this.direccionSelId,
    DireccionForm? nuevaDireccion,
    this.catalogo = const [],
    this.loadingCatalogo = false,
    this.lineas = const [],
    this.metodoPago = MetodoPago.efectivo,
    this.notasInternas = '',
    this.guardando = false,
    this.pedidoCreado,
  }) : nuevaDireccion = nuevaDireccion ?? DireccionForm();

  NuevoPedidoState copyWith({
    int? pasoActual,
    ModoCliente? modoCliente,
    String? nombrePresencial,
    String? apellidoPresencial,
    String? telefonoPresencial,
    String? busqueda,
    List<Map<String, dynamic>>? sugeridos,
    bool? buscando,
    Map<String, dynamic>? clienteSel,
    MembresiaModel? membresiaActiva,
    bool clearMembresia = false,
    List<DireccionModel>? direccionesGuardadas,
    bool? requiereEntrega,
    ModoDireccion? modoDireccion,
    String? direccionSelId,
    DireccionForm? nuevaDireccion,
    List<CatalogoPrendaModel>? catalogo,
    bool? loadingCatalogo,
    List<LineaPrenda>? lineas,
    MetodoPago? metodoPago,
    String? notasInternas,
    bool? guardando,
    PedidoCreadoExito? pedidoCreado,
    bool clearPedidoCreado = false,
  }) {
    return NuevoPedidoState(
      pasoActual: pasoActual ?? this.pasoActual,
      modoCliente: modoCliente ?? this.modoCliente,
      nombrePresencial: nombrePresencial ?? this.nombrePresencial,
      apellidoPresencial: apellidoPresencial ?? this.apellidoPresencial,
      telefonoPresencial: telefonoPresencial ?? this.telefonoPresencial,
      busqueda: busqueda ?? this.busqueda,
      sugeridos: sugeridos ?? this.sugeridos,
      buscando: buscando ?? this.buscando,
      clienteSel: clienteSel ?? this.clienteSel,
      membresiaActiva: clearMembresia ? null : (membresiaActiva ?? this.membresiaActiva),
      direccionesGuardadas: direccionesGuardadas ?? this.direccionesGuardadas,
      requiereEntrega: requiereEntrega ?? this.requiereEntrega,
      modoDireccion: modoDireccion ?? this.modoDireccion,
      direccionSelId: direccionSelId ?? this.direccionSelId,
      nuevaDireccion: nuevaDireccion ?? this.nuevaDireccion,
      catalogo: catalogo ?? this.catalogo,
      loadingCatalogo: loadingCatalogo ?? this.loadingCatalogo,
      lineas: lineas ?? this.lineas,
      metodoPago: metodoPago ?? this.metodoPago,
      notasInternas: notasInternas ?? this.notasInternas,
      guardando: guardando ?? this.guardando,
      pedidoCreado: clearPedidoCreado ? null : (pedidoCreado ?? this.pedidoCreado),
    );
  }
}

class NuevoPedidoNotifier extends StateNotifier<NuevoPedidoState> {
  NuevoPedidoNotifier() : super(NuevoPedidoState()) {
    _loadCatalogo();
  }

  Future<void> _loadCatalogo() async {
    state = state.copyWith(loadingCatalogo: true);
    try {
      final cat = await ApiService.getCatalogoEmpleado(todos: false);
      state = state.copyWith(catalogo: cat, loadingCatalogo: false);
    } catch (e) {
      state = state.copyWith(loadingCatalogo: false);
    }
  }

  // --- Lógica de Negocio: Getters ---

  int get totalPrendas {
    return state.lineas.fold(0, (sum, item) => sum + item.cantidad);
  }

  bool get tienePrendasExtra {
    return totalPrendas > 10;
  }

  double get montoBruto {
    double total = 0;
    final extra = tienePrendasExtra;
    for (var l in state.lineas) {
      double precioU = l.prenda.precioUnitario.toDouble();
      if (extra) {
        precioU += l.prenda.precioExtra.toDouble();
      }
      total += precioU * l.cantidad;
    }
    return total;
  }

  double get descuento {
    if (state.membresiaActiva != null && state.membresiaActiva!.estado == 'ACTIVA') {
      return state.membresiaActiva!.descuento.toDouble();
    }
    return 0;
  }

  double get montoTotal {
    final bruto = montoBruto;
    final desc = descuento;
    return bruto * (1 - desc / 100);
  }

  // --- Actions: Stepper ---
  void setPaso(int paso) {
    state = state.copyWith(pasoActual: paso);
  }

  String? validarAntesDeAvanzarAlPaso(int fromStep, bool hasEntregaStep) {
    if (fromStep == 0) {
      if (state.modoCliente == ModoCliente.presencial && state.nombrePresencial.trim().isEmpty) {
        return "Ingresa el nombre del cliente";
      }
      if (state.modoCliente == ModoCliente.registrado && state.clienteSel == null) {
        return "Selecciona un cliente registrado";
      }
    } else if (fromStep == 1 && hasEntregaStep) {
      if (state.modoDireccion == ModoDireccion.existente && state.direccionSelId == null) {
        return "Selecciona una dirección de la lista";
      }
      if (state.modoDireccion == ModoDireccion.nueva || state.modoCliente == ModoCliente.presencial) {
        if (state.nuevaDireccion.calle.trim().isEmpty || 
            state.nuevaDireccion.numero.trim().isEmpty ||
            state.nuevaDireccion.colonia.trim().isEmpty ||
            state.nuevaDireccion.ciudad.trim().isEmpty) {
          return "Completa los campos obligatorios de la dirección";
        }
      }
    } else if ((hasEntregaStep && fromStep == 2) || (!hasEntregaStep && fromStep == 1)) {
      if (state.lineas.isEmpty) return "Agrega al menos una prenda";
    }
    return null;
  }

  // --- Actions: Cliente ---
  void setModoCliente(ModoCliente modo) {
    state = state.copyWith(modoCliente: modo);
  }
  void setPresencialData({String? nombre, String? apellido, String? telefono}) {
    state = state.copyWith(
      nombrePresencial: nombre,
      apellidoPresencial: apellido,
      telefonoPresencial: telefono,
    );
  }
  
  Future<void> buscarClientes(String query) async {
    state = state.copyWith(busqueda: query, buscando: true);
    if (query.trim().isEmpty) {
      state = state.copyWith(sugeridos: [], buscando: false);
      return;
    }
    try {
      final res = await ApiService.buscarClientes(query);
      state = state.copyWith(sugeridos: res, buscando: false);
    } catch (_) {
      state = state.copyWith(buscando: false);
    }
  }

  Future<void> seleccionarCliente(Map<String, dynamic> cliente) async {
    state = state.copyWith(clienteSel: cliente, sugeridos: [], busqueda: '${cliente['nombre']} ${cliente['apellido']}');
    try {
      final id = cliente['id'];
      final results = await Future.wait([
        ApiService.getDireccionesCliente(id),
        ApiService.getMembresiasCliente(id),
      ]);
      final dirs = results[0] as List<DireccionModel>;
      final mems = results[1] as List<MembresiaModel>;
      
      MembresiaModel? memActiva;
      try {
        memActiva = mems.firstWhere((m) => m.estado == 'ACTIVA');
      } catch (_) {}

      state = state.copyWith(
        direccionesGuardadas: dirs,
        membresiaActiva: memActiva,
        direccionSelId: dirs.isNotEmpty ? dirs.first.id : null,
      );
    } catch (_) {}
  }

  void limpiarClienteSeleccionado() {
    state = state.copyWith(clienteSel: null, busqueda: '', direccionesGuardadas: [], clearMembresia: true);
  }

  // --- Actions: Entrega ---
  void setRequiereEntrega(bool req) {
    state = state.copyWith(requiereEntrega: req);
  }
  void setModoDireccion(ModoDireccion modo) {
    state = state.copyWith(modoDireccion: modo);
  }
  void setDireccionSelId(String id) {
    state = state.copyWith(direccionSelId: id);
  }
  void updateNuevaDireccion({String? calle, String? numero, String? colonia, String? ciudad, String? estadoStr, String? cp}) {
    state = state.copyWith(
      nuevaDireccion: state.nuevaDireccion.copyWith(
        calle: calle,
        numero: numero,
        colonia: colonia,
        ciudad: ciudad,
        estado: estadoStr,
        codigoPostal: cp,
      ),
    );
  }

  // --- Actions: Prendas ---
  void agregarPrenda(CatalogoPrendaModel prenda) {
    final idx = state.lineas.indexWhere((l) => l.prenda.id == prenda.id);
    if (idx >= 0) {
      final newList = List<LineaPrenda>.from(state.lineas);
      newList[idx] = newList[idx].copyWith(cantidad: newList[idx].cantidad + 1);
      state = state.copyWith(lineas: newList);
    } else {
      state = state.copyWith(lineas: [...state.lineas, LineaPrenda(prenda: prenda, cantidad: 1)]);
    }
  }

  void cambiarCantidadPrenda(int index, int delta) {
    final newList = List<LineaPrenda>.from(state.lineas);
    final cant = newList[index].cantidad + delta;
    if (cant <= 0) {
      newList.removeAt(index);
    } else {
      newList[index] = newList[index].copyWith(cantidad: cant);
    }
    state = state.copyWith(lineas: newList);
  }

  void removerPrenda(int index) {
    final newList = List<LineaPrenda>.from(state.lineas);
    newList.removeAt(index);
    state = state.copyWith(lineas: newList);
  }

  // --- Actions: Pago ---
  void setMetodoPago(MetodoPago pago) {
    state = state.copyWith(metodoPago: pago);
  }
  void setNotasInternas(String notas) {
    state = state.copyWith(notasInternas: notas);
  }

  // --- Registrar ---
  void reset() {
    state = NuevoPedidoState(catalogo: state.catalogo);
  }

  Future<String?> registrarPedido() async {
    // --- Validaciones de Seguridad Adicionales ---
    if (state.modoCliente == ModoCliente.registrado && state.clienteSel == null) {
      return "Error: Cliente registrado no seleccionado.";
    }
    if (state.requiereEntrega) {
      if (state.modoCliente == ModoCliente.registrado && state.modoDireccion == ModoDireccion.existente) {
        if (state.direccionSelId == null) return "Error: Dirección de entrega no seleccionada.";
      } else {
        if (state.nuevaDireccion.calle.trim().isEmpty || state.nuevaDireccion.ciudad.trim().isEmpty) {
          return "Error: Faltan datos obligatorios en la dirección nueva.";
        }
      }
    }
    if (state.lineas.isEmpty) {
      return "Error: No hay prendas en el pedido.";
    }

    state = state.copyWith(guardando: true);
    try {
      final prendas = state.lineas.map((l) => {'tipo': l.prenda.nombre, 'cantidad': l.cantidad}).toList();
      
      final payload = <String, dynamic>{
        'prendas': prendas,
        'metodoPago': state.metodoPago == MetodoPago.efectivo ? 'EFECTIVO' : 'PAYPAL',
      };
      if (state.notasInternas.trim().isNotEmpty) {
        payload['notasInternas'] = state.notasInternas.trim();
      }

      if (state.modoCliente == ModoCliente.presencial) {
        payload['clienteNombre'] = state.nombrePresencial.trim();
        if (state.apellidoPresencial.trim().isNotEmpty) payload['clienteApellido'] = state.apellidoPresencial.trim();
        if (state.telefonoPresencial.trim().isNotEmpty) payload['clienteTelefono'] = state.telefonoPresencial.trim();
      } else {
        payload['clienteId'] = state.clienteSel!['id'];
      }

      if (state.requiereEntrega) {
        if (state.modoCliente == ModoCliente.registrado && state.modoDireccion == ModoDireccion.existente) {
          payload['direccionEntregaId'] = state.direccionSelId;
        } else {
          payload['direccionNueva'] = {
            'calle': state.nuevaDireccion.calle.trim(),
            'numero': state.nuevaDireccion.numero.trim(),
            'colonia': state.nuevaDireccion.colonia.trim(),
            'ciudad': state.nuevaDireccion.ciudad.trim(),
            if (state.nuevaDireccion.estado.trim().isNotEmpty) 'estado': state.nuevaDireccion.estado.trim(),
            if (state.nuevaDireccion.codigoPostal.trim().isNotEmpty) 'codigoPostal': state.nuevaDireccion.codigoPostal.trim(),
          };
        }
      }

      final res = await ApiService.crearPedidoPresencial(payload);
      
      state = state.copyWith(
        guardando: false,
        pedidoCreado: PedidoCreadoExito(
          id: res['pedido']?['id'] ?? res['id'],
          montoTotal: montoTotal,
          metodoPago: state.metodoPago,
        ),
      );
      return null;
    } catch (e) {
      state = state.copyWith(guardando: false);
      return e.toString();
    }
  }
}

final nuevoPedidoProvider = StateNotifierProvider.autoDispose<NuevoPedidoNotifier, NuevoPedidoState>((ref) {
  return NuevoPedidoNotifier();
});
