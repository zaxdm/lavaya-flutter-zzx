// data/services/api_service.dart — Capa de acceso a la API
import 'package:dio/dio.dart';
import '../models/models.dart';
import '../../core/network/dio_client.dart';

class ApiService {
  static final _dio = DioClient.instance;

  // ─── Auth ─────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _dio.post('/auth/login', data: {'email': email, 'password': password});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> loginGoogle(String idToken) async {
    final res = await _dio.post('/auth/login/google', data: {'idToken': idToken});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> requestPasswordReset(String email) async {
    final res = await _dio.post('/auth/password/reset-request', data: {'email': email});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> verifyResetCode(String email, String code) async {
    final res = await _dio.post('/auth/password/verify-code', data: {'email': email, 'codigo': code});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> resetPassword(String email, String code, String nuevaPassword) async {
    final res = await _dio.post('/auth/password/reset', data: {
      'email': email,
      'codigo': code,
      'nuevaPassword': nuevaPassword,
    });
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> register({
    required String nombre, required String apellido,
    required String email, required String password,
    String? telefono, bool emailPreVerificado = false,
  }) async {
    final res = await _dio.post('/auth/register', data: {
      'nombre': nombre, 'apellido': apellido,
      'email': email, 'password': password,
      'telefono': telefono, 'rol': 'CLIENTE',
      if (emailPreVerificado) 'emailPreVerificado': true,
    });
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> verificarEmail(String email, String codigo) async {
    final res = await _dio.post('/auth/verificar-email', data: {'email': email, 'codigo': codigo});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> reenviarCodigoVerificacion(String email) async {
    final res = await _dio.post('/auth/reenviar-codigo', data: {'email': email});
    return res.data as Map<String, dynamic>;
  }

  /// Envía un código al email ANTES de crear la cuenta (verificación pre-registro)
  static Future<Map<String, dynamic>> enviarCodigoPreRegistro(String email) async {
    final res = await _dio.post('/auth/enviar-codigo-verificacion', data: {'email': email});
    return res.data as Map<String, dynamic>;
  }

  /// Verifica el código pre-registro
  static Future<Map<String, dynamic>> verificarCodigoPrevio(String email, String codigo) async {
    final res = await _dio.post('/auth/verificar-codigo-previo', data: {'email': email, 'codigo': codigo});
    return res.data as Map<String, dynamic>;
  }

  static Future<UsuarioModel> getMe() async {
    final res = await _dio.get('/auth/me');
    return UsuarioModel.fromJson(res.data);
  }

  // ─── Cliente ──────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getPerfil() async {
    final res = await _dio.get('/clientes/perfil');
    return res.data as Map<String, dynamic>;
  }

  static Future<UsuarioModel> actualizarPerfil(Map<String, dynamic> data) async {
    final res = await _dio.patch('/clientes/perfil', data: data);
    return UsuarioModel.fromJson(res.data);
  }

  /// Puntos del repartidor (usa el mismo modelo Puntos del usuario)
  static Future<Map<String, dynamic>> getPuntosRepartidor(String usuarioId) async {
    final res = await _dio.get('/repartidores/puntos');
    return res.data as Map<String, dynamic>;
  }

  /// Sube una imagen de perfil a Cloudinary vía el backend.
  /// Devuelve la URL pública de la imagen.
  static Future<String> subirFotoPerfil(String rutaArchivo) async {
    final formData = FormData.fromMap({
      'imagen': await MultipartFile.fromFile(rutaArchivo, filename: 'perfil.jpg'),
    });
    final res = await _dio.post('/upload/foto-perfil', data: formData);
    return (res.data as Map<String, dynamic>)['url'] as String;
  }

  /// Sube la foto de confirmación de entrega de un pedido a Cloudinary.
  /// Devuelve la URL pública.
  static Future<String> subirFotoEntrega(String pedidoId, String rutaArchivo) async {
    final formData = FormData.fromMap({
      'imagen': await MultipartFile.fromFile(rutaArchivo, filename: 'entrega.jpg'),
    });
    final res = await _dio.post('/upload/foto-entrega/$pedidoId', data: formData);
    return (res.data as Map<String, dynamic>)['url'] as String;
  }

  /// Registra (o actualiza) el token FCM del repartidor en el backend
  static Future<void> registrarFcmToken(String token) async {
    await _dio.patch('/repartidores/fcm-token', data: {'token': token});
  }

  /// Cambia la contraseña del usuario autenticado
  static Future<Map<String, dynamic>> cambiarPassword(Map<String, dynamic> data) async {
    final res = await _dio.patch('/clientes/password', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<List<DireccionModel>> getDirecciones() async {
    final res = await _dio.get('/clientes/direcciones');
    return (res.data as List).map((e) => DireccionModel.fromJson(e)).toList();
  }

  static Future<DireccionModel> agregarDireccion(Map<String, dynamic> data) async {
    final res = await _dio.post('/clientes/direcciones', data: data);
    return DireccionModel.fromJson(res.data);
  }

  static Future<void> eliminarDireccion(String id) =>
      _dio.delete('/clientes/direcciones/$id');

  static Future<void> eliminarCuenta() =>
      _dio.delete('/clientes/cuenta');

  // ─── Pedidos ──────────────────────────────────────────────────
  static Future<List<PedidoModel>> getPedidos({String? estado, int page = 1}) async {
    final query = {
      'page': page.toString(), 'limit': '10',
      'estado': ?estado,
    };
    final res = await _dio.get('/clientes/pedidos', queryParameters: query);
    final data = res.data as Map<String, dynamic>;
    return (data['pedidos'] as List).map((e) => PedidoModel.fromJson(e)).toList();
  }

  static Future<PedidoModel> getPedido(String id) async {
    final res = await _dio.get('/pedidos/$id');
    return PedidoModel.fromJson(res.data);
  }

  static Future<PedidoModel> crearPedido({
    required String direccionId,
    required List<Map<String, dynamic>> prendas,
    required String metodoPago,
    DateTime? fechaRecoleccion,
    String? franjaRecoleccion,
    String? notasCliente,
    int? puntosACanjear,
  }) async {
    final res = await _dio.post('/pedidos', data: {
      'direccionId': direccionId,
      'prendas': prendas,
      'metodoPago': metodoPago,
      'fechaRecoleccion': fechaRecoleccion?.toIso8601String(),
      if (franjaRecoleccion != null) 'franjaRecoleccion': franjaRecoleccion,
      'notasCliente': notasCliente,
      if (puntosACanjear != null && puntosACanjear > 0)
        'puntosACanjear': puntosACanjear,
    });
    return PedidoModel.fromJson(res.data['pedido'] ?? res.data);
  }

  static Future<void> cancelarPedido(String id, {String? motivo}) =>
      _dio.patch('/pedidos/$id/cancelar', data: {'motivo': motivo});

  // ─── Catálogo ─────────────────────────────────────────────────
  // Clientes usan /clientes/catalogo, otros roles usan /admin/catalogo
  static Future<List<CatalogoPrendaModel>> getCatalogo({bool esCliente = true}) async {
    final endpoint = esCliente ? '/clientes/catalogo' : '/admin/catalogo';
    final res = await _dio.get(endpoint);
    return (res.data as List).map((e) => CatalogoPrendaModel.fromJson(e)).toList();
  }

  // ─── Pagos ────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> crearOrdenPaypal(String pedidoId) async {
    final res = await _dio.post('/pagos/paypal/crear-orden', data: {'pedidoId': pedidoId});
    return res.data as Map<String, dynamic>;
  }

  static Future<void> capturarPagoPaypal({
    required String pedidoId,
    required String paypalOrderId,
    required String paypalCaptureId,
  }) async {
    await _dio.post('/pagos/paypal/capturar', data: {
      'pedidoId': pedidoId,
      'paypalOrderId': paypalOrderId,
      'paypalCaptureId': paypalCaptureId,
    });
  }

  static Future<void> registrarPagoEfectivo(String pedidoId) async {
    await _dio.post('/pagos/efectivo/registrar', data: {'pedidoId': pedidoId});
  }

  // ─── Puntos ───────────────────────────────────────────────────
  static Future<PuntosModel> getPuntos() async {
    final res = await _dio.get('/clientes/puntos');
    return PuntosModel.fromJson(res.data);
  }

  static Future<void> canjearPuntos(int cantidad, String pedidoId) async {
    await _dio.post('/clientes/puntos/canjear', data: {
      'cantidad': cantidad, 'pedidoId': pedidoId,
    });
  }

  // ─── Membresías ────────────────────────────────────────────────
  static Future<List<MembresiaModel>> getMembresias() async {
    final res = await _dio.get('/clientes/membresias');
    return (res.data as List).map((e) => MembresiaModel.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> crearOrdenPaypalMembresia(String tipo) async {
    final res = await _dio.post('/clientes/membresias/paypal/crear-orden', data: {
      'tipo': tipo,
    });
    return res.data as Map<String, dynamic>;
  }

  static Future<MembresiaModel> capturarPagoPaypalMembresia({
    required String tipo,
    required String paypalOrderId,
    required String paypalCaptureId,
  }) async {
    final res = await _dio.post('/clientes/membresias/paypal/capturar', data: {
      'tipo': tipo,
      'paypalOrderId': paypalOrderId,
      'paypalCaptureId': paypalCaptureId,
    });
    return MembresiaModel.fromJson(res.data);
  }

  // ─── Calificar ────────────────────────────────────────────────
  static Future<void> calificar({
    required String pedidoId,
    required int estrellas,
    String? comentario,
  }) async {
    await _dio.post('/clientes/pedidos/$pedidoId/calificar', data: {
      'estrellas': estrellas, 'comentario': comentario,
    });
  }

  // ─── Repartidor ───────────────────────────────────────────────
  static Future<List<PedidoModel>> getPedidosDisponibles() async {
    final res = await _dio.get('/repartidores/pedidos/disponibles');
    return (res.data as List).map((e) => PedidoModel.fromJson(e)).toList();
  }

  static Future<List<PedidoModel>> getMisPedidos() async {
    final res = await _dio.get('/repartidores/pedidos/mis-pedidos');
    return (res.data as List).map((e) => PedidoModel.fromJson(e)).toList();
  }

  /// Igual que [getMisPedidos] pero incluye historial completo (entregados, cancelados).
  static Future<List<PedidoModel>> getMisPedidosTodos() async {
    final res = await _dio.get('/repartidores/pedidos/mis-pedidos', queryParameters: {'todos': '1'});
    return (res.data as List).map((e) => PedidoModel.fromJson(e)).toList();
  }

  static Future<void> aceptarPedido(String pedidoId) async {
    await _dio.patch('/repartidores/pedidos/$pedidoId/aceptar');
  }

  /// Cancela un pedido activo desde el rol de repartidor, enviando el motivo.
  static Future<void> cancelarPedidoRepartidor(String pedidoId, String motivo) async {
    await _dio.patch('/repartidores/pedidos/$pedidoId/estado', data: {
      'estado': 'CANCELADO',
      'nota': motivo,
    });
  }

  static Future<void> cambiarEstadoPedido(
    String pedidoId,
    String estado, {
    String? nota,
    String? fotoUrl,
  }) async {
    // Enviar estado Y fotoUrl juntos en una sola llamada atómica.
    // El backend guarda la foto en notasInternas dentro de la misma transacción.
    await _dio.patch('/repartidores/pedidos/$pedidoId/estado', data: {
      'estado': estado,
      if (nota != null) 'nota': nota,
      if (fotoUrl != null) 'fotoUrl': fotoUrl,
    });
  }

  static Future<void> actualizarUbicacionRepartidor(double lat, double lng) async {
    await _dio.patch('/repartidores/ubicacion', data: {'latitud': lat, 'longitud': lng});
  }

  static Future<void> cambiarDisponibilidadRepartidor(String estado) async {
    await _dio.patch('/repartidores/disponibilidad', data: {'estado': estado});
  }

  static Future<Map<String, dynamic>> getDashboardRepartidor() async {
    final res = await _dio.get('/repartidores/dashboard');
    return res.data as Map<String, dynamic>;
  }

  // ─── Empleado ─────────────────────────────────────────────────
  /// Devuelve pedidos del empleado.
  /// Si [estado] es null trae: PENDIENTE, CONFIRMADO, RECOLECTADO, EN_PROCESO, LISTO.
  /// Si se pasa un estado concreto (ej. 'ENTREGADO') el backend filtra por él.
  static Future<List<PedidoModel>> getPedidosEnProceso({String? estado}) async {
    final res = await _dio.get(
      '/empleados/pedidos/en-proceso',
      queryParameters: estado != null ? {'estado': estado} : null,
    );
    return (res.data as List).map((e) => PedidoModel.fromJson(e)).toList();
  }

  static Future<void> marcarEnProceso(String pedidoId) async {
    await _dio.patch('/empleados/pedidos/$pedidoId/en-proceso');
  }

  static Future<void> marcarListo(String pedidoId, {String? nota}) async {
    await _dio.patch('/empleados/pedidos/$pedidoId/listo', data: {'nota': nota});
  }

  /// Un solo clic: avanza el pedido al siguiente estado del empleado
  static Future<Map<String, dynamic>> avanzarPedido(String pedidoId) async {
    final res = await _dio.patch('/empleados/pedidos/$pedidoId/avanzar');
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> getResumenEmpleado() async {
    final res = await _dio.get('/empleados/resumen');
    return res.data as Map<String, dynamic>;
  }

  static Future<List<Map<String, dynamic>>> buscarClientes(String q) async {
    final res = await _dio.get('/empleados/clientes', queryParameters: {'q': q});
    return List<Map<String, dynamic>>.from(res.data);
  }

  static Future<List<Map<String, dynamic>>> getClientes() async {
    final res = await _dio.get('/empleados/clientes');
    return List<Map<String, dynamic>>.from(res.data);
  }

  static Future<List<Map<String, dynamic>>> getMembresiasEmpleado() async {
    final res = await _dio.get('/empleados/membresias');
    return List<Map<String, dynamic>>.from(res.data);
  }

  static Future<Map<String, dynamic>> activarMembresia(String usuarioId, String tipo) async {
    final res = await _dio.post('/empleados/membresias/$usuarioId/activar', data: {'tipo': tipo});
    return res.data as Map<String, dynamic>;
  }

  static Future<List<PedidoModel>> getPedidosCliente(String clienteId) async {
    final res = await _dio.get('/empleados/clientes/$clienteId/pedidos');
    return (res.data as List).map((e) => PedidoModel.fromJson(e)).toList();
  }

  static Future<List<DireccionModel>> getDireccionesCliente(String clienteId) async {
    final res = await _dio.get('/empleados/clientes/$clienteId/direcciones');
    return (res.data as List).map((e) => DireccionModel.fromJson(e)).toList();
  }

  static Future<List<MembresiaModel>> getMembresiasCliente(String clienteId) async {
    final res = await _dio.get('/empleados/membresias/$clienteId');
    return (res.data as List).map((e) => MembresiaModel.fromJson(e)).toList();
  }

  static Future<List<CatalogoPrendaModel>> getCatalogoEmpleado({bool todos = false}) async {
    final res = await _dio.get('/empleados/catalogo', queryParameters: {'todos': todos});
    return (res.data as List).map((e) => CatalogoPrendaModel.fromJson(e)).toList();
  }

  static Future<CatalogoPrendaModel> crearPrendaCatalogo({
    required String nombre,
    String? descripcion,
    required double precioUnitario,
    double? precioExtra,
  }) async {
    final res = await _dio.post('/empleados/catalogo', data: {
      'nombre': nombre,
      'descripcion': descripcion,
      'precioUnitario': precioUnitario,
      'precioExtra': precioExtra,
    });
    return CatalogoPrendaModel.fromJson(res.data);
  }

  static Future<CatalogoPrendaModel> actualizarPrendaCatalogo(
    String id, {
    String? nombre,
    String? descripcion,
    double? precioUnitario,
    double? precioExtra,
    bool? activo,
  }) async {
    final res = await _dio.patch('/empleados/catalogo/$id', data: {
      if (nombre != null) 'nombre': nombre,
      if (descripcion != null) 'descripcion': descripcion,
      if (precioUnitario != null) 'precioUnitario': precioUnitario,
      if (precioExtra != null) 'precioExtra': precioExtra,
      if (activo != null) 'activo': activo,
    });
    return CatalogoPrendaModel.fromJson(res.data);
  }

  static Future<Map<String, dynamic>> crearPedidoPresencial(Map<String, dynamic> data) async {
    final res = await _dio.post('/empleados/pedidos/presencial', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<PedidoModel> getPedidoCompleto(String id) async {
    final res = await _dio.get('/pedidos/$id');
    return PedidoModel.fromJson(res.data);
  }

  static Future<List<Map<String, dynamic>>> getRepartidoresEmpleado({String estado = 'DISPONIBLE'}) async {
    final res = await _dio.get('/empleados/repartidores', queryParameters: {'estado': estado});
    return List<Map<String, dynamic>>.from(res.data);
  }

  static Future<Map<String, dynamic>> asignarRepartidorEmpleado(
    String pedidoId,
    String repartidorId,
    String tipo,
  ) async {
    final res = await _dio.patch('/empleados/pedidos/$pedidoId/asignar-repartidor', data: {
      'repartidorId': repartidorId,
      'tipo': tipo,
    });
    return res.data as Map<String, dynamic>;
  }

  // ─── Admin ────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getStatsAdmin() async {
    final res = await _dio.get('/admin/reportes/stats');
    return res.data as Map<String, dynamic>;
  }

  static Future<List<PedidoModel>> getPedidosAdmin({String? estado, int page = 1}) async {
    final res = await _dio.get('/admin/pedidos', queryParameters: {
      'page': page.toString(), 'limit': '20',
      'estado': ?estado,
    });
    final data = res.data as Map<String, dynamic>;
    return (data['pedidos'] as List).map((e) => PedidoModel.fromJson(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> getRepartidoresAdmin({String? estado}) async {
    final res = await _dio.get('/admin/repartidores', queryParameters: {
      'estado': ?estado,
    });
    return List<Map<String, dynamic>>.from(res.data);
  }

  static Future<void> asignarRepartidorAdmin(String pedidoId, String repartidorId, {String tipo = 'recoleccion'}) async {
    await _dio.patch('/admin/pedidos/$pedidoId/asignar-repartidor', data: {'repartidorId': repartidorId, 'tipo': tipo});
  }

  static Future<List<Map<String, dynamic>>> getUsuariosAdmin({String? rol, int page = 1}) async {
    final res = await _dio.get('/admin/usuarios', queryParameters: {
      'page': page.toString(), 'limit': '30',
      'rol': ?rol,
    });
    final data = res.data as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(data['usuarios'] ?? []);
  }

  /// Crea un usuario desde el panel admin (solo disponible en web).
  /// El backend recibe nombre, apellido, email, password y rol.
  static Future<Map<String, dynamic>> crearUsuarioAdmin({
    required String nombre,
    required String apellido,
    required String email,
    required String password,
    required String rol,
    String? telefono,
  }) async {
    final res = await _dio.post('/admin/usuarios', data: {
      'nombre': nombre,
      'apellido': apellido,
      'email': email,
      'password': password,
      'rol': rol,
      if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
    });
    return res.data as Map<String, dynamic>;
  }

  // ─── Chatbot ──────────────────────────────────────────────────
  static Future<Map<String, dynamic>> chatbotMensaje({
    String? sessionId,
    required String mensaje,
    String? opcion,
  }) async {
    final res = await _dio.post('/chatbot/mensaje', data: {
      if (sessionId != null) 'sessionId': sessionId,
      'mensaje': mensaje,
      if (opcion != null) 'opcion': opcion,
    });
    return res.data as Map<String, dynamic>;
  }
}
