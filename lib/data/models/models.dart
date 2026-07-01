// data/models/models.dart — Modelos de dominio con fromJson/toJson
import 'dart:convert';
import 'package:equatable/equatable.dart';

// ─── Enums ────────────────────────────────────────────────────
enum EstadoPedido {
  pendiente, confirmado, recolectado, enProceso,
  listo, enCamino, entregado, cancelado,
  retrasado,     // pasó el fin de la franja sin ser recolectado
  reprogramado;  // cliente cambió la fecha/franja

  static EstadoPedido fromString(String v) => switch (v.toUpperCase()) {
    'PENDIENTE'    => pendiente,
    'CONFIRMADO'   => confirmado,
    'RECOLECTADO'  => recolectado,
    'EN_PROCESO'   => enProceso,
    'LISTO'        => listo,
    'EN_CAMINO'    => enCamino,
    'ENTREGADO'    => entregado,
    'RETRASADO'    => retrasado,
    'REPROGRAMADO' => reprogramado,
    _              => cancelado,
  };

  String get apiValue => switch (this) {
    pendiente    => 'PENDIENTE',
    confirmado   => 'CONFIRMADO',
    recolectado  => 'RECOLECTADO',
    enProceso    => 'EN_PROCESO',
    listo        => 'LISTO',
    enCamino     => 'EN_CAMINO',
    entregado    => 'ENTREGADO',
    cancelado    => 'CANCELADO',
    retrasado    => 'RETRASADO',
    reprogramado => 'REPROGRAMADO',
  };

  String get label => switch (this) {
    pendiente    => 'Pendiente',
    confirmado   => 'Confirmado',
    recolectado  => 'Recolectado',
    enProceso    => 'En lavado',
    listo        => 'Listo',
    enCamino     => 'En camino',
    entregado    => 'Entregado',
    cancelado    => 'Cancelado',
    retrasado    => 'Retrasado',
    reprogramado => 'Reprogramado',
  };

  // Índice para el timeline (0-6; fuera del flujo normal = -1)
  int get step => switch (this) {
    pendiente    => 0,
    confirmado   => 1,
    recolectado  => 2,
    enProceso    => 3,
    listo        => 4,
    enCamino     => 5,
    entregado    => 6,
    cancelado    => -1,
    retrasado    => 0,  // sigue en la fase de recolección, muestra alerta
    reprogramado => 0,  // vuelve al inicio del flujo con nueva fecha
  };
}

enum MetodoPago { paypal, efectivo }
enum EstadoPago { pendiente, completado, fallido, reembolsado }
enum TipoMembresia { basico, premium, empresarial }

// EstadoRepartidor — necesario para el portal repartidor
enum EstadoRepartidor {
  disponible, ocupado, inactivo;

  static EstadoRepartidor fromString(String v) => switch (v.toUpperCase()) {
    'DISPONIBLE' => disponible,
    'OCUPADO'    => ocupado,
    _            => inactivo,
  };

  String get apiValue => switch (this) {
    disponible => 'DISPONIBLE',
    ocupado    => 'OCUPADO',
    inactivo   => 'INACTIVO',
  };
}

// ─── Usuario ──────────────────────────────────────────────────
class UsuarioModel extends Equatable {
  final String id;
  final String nombre;
  final String apellido;
  final String email;
  final String? telefono;
  final String rol;
  final bool activo;
  final String? fotoPerfil;

  const UsuarioModel({
    required this.id, required this.nombre, required this.apellido,
    required this.email, this.telefono, required this.rol,
    this.activo = true, this.fotoPerfil,
  });

  String get nombreCompleto => '$nombre $apellido';

  factory UsuarioModel.fromJson(Map<String, dynamic> j) => UsuarioModel(
    id: j['id'], nombre: j['nombre'], apellido: j['apellido'],
    email: j['email'], telefono: j['telefono'], rol: j['rol'],
    activo: j['activo'] ?? true, fotoPerfil: j['fotoPerfil'],
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'nombre': nombre, 'apellido': apellido,
    'email': email, 'telefono': telefono, 'rol': rol,
    'activo': activo, 'fotoPerfil': fotoPerfil,
  };

  UsuarioModel copyWith({String? nombre, String? apellido, String? telefono, String? fotoPerfil}) =>
      UsuarioModel(id: id, nombre: nombre ?? this.nombre, apellido: apellido ?? this.apellido,
        email: email, telefono: telefono ?? this.telefono, rol: rol,
        activo: activo, fotoPerfil: fotoPerfil ?? this.fotoPerfil);

  @override
  List<Object?> get props => [id, email];
}

// ─── Dirección ────────────────────────────────────────────────
class DireccionModel extends Equatable {
  final String id;
  final String calle;
  final String numero;
  final String colonia;
  final String ciudad;
  final String estado;
  final String codigoPostal;
  final String? referencia;
  final bool esPrincipal;
  final double? latitud;
  final double? longitud;

  const DireccionModel({
    required this.id, required this.calle, required this.numero,
    required this.colonia, required this.ciudad, required this.estado,
    required this.codigoPostal, this.referencia,
    this.esPrincipal = false, this.latitud, this.longitud,
  });

  String get direccionCorta => '$calle $numero, $colonia';
  String get direccionCompleta => '$calle $numero, $colonia, $ciudad, $estado Código postal $codigoPostal';

  factory DireccionModel.fromJson(Map<String, dynamic> j) => DireccionModel(
    id: j['id'], calle: j['calle'], numero: j['numero'],
    colonia: j['colonia'], ciudad: j['ciudad'], estado: j['estado'],
    codigoPostal: j['codigoPostal'], referencia: j['referencia'],
    esPrincipal: j['esPrincipal'] ?? false,
    latitud: (j['latitud'] as num?)?.toDouble(),
    longitud: (j['longitud'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'calle': calle, 'numero': numero, 'colonia': colonia,
    'ciudad': ciudad, 'estado': estado, 'codigoPostal': codigoPostal,
    'referencia': referencia, 'esPrincipal': esPrincipal,
    'latitud': latitud, 'longitud': longitud,
  };

  @override
  List<Object?> get props => [id];
}

// ─── Prenda ───────────────────────────────────────────────────
class PrendaModel extends Equatable {
  final String? id;
  final String tipo;
  final int cantidad;
  final String? descripcion;
  final double precio;

  const PrendaModel({
    this.id, required this.tipo, required this.cantidad,
    this.descripcion, this.precio = 0,
  });

  double get subtotal => precio * cantidad;

  factory PrendaModel.fromJson(Map<String, dynamic> j) => PrendaModel(
    id: j['id'] as String?,
    tipo: j['tipo'] as String? ?? 'Desconocido',
    cantidad: (j['cantidad'] as num?)?.toInt() ?? 1,
    descripcion: j['descripcion'] as String?,
    precio: (j['precio'] as num?)?.toDouble() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'tipo': tipo, 'cantidad': cantidad, 'descripcion': descripcion,
  };

  @override
  List<Object?> get props => [id ?? tipo];
}

// ─── Catálogo de prenda ───────────────────────────────────────
class CatalogoPrendaModel extends Equatable {
  final String id;
  final String nombre;
  final String? descripcion;
  final double precioUnitario;
  final double precioExtra;
  final bool activo;

  const CatalogoPrendaModel({
    required this.id, required this.nombre, this.descripcion,
    required this.precioUnitario, this.precioExtra = 0, this.activo = true,
  });

  factory CatalogoPrendaModel.fromJson(Map<String, dynamic> j) => CatalogoPrendaModel(
    id: j['id'], nombre: j['nombre'], descripcion: j['descripcion'],
    precioUnitario: (j['precioUnitario'] as num).toDouble(),
    precioExtra: (j['precioExtra'] as num? ?? 0).toDouble(),
    activo: j['activo'] ?? true,
  );

  @override
  List<Object?> get props => [id];
}

// ─── Pago ─────────────────────────────────────────────────────
// Algunos endpoints devuelven solo { metodoPago, monto, estado } sin id/pedidoId/createdAt
class PagoModel extends Equatable {
  final String? id;
  final String? pedidoId;
  final double monto;
  final MetodoPago metodoPago;
  final EstadoPago estado;
  final String? paypalOrderId;
  final String? paypalCaptureId;
  final DateTime? createdAt;

  const PagoModel({
    this.id, this.pedidoId, required this.monto,
    required this.metodoPago, required this.estado,
    this.paypalOrderId, this.paypalCaptureId, this.createdAt,
  });

  factory PagoModel.fromJson(Map<String, dynamic> j) => PagoModel(
    id: j['id'] as String?,
    pedidoId: j['pedidoId'] as String?,
    monto: (j['monto'] as num?)?.toDouble() ?? 0,
    metodoPago: (j['metodoPago'] as String?) == 'PAYPAL' ? MetodoPago.paypal : MetodoPago.efectivo,
    estado: switch ((j['estado'] as String?)?.toUpperCase()) {
      'COMPLETADO'  => EstadoPago.completado,
      'FALLIDO'     => EstadoPago.fallido,
      'REEMBOLSADO' => EstadoPago.reembolsado,
      _             => EstadoPago.pendiente,
    },
    paypalOrderId: j['paypalOrderId'] as String?,
    paypalCaptureId: j['paypalCaptureId'] as String?,
    createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt'] as String) : null,
  );

  @override
  List<Object?> get props => [id];
}

// ─── Historial de pedido ──────────────────────────────────────
class HistorialPedidoModel extends Equatable {
  final String id;
  final EstadoPedido estado;
  final String? nota;
  final DateTime createdAt;

  const HistorialPedidoModel({
    required this.id, required this.estado, this.nota, required this.createdAt,
  });

  factory HistorialPedidoModel.fromJson(Map<String, dynamic> j) => HistorialPedidoModel(
    id: j['id'] as String? ?? '',
    estado: EstadoPedido.fromString(j['estado'] as String? ?? 'CANCELADO'),
    nota: j['nota'] as String?,
    createdAt: j['createdAt'] != null ? DateTime.parse(j['createdAt']) : DateTime.now(),
  );

  @override
  List<Object?> get props => [id];
}

// ─── Info básica del cliente en un pedido ────────────────────
class ClienteInfoModel extends Equatable {
  final String id;
  final String nombre;
  final String apellido;
  final String? telefono;
  final String? email;

  const ClienteInfoModel({
    required this.id, required this.nombre, required this.apellido,
    this.telefono, this.email,
  });

  String get nombreCompleto => '$nombre $apellido';

  factory ClienteInfoModel.fromJson(Map<String, dynamic> j) => ClienteInfoModel(
    id: j['id'] ?? '',
    nombre: j['nombre'] ?? '',
    apellido: j['apellido'] ?? '',
    telefono: j['telefono'],
    email: j['email'],
  );

  @override
  List<Object?> get props => [id];
}

// ─── Pedido ───────────────────────────────────────────────────
class PedidoModel extends Equatable {
  final String id;
  final EstadoPedido estado;
  final int totalPrendas;
  final bool tienePrendasExtra;
  final DateTime? fechaRecoleccion;
  final DateTime? fechaEntregaEstimada;
  final DateTime? fechaEntregaReal;
  final String? notasCliente;
  final String? notasInternas;   // JSON interno — incluye fotoEntrega
  final DateTime createdAt;
  final List<PrendaModel> prendas;
  final DireccionModel? direccion;
  final PagoModel? pago;
  final List<HistorialPedidoModel> historial;
  final RepartidorInfoModel? repartidorRecoleccion;
  final RepartidorInfoModel? repartidorEntrega;
  final ClienteInfoModel? cliente;
  final bool? calificacion;
  final String? repartidorRecoleccionId;

  const PedidoModel({
    required this.id, required this.estado, required this.totalPrendas,
    this.tienePrendasExtra = false, this.fechaRecoleccion,
    this.fechaEntregaEstimada, this.fechaEntregaReal,
    this.notasCliente, this.notasInternas,
    required this.createdAt, this.prendas = const [],
    this.direccion, this.pago, this.historial = const [],
    this.repartidorRecoleccion, this.repartidorEntrega,
    this.cliente, this.calificacion,
    this.repartidorRecoleccionId,
  });

  double get montoTotal => prendas.fold(0, (acc, p) => acc + p.subtotal);

  bool get estaActivo => ![EstadoPedido.entregado, EstadoPedido.cancelado].contains(estado);

  /// URL de la foto de entrega (guardada en notasInternas como JSON blob)
  String? get fotoEntrega {
    if (notasInternas == null || notasInternas!.isEmpty) return null;
    try {
      final m = jsonDecode(notasInternas!) as Map<String, dynamic>;
      return m['fotoEntrega'] as String?;
    } catch (_) { return null; }
  }

  factory PedidoModel.fromJson(Map<String, dynamic> j) => PedidoModel(
    id: j['id'] ?? '',
    estado: EstadoPedido.fromString(j['estado'] ?? 'CANCELADO'),
    totalPrendas: (j['totalPrendas'] as num?)?.toInt() ?? 0,
    tienePrendasExtra: j['tienePrendasExtra'] ?? false,
    fechaRecoleccion: j['fechaRecoleccion'] != null ? DateTime.tryParse(j['fechaRecoleccion']) : null,
    fechaEntregaEstimada: j['fechaEntregaEstimada'] != null ? DateTime.tryParse(j['fechaEntregaEstimada']) : null,
    fechaEntregaReal: j['fechaEntregaReal'] != null ? DateTime.tryParse(j['fechaEntregaReal']) : null,
    notasCliente: j['notasCliente'],
    notasInternas: j['notasInternas'],
    repartidorRecoleccionId: j['repartidorRecoleccionId'],
    createdAt: j['createdAt'] != null ? DateTime.parse(j['createdAt']) : DateTime.now(),
    prendas: (j['prendas'] as List? ?? []).map((e) {
      try {
        return PrendaModel.fromJson(e);
      } catch (_) {
        return const PrendaModel(tipo: 'Desconocido', cantidad: 1);
      }
    }).toList(),
    direccion: j['direccion'] != null ? DireccionModel.fromJson(j['direccion']) : null,
    pago: j['pago'] != null ? PagoModel.fromJson(j['pago']) : null,
    historial: (j['historial'] as List? ?? []).map((e) {
      try {
        return HistorialPedidoModel.fromJson(e);
      } catch (_) {
        return null;
      }
    }).whereType<HistorialPedidoModel>().toList(),
    repartidorRecoleccion: j['repartidorRecoleccion'] != null ? RepartidorInfoModel.fromJson(j['repartidorRecoleccion']) : null,
    repartidorEntrega: j['repartidorEntrega'] != null ? RepartidorInfoModel.fromJson(j['repartidorEntrega']) : null,
    cliente: j['cliente'] != null ? ClienteInfoModel.fromJson(j['cliente'] as Map<String, dynamic>) : null,
    calificacion: (j['calificacion'] as bool?) ?? false,
  );

  @override
  List<Object?> get props => [id, estado];
}

// ─── Info básica del repartidor en un pedido ──────────────────
class RepartidorInfoModel extends Equatable {
  final String id;
  final String nombreCompleto;
  final String? telefono;
  final double? latitudActual;
  final double? longitudActual;
  final double calificacion;

  const RepartidorInfoModel({
    required this.id, required this.nombreCompleto, this.telefono,
    this.latitudActual, this.longitudActual, this.calificacion = 0,
  });

  factory RepartidorInfoModel.fromJson(Map<String, dynamic> j) {
    final usuario = j['usuario'] as Map<String, dynamic>? ?? {};
    return RepartidorInfoModel(
      id: j['id'] ?? '',
      nombreCompleto: '${usuario['nombre'] ?? ''} ${usuario['apellido'] ?? ''}'.trim(),
      telefono: usuario['telefono'],
      latitudActual: (j['latitudActual'] as num?)?.toDouble(),
      longitudActual: (j['longitudActual'] as num?)?.toDouble(),
      calificacion: (j['calificacionPromedio'] as num? ?? 0).toDouble(),
    );
  }

  @override
  List<Object?> get props => [id];
}

// ─── Puntos ───────────────────────────────────────────────────
class PuntosModel extends Equatable {
  final int saldo;
  final int totalGanados;
  final int totalCanjeados;
  final List<MovimientoPuntosModel> movimientos;

  const PuntosModel({
    required this.saldo, required this.totalGanados,
    required this.totalCanjeados, this.movimientos = const [],
  });

  factory PuntosModel.fromJson(Map<String, dynamic> j) => PuntosModel(
    saldo: j['saldo'] ?? 0,
    totalGanados: j['totalGanados'] ?? 0,
    totalCanjeados: j['totalCanjeados'] ?? 0,
    movimientos: (j['movimientos'] as List? ?? [])
        .map((e) => MovimientoPuntosModel.fromJson(e))
        .toList(),
  );

  @override
  List<Object?> get props => [saldo];
}

class MovimientoPuntosModel extends Equatable {
  final String id;
  final int cantidad;
  final String concepto;
  final DateTime createdAt;

  const MovimientoPuntosModel({
    required this.id, required this.cantidad,
    required this.concepto, required this.createdAt,
  });

  bool get esGanado => cantidad > 0;

  factory MovimientoPuntosModel.fromJson(Map<String, dynamic> j) => MovimientoPuntosModel(
    id: j['id'], cantidad: j['cantidad'], concepto: j['concepto'],
    createdAt: DateTime.parse(j['createdAt']),
  );

  @override
  List<Object?> get props => [id];
}

// ─── Membresía ────────────────────────────────────────────────
class MembresiaModel extends Equatable {
  final String id;
  final TipoMembresia tipo;
  final String estado;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final double precio;
  final double descuento;
  final int pedidosGratis;

  const MembresiaModel({
    required this.id, required this.tipo, required this.estado,
    required this.fechaInicio, required this.fechaFin, required this.precio,
    this.descuento = 0, this.pedidosGratis = 0,
  });

  bool get activa => estado.toUpperCase() == 'ACTIVA' && fechaFin.isAfter(DateTime.now());

  String get tipoLabel => switch (tipo) {
    TipoMembresia.basico       => 'Básico',
    TipoMembresia.premium      => 'Premium',
    TipoMembresia.empresarial  => 'Empresarial',
  };

  factory MembresiaModel.fromJson(Map<String, dynamic> j) => MembresiaModel(
    id: j['id'] as String? ?? '',
    tipo: switch ((j['tipo'] as String?)?.toUpperCase()) {
      'PREMIUM'      => TipoMembresia.premium,
      'EMPRESARIAL'  => TipoMembresia.empresarial,
      _              => TipoMembresia.basico,
    },
    estado: (j['estado'] as String?) ?? 'INACTIVA',
    fechaInicio: j['fechaInicio'] != null ? DateTime.tryParse(j['fechaInicio']) ?? DateTime.now() : DateTime.now(),
    fechaFin: j['fechaFin'] != null ? DateTime.tryParse(j['fechaFin']) ?? DateTime.now().add(const Duration(days: 30)) : DateTime.now().add(const Duration(days: 30)),
    precio: (j['precio'] as num?)?.toDouble() ?? 0,
    descuento: (j['descuento'] as num? ?? 0).toDouble(),
    pedidosGratis: (j['pedidosGratis'] as num?)?.toInt() ?? 0,
  );

  @override
  List<Object?> get props => [id];
}
