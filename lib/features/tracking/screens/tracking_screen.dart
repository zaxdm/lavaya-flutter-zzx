// features/tracking/screens/tracking_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../fidelizacion/screens/fidelizacion_screen.dart'
    show puntosClienteProvider;

class TrackingScreen extends ConsumerStatefulWidget {
  final String pedidoId;
  const TrackingScreen({super.key, required this.pedidoId});
  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  final MapController _mapController = MapController();
  Timer? _refreshTimer;
  PedidoModel? _pedido;
  bool _loading = true;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _loadPedido();
    // Refresh cada 15 segundos mientras el pedido esté activo
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_pedido?.estaActivo == true) _loadPedido();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  bool _puntosInvalidados = false;

  Future<void> _loadPedido() async {
    try {
      final p = await ApiService.getPedido(widget.pedidoId);
      if (!mounted) return;
      setState(() {
        _pedido = p;
        _loading = false;
      });

      // Cuando el pedido llega a ENTREGADO, invalidar los puntos del cliente
      // para que la pantalla de fidelización los muestre actualizados.
      if (p.estado == EstadoPedido.entregado && !_puntosInvalidados) {
        _puntosInvalidados = true;
        ref.invalidate(puntosClienteProvider);
      }

      // Centrar mapa en el repartidor si tiene GPS
      final rep = p.repartidorRecoleccion ?? p.repartidorEntrega;
      if (rep?.latitudActual != null && _mapReady && mounted) {
        _mapController.move(
          LatLng(rep!.latitudActual!, rep.longitudActual!),
          _mapController.camera.zoom,
        );
      }
    } catch (e) {
      print('Error loading pedido: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];
    final pedido = _pedido;
    if (pedido == null) return markers;

    // Marcador cliente (dirección)
    if (pedido.direccion?.latitud != null) {
      markers.add(Marker(
        point: LatLng(pedido.direccion!.latitud!, pedido.direccion!.longitud!),
        width: 44,
        height: 44,
        alignment: Alignment.topCenter,
        child: const Icon(Icons.location_pin, size: 40, color: Colors.blue),
      ));
    }

    // Marcador repartidor
    final rep = pedido.repartidorRecoleccion ?? pedido.repartidorEntrega;
    if (rep?.latitudActual != null) {
      markers.add(Marker(
        point: LatLng(rep!.latitudActual!, rep.longitudActual!),
        width: 44,
        height: 44,
        alignment: Alignment.topCenter,
        child: const Icon(Icons.local_shipping, size: 36, color: Colors.green),
      ));
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final pedido = _pedido;
    if (pedido == null) {
      return const Scaffold(
        body: Center(child: Text('Pedido no encontrado')),
      );
    }

    final repartidor = pedido.repartidorRecoleccion ?? pedido.repartidorEntrega;
    final defaultPos = LatLng(
      pedido.direccion?.latitud ?? -12.0464,
      pedido.direccion?.longitud ?? -77.0428,
    );
    final estadoColor = FormatUtils.estadoColor(pedido.estado);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          // ─── Mapa ─────────────────────────────────────────────
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.45,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: defaultPos,
                    initialZoom: 14,
                    onMapReady: () => _mapReady = true,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.lavaya',
                    ),
                    MarkerLayer(markers: _buildMarkers()),
                  ],
                ),
                // AppBar encima del mapa
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                            onPressed: () => context.pop(),
                            padding: const EdgeInsets.all(14),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: estadoColor,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  pedido.estado.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ─── Panel inferior ────────────────────────────────────
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header del panel - ID del pedido
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tu pedido',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '#${pedido.id.substring(0, 8).toUpperCase()}',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Repartidor
                    if (repartidor != null) ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    estadoColor.withValues(alpha: 0.3),
                                    estadoColor.withValues(alpha: 0.1),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  repartidor.nombreCompleto.isNotEmpty
                                      ? repartidor.nombreCompleto[0].toUpperCase()
                                      : 'R',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: estadoColor,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    repartidor.nombreCompleto,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(Icons.star, color: AppColors.warning, size: 16),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${repartidor.calificacion.toStringAsFixed(1)} • Repartidor',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (repartidor.telefono != null)
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.phone_outlined, size: 24),
                                  color: AppColors.success,
                                  onPressed: () {},
                                  padding: const EdgeInsets.all(12),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Timeline de estados
                    const Text(
                      'Estado del pedido',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _EstadoTimeline(pedido: pedido),

                    const SizedBox(height: 28),

                    // Info pedido
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Detalles del pedido',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _InfoRow(
                            icon: Icons.checkroom_outlined,
                            label: 'Prendas',
                            value: '${pedido.totalPrendas}',
                          ),
                          if (pedido.tienePrendasExtra)
                            Padding(
                              padding: const EdgeInsets.only(left: 32, top: 4, bottom: 12),
                              child: Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Cargo extra aplicado',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.warning,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.payments_outlined,
                            label: 'Total',
                            value: FormatUtils.currency(pedido.pago?.monto ?? pedido.montoTotal),
                            isPrice: true,
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: pedido.pago?.metodoPago == MetodoPago.paypal
                                ? Icons.account_balance_wallet_outlined
                                : Icons.money_outlined,
                            label: 'Método de pago',
                            value: pedido.pago?.metodoPago == MetodoPago.paypal ? 'PayPal' : 'Efectivo',
                          ),
                          if (pedido.fechaRecoleccion != null) ...[
                            const SizedBox(height: 8),
                            _InfoRow(
                              icon: Icons.event_outlined,
                              label: 'Fecha de recojo',
                              value: FormatUtils.date(pedido.fechaRecoleccion!),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Botón cancelar si aún es posible
                    if (pedido.estado == EstadoPedido.pendiente) ...[
                      OutlinedButton.icon(
                        onPressed: () => _cancelar(context),
                        icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
                        label: const Text('Cancelar pedido', style: TextStyle(color: AppColors.error)),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppColors.error.withOpacity(0.4)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],

                    // Calificar si ya fue entregado y no se ha calificado
                    if (pedido.estado == EstadoPedido.entregado && pedido.calificacion != true) ...[
                      FilledButton.icon(
                        onPressed: () => _mostrarCalificacion(context),
                        icon: const Icon(Icons.star_outlined),
                        label: const Text('Calificar servicio'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Cancelar pedido'),
        content: const Text('¿Estás seguro? Solo puedes cancelar pedidos en estado Pendiente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ApiService.cancelarPedido(widget.pedidoId, motivo: 'Cancelado por el cliente');
      if (mounted) context.go('/home');
    }
  }

  void _mostrarCalificacion(BuildContext context) {
    int estrellas = 5;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(builder: (ctx, setState) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                '¿Cómo fue tu experiencia?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) => GestureDetector(
                  onTap: () => setState(() => estrellas = i + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: AnimatedScale(
                      scale: i < estrellas ? 1.15 : 1.0,
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        i < estrellas ? Icons.star : Icons.star_outline,
                        size: 48,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                )),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () async {
                  await ApiService.calificar(pedidoId: widget.pedidoId, estrellas: estrellas);
                  if (mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('¡Gracias por tu calificación!')),
                    );
                  }
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Enviar calificación',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      }),
    );
  }
}

class _EstadoTimeline extends StatelessWidget {
  final PedidoModel pedido;
  const _EstadoTimeline({required this.pedido});

  @override
  Widget build(BuildContext context) {
    final pasos = [
      (EstadoPedido.pendiente, 'Pedido creado', Icons.receipt_long_outlined),
      (EstadoPedido.confirmado, 'Repartidor asignado', Icons.person_outline),
      (EstadoPedido.recolectado, 'Prendas recogidas', Icons.move_to_inbox_outlined),
      (EstadoPedido.enProceso, 'En lavandería', Icons.local_laundry_service_outlined),
      (EstadoPedido.listo, 'Listo para entrega', Icons.done_all_outlined),
      (EstadoPedido.enCamino, 'En camino', Icons.local_shipping_outlined),
      (EstadoPedido.entregado, 'Entregado', Icons.check_circle_outline),
    ];

    return Column(
      children: pasos.asMap().entries.map((entry) {
        final index = entry.key;
        final (estado, label, icon) = entry.value;
        final done = pedido.estado.step >= estado.step;
        final current = pedido.estado == estado;
        final hist = pedido.historial.where((h) => h.estado == estado).firstOrNull;
        final isLast = index == pasos.length - 1;

        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? FormatUtils.estadoColor(estado)
                          : current
                              ? FormatUtils.estadoColor(estado).withValues(alpha: 0.15)
                              : AppColors.surface,
                      border: current
                          ? Border.all(color: FormatUtils.estadoColor(estado), width: 2)
                          : null,
                    ),
                    child: Icon(
                      done ? Icons.check : icon,
                      size: current ? 20 : 18,
                      color: done
                          ? Colors.white
                          : current
                              ? FormatUtils.estadoColor(estado)
                              : AppColors.textHint,
                    ),
                  ),
                  if (!isLast)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(top: 4),
                      width: 2,
                      height: 32,
                      color: done
                          ? FormatUtils.estadoColor(estado).withValues(alpha: 0.3)
                          : AppColors.divider,
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: TextStyle(
                          fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                          color: done
                              ? AppColors.textPrimary
                              : current
                                  ? FormatUtils.estadoColor(estado)
                                  : AppColors.textSecondary,
                          fontSize: current ? 16 : 15,
                        ),
                        child: Text(label),
                      ),
                      if (hist != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          FormatUtils.date(hist.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isPrice;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isPrice = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontWeight: isPrice ? FontWeight.w800 : FontWeight.w700,
            fontSize: isPrice ? 18 : 14,
            color: isPrice ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}