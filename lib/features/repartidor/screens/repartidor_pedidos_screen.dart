// features/repartidor/screens/repartidor_pedidos_screen.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../shared/widgets/camera_screen.dart';
import '../providers/repartidor_provider.dart';

// ─── Lista de pedidos del repartidor ─────────────────────────
class RepartidorPedidosScreen extends ConsumerStatefulWidget {
  const RepartidorPedidosScreen({super.key});
  @override
  ConsumerState<RepartidorPedidosScreen> createState() => _State();
}

class _State extends ConsumerState<RepartidorPedidosScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _grupFiltro; // null = todos

  // Grupos visibles con los estados API que agrupan
  static const _grupos = [
    _Grupo('Todos',         null,                                    Icons.list_alt_outlined),
    _Grupo('Por recoger',   ['CONFIRMADO', 'PENDIENTE', 'RETRASADO', 'REPROGRAMADO'], Icons.local_shipping_outlined),
    _Grupo('En lavandería', ['RECOLECTADO'],  Icons.local_laundry_service_outlined),
    _Grupo('En camino',     ['EN_CAMINO'],                           Icons.delivery_dining_outlined),
    _Grupo('Entregado',     ['ENTREGADO', 'CANCELADO'],              Icons.check_circle_outline),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        ref.read(repartidorProvider.notifier).cargar());
    _searchCtrl.addListener(() {
      final q = _searchCtrl.text.trim().toLowerCase();
      if (q != _query) setState(() => _query = q);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Filtrado local ─────────────────────────────────────────────
  List<PedidoModel> _filtrar(List<PedidoModel> todos) {
    return todos.where((p) {
      // Filtro de grupo
      if (_grupFiltro != null) {
        final grupo = _grupos.firstWhere(
          (g) => g.label == _grupFiltro,
          orElse: () => _grupos.first,
        );
        if (grupo.estados != null &&
            !grupo.estados!.contains(p.estado.apiValue)) return false;
      }

      // Búsqueda por texto: ID, nombre cliente, dirección
      if (_query.isNotEmpty) {
        final id      = p.id.toLowerCase();
        final nombre  = '${p.cliente?.nombre ?? ''} ${p.cliente?.apellido ?? ''}'.toLowerCase();
        final tel     = (p.cliente?.telefono ?? '').toLowerCase();
        final dir     = (p.direccion?.direccionCorta ?? '').toLowerCase();
        if (!id.contains(_query) &&
            !nombre.contains(_query) &&
            !tel.contains(_query) &&
            !dir.contains(_query)) return false;
      }

      return true;
    }).toList();
  }

  bool get _hayFiltros => _grupFiltro != null || _query.isNotEmpty;

  void _limpiarFiltros() {
    _searchCtrl.clear();
    setState(() {
      _query      = '';
      _grupFiltro = null;
    });
  }

  int _count(List<PedidoModel> todos, _Grupo g) {
    if (g.estados == null) return todos.length;
    return todos.where((p) => g.estados!.contains(p.estado.apiValue)).length;
  }

  @override
  Widget build(BuildContext context) {
    final state    = ref.watch(repartidorProvider);
    // Usar todosLosPedidos para filtrar (incluye entregados y cancelados)
    final filtrados = _filtrar(state.todosLosPedidos);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Mis pedidos',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        actions: [
          if (_hayFiltros)
            TextButton(
              onPressed: _limpiarFiltros,
              child: const Text('Limpiar', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => ref.read(repartidorProvider.notifier).cargar(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Buscar por ID, cliente, teléfono, dirección…',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: Colors.white70, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                        onPressed: () => _searchCtrl.clear(),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.15),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),

      body: Column(children: [

        // ── Chips de grupo ────────────────────────────────────────
        Container(
          color: AppColors.primary,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(
              children: _grupos.map((g) {
                final activo = _grupFiltro == g.label || (_grupFiltro == null && g.label == 'Todos');
                // Contar usando todosLosPedidos para que los números sean correctos
                final n = _count(state.todosLosPedidos, g);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() =>
                        _grupFiltro = g.label == 'Todos' ? null : g.label),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: activo
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(children: [
                        Icon(g.icon, size: 13,
                            color: activo ? AppColors.primary : Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          g.label,
                          style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600,
                            color: activo ? AppColors.primary : Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: activo
                                ? AppColors.primary
                                : Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('$n',
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // ── Pill resumen cuando hay búsqueda activa ───────────────
        if (_hayFiltros)
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(children: [
              const Icon(Icons.filter_alt, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${filtrados.length} resultado${filtrados.length != 1 ? 's' : ''}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                      color: AppColors.primary),
                ),
              ),
              GestureDetector(
                onTap: _limpiarFiltros,
                child: const Text('Limpiar todo',
                    style: TextStyle(fontSize: 12, color: AppColors.primary,
                        fontWeight: FontWeight.w600)),
              ),
            ]),
          ),

        // ── Contenido principal ───────────────────────────────────
        Expanded(child: _buildBody(state, filtrados)),
      ]),
    );
  }

  Widget _buildBody(RepartidorState state, List<PedidoModel> filtrados) {
    if (state.cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            const Text('Error al cargar pedidos',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(state.error!,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => ref.read(repartidorProvider.notifier).cargar(),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Reintentar'),
            ),
          ]),
        ),
      );
    }

    // Sin ningún pedido en absoluto (ni activos ni historial)
    if (state.todosLosPedidos.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.local_shipping_outlined, size: 56, color: AppColors.textHint),
          const SizedBox(height: 12),
          const Text('No tienes pedidos asignados',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
          const SizedBox(height: 4),
          const Text('Acepta un pedido desde el Dashboard',
              style: TextStyle(color: AppColors.textHint, fontSize: 12)),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () => ref.read(repartidorProvider.notifier).cargar(),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Actualizar'),
          ),
        ]),
      );
    }

    // Tiene pedidos pero el filtro activo no devuelve nada
    if (filtrados.isEmpty) {
      // Determinar si el grupo activo es "Entregado" para mensaje específico
      final esGrupoEntregado = _grupFiltro == 'Entregado';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(
              esGrupoEntregado
                  ? Icons.check_circle_outline
                  : Icons.search_off_outlined,
              size: 52,
              color: AppColors.textHint,
            ),
            const SizedBox(height: 10),
            Text(
              _query.isNotEmpty
                  ? 'Sin resultados para "$_query"'
                  : esGrupoEntregado
                      ? 'Aún no tienes entregas completadas'
                      : 'Sin pedidos con los filtros aplicados',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            if (esGrupoEntregado && _query.isEmpty) ...[
              const SizedBox(height: 6),
              const Text(
                'Aquí aparecerán tus entregas una vez que completes pedidos',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textHint, fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _limpiarFiltros,
              icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
              label: const Text('Ver todos'),
            ),
          ]),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(repartidorProvider.notifier).cargar(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemCount: filtrados.length,
        itemBuilder: (_, i) => _PedidoCard(pedido: filtrados[i]),
      ),
    );
  }
}


// ─── Card de pedido con acciones ─────────────────────────────
class _PedidoCard extends ConsumerStatefulWidget {
  final PedidoModel pedido;
  const _PedidoCard({required this.pedido});
  @override
  ConsumerState<_PedidoCard> createState() => _PedidoCardState();
}

class _PedidoCardState extends ConsumerState<_PedidoCard> {
  bool _expandido = false;
  bool _procesando = false;

  // ── Transiciones del REPARTIDOR ─────────────────────────────
  // 1. CONFIRMADO  → RECOLECTADO : recogió las prendas en casa del cliente
  //                                y las llevó al establecimiento (queda libre)
  // 2. EN_CAMINO   → ENTREGADO   : entregó al cliente en su domicilio
  //
  // El empleado es quien marca RECOLECTADO → EN_CAMINO con 1 clic "Listo"
  //
  static const _transiciones = {
    'CONFIRMADO': 'RECOLECTADO',
    'EN_CAMINO':  'ENTREGADO',
  };

  static const _accionLabel = {
    'CONFIRMADO': 'Entregué en lavandería',
    'EN_CAMINO':  'Confirmar entrega al cliente',
  };

  static const _accionIcon = {
    'CONFIRMADO': Icons.store_outlined,
    'EN_CAMINO':  Icons.check_circle_outline,
  };

  // Motivos predefinidos para cancelar
  static const _motivosCancelacion = [
    'Cliente no estaba en la dirección',
    'Cliente rechazó el pedido',
    'Dirección incorrecta o no encontrada',
    'Problema de seguridad en la zona',
    'Vehículo con inconveniente',
    'Otro motivo',
  ];

  Future<void> _cambiarEstado(String nuevo) async {
    String? fotoUrl;

    if (nuevo == 'ENTREGADO') {
      // Mostrar diálogo que explica que se necesita foto
      final confirmar = await _mostrarDialogoFotoEntrega();
      if (confirmar != true) return; // usuario canceló

      // Capturar la foto — si falla o la cancela, no se confirma la entrega
      fotoUrl = await _capturarYSubirFoto();
      if (fotoUrl == null) return; // foto cancelada o error — no continuar
    }

    if (!mounted) return;
    setState(() => _procesando = true);

    // Capturamos el notifier ANTES de cualquier await para no perder el ref
    final notifier = ref.read(repartidorProvider.notifier);
    final pedidoId = widget.pedido.id;

    final ok = await notifier.cambiarEstado(pedidoId, nuevo, fotoUrl: fotoUrl);

    if (mounted) {
      setState(() => _procesando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Estado actualizado correctamente' : 'Error al actualizar el estado'),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ));
    }
  }

  Future<void> _cancelar() async {
    final motivo = await _mostrarDialogoCancelacion();
    if (motivo == null || !mounted) return;

    setState(() => _procesando = true);
    final notifier = ref.read(repartidorProvider.notifier);
    final ok = await notifier.cancelarPedido(widget.pedido.id, motivo);

    if (mounted) {
      setState(() => _procesando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Pedido cancelado.' : 'Error al cancelar el pedido.'),
        backgroundColor: ok ? AppColors.warning : AppColors.error,
      ));
    }
  }

  /// Diálogo con motivos predefinidos + campo libre.
  /// Retorna el motivo seleccionado/escrito, o null si el usuario cancela.
  Future<String?> _mostrarDialogoCancelacion() async {
    String? seleccionado;
    final otroCtrl = TextEditingController();

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(children: [
            Icon(Icons.cancel_outlined, color: AppColors.error, size: 22),
            SizedBox(width: 10),
            Text('Cancelar pedido'),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selecciona el motivo de cancelación:',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                ..._motivosCancelacion.map((m) => RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(m, style: const TextStyle(fontSize: 13)),
                  value: m,
                  groupValue: seleccionado,
                  onChanged: (v) => setDialogState(() => seleccionado = v),
                )),
                if (seleccionado == 'Otro motivo') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: otroCtrl,
                    maxLines: 2,
                    maxLength: 200,
                    decoration: InputDecoration(
                      hintText: 'Describe el motivo...',
                      hintStyle: const TextStyle(fontSize: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.all(10),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: const Text('Volver'),
            ),
            FilledButton(
              onPressed: seleccionado == null
                  ? null
                  : () {
                      final motivo = seleccionado == 'Otro motivo'
                          ? otroCtrl.text.trim()
                          : seleccionado!;
                      if (motivo.isEmpty) return;
                      Navigator.pop(ctx, motivo);
                    },
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Confirmar cancelación'),
            ),
          ],
        ),
      ),
    );
  }

  /// Diálogo que explica que se necesita foto y da 2 opciones:
  ///   true = tomar foto
  ///   null = cancelar (no hacer nada)
  Future<bool?> _mostrarDialogoFotoEntrega() async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.camera_alt_outlined, color: AppColors.primary, size: 22),
          SizedBox(width: 10),
          Text('Confirmar entrega'),
        ]),
        content: const Text(
          'Para finalizar el envío, toma una foto del paquete en manos del cliente o en la puerta. '
          'La foto queda visible en el historial del pedido.',
          style: TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.camera_alt, size: 16),
            label: const Text('Tomar foto'),
          ),
        ],
      ),
    );
  }

  /// Abre la cámara dentro de la misma Activity de Flutter, sube la foto a
  /// Cloudinary y devuelve la URL pública.
  /// Usar CameraScreen en lugar de ImagePicker evita que Android mate la
  /// Activity de Flutter mientras la cámara nativa está abierta.
  Future<String?> _capturarYSubirFoto() async {
    // Cámara no disponible en web ni desktop
    if (kIsWeb || !(defaultTargetPlatform == TargetPlatform.android ||
                    defaultTargetPlatform == TargetPlatform.iOS)) {
      return null;
    }

    // CameraScreen.capturar solicita el permiso internamente y devuelve
    // null si el usuario cancela o niega el acceso.
    final fotoPath = await CameraScreen.capturar(
      context,
      imageQuality: 75,
      maxWidth: 1200,
    );
    if (fotoPath == null) return null; // usuario canceló la cámara

    // Mostrar indicador de carga
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(children: [
            SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
            SizedBox(width: 12),
            Text('Subiendo foto...'),
          ]),
          duration: Duration(seconds: 30),
        ),
      );
    }

    try {
      final url = await ApiService.subirFotoEntrega(widget.pedido.id, fotoPath);

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto subida correctamente'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 2),
          ),
        );
      }

      return url;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al subir la foto. La entrega se registrará sin foto.'),
            backgroundColor: AppColors.warning,
            duration: Duration(seconds: 3),
          ),
        );
      }
      debugPrint('[FotoEntrega] Error: $e');
      return null; // la entrega continuará sin foto
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pedido;
    final siguienteEstado = _transiciones[p.estado.apiValue];
    final label = _accionLabel[p.estado.apiValue];
    final icon  = _accionIcon[p.estado.apiValue] ?? Icons.check_circle_outline;
    final color = FormatUtils.estadoColor(p.estado);

    return Card(
      child: Column(children: [
        // ─── Header ───────────────────────────────────────────
        ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          leading: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.local_shipping, color: color, size: 20),
          ),
          title: Text('#${p.id.substring(0, 8).toUpperCase()} · ${p.totalPrendas} prendas',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(p.estado.label,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ),
            if (p.pago != null) ...[
              const SizedBox(width: 6),
              Text('${p.pago!.metodoPago == MetodoPago.paypal ? 'PayPal' : 'Efectivo'} · ${FormatUtils.currency(p.pago!.monto)}',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ]),
          trailing: IconButton(
            icon: Icon(_expandido ? Icons.expand_less : Icons.expand_more),
            onPressed: () => setState(() => _expandido = !_expandido),
          ),
        ),

        // ─── Detalle expandible ────────────────────────────────
        if (_expandido) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (p.cliente != null) ...[
                _info('Cliente', '${p.cliente!.nombre} ${p.cliente!.apellido}'),
                if (p.cliente!.telefono != null)
                  _info('Teléfono', p.cliente!.telefono!),
              ],
              if (p.direccion != null)
                _info('Dirección', p.direccion!.direccionCompleta),
              if (p.fechaRecoleccion != null)
                _info('Recojo pactado', FormatUtils.date(p.fechaRecoleccion)),
              if (p.notasCliente != null && p.notasCliente!.isNotEmpty)
                _info('Notas del cliente', p.notasCliente!),

              // Pedido en lavado — el repartidor espera que el empleado lo despache
              if (p.estado == EstadoPedido.recolectado ||
                  p.estado == EstadoPedido.enProceso  ||
                  p.estado == EstadoPedido.listo) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.local_laundry_service, color: AppColors.primary, size: 20),
                    SizedBox(width: 10),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Prendas en lavandería',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        SizedBox(height: 2),
                        Text(
                          'El empleado está procesando las prendas.\nTe avisarán cuando debas salir a entregar.',
                          style: TextStyle(fontSize: 12, color: AppColors.primary),
                        ),
                      ],
                    )),
                  ]),
                ),
              ],

              // Pago en efectivo pendiente al entregar
              if (p.pago?.metodoPago == MetodoPago.efectivo &&
                  p.pago?.estado == EstadoPago.pendiente &&
                  p.estado == EstadoPedido.entregado) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.payments_outlined, color: AppColors.warning, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      'Cobrar en efectivo: ${FormatUtils.currency(p.pago!.monto)}',
                      style: const TextStyle(fontSize: 13, color: AppColors.warning, fontWeight: FontWeight.w600),
                    )),
                  ]),
                ),
              ],
            ]),
          ),
        ],

        // ─── Acción principal + cancelar ──────────────────────
        if (siguienteEstado != null && label != null) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _procesando ? null : () => _cambiarEstado(siguienteEstado),
                  icon: _procesando
                      ? const SizedBox(width: 16, height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Icon(icon, size: 18),
                  label: Text(label),
                  style: FilledButton.styleFrom(
                    backgroundColor: siguienteEstado == 'ENTREGADO'
                        ? AppColors.success
                        : const Color(0xFF7C3AED),
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _procesando ? null : _cancelar,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Cancelar pedido'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

// ─── Modelo de grupo de filtro ────────────────────────────────
class _Grupo {
  final String label;
  final List<String>? estados; // null = todos
  final IconData icon;
  const _Grupo(this.label, this.estados, this.icon);
}

Widget _info(String label, String value) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SizedBox(width: 100,
      child: Text('$label:', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500))),
    Expanded(child: Text(value, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary))),
  ]),
);
