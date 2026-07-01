// lib/features/empleado/screens/empleado_pedido_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../providers/empleado_pedido_detalle_provider.dart';

class EmpleadoPedidoDetalleScreen extends ConsumerStatefulWidget {
  final String pedidoId;
  const EmpleadoPedidoDetalleScreen({super.key, required this.pedidoId});

  @override
  ConsumerState<EmpleadoPedidoDetalleScreen> createState() => _EmpleadoPedidoDetalleScreenState();
}

class _EmpleadoPedidoDetalleScreenState extends ConsumerState<EmpleadoPedidoDetalleScreen> {
  String? _repartidorSelId;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(empleadoPedidoDetalleProvider(widget.pedidoId));
    final notifier = ref.read(empleadoPedidoDetalleProvider(widget.pedidoId).notifier);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          state.pedido != null ? 'Pedido #${state.pedido!.id.substring(0, 8)}' : 'Cargando...',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              notifier.loadPedido();
            },
          ),
        ],
      ),
      body: _buildBody(state, notifier),
    );
  }

  Widget _buildBody(EmpleadoPedidoDetalleState state, EmpleadoPedidoDetalleNotifier notifier) {
    if (state.isLoading && state.pedido == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.pedido == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(state.error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => notifier.loadPedido(), child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }

    final p = state.pedido!;
    return RefreshIndicator(
      onRefresh: () => notifier.loadPedido(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCabecera(p),
            const SizedBox(height: 24),
            
            if (p.prendas.isNotEmpty) ...[
              _buildPrendas(p),
              const SizedBox(height: 24),
            ],

            if (state.repartidoresDisponibles != null) ...[
              _buildAsignarRepartidor(state, notifier, p),
              const SizedBox(height: 24),
            ],

            if (p.historial.isNotEmpty) ...[
              _buildHistorial(p),
              const SizedBox(height: 24),
            ],

            // ─── Foto de entrega (si existe) ───────────────────
            if (p.fotoEntrega != null) ...[
              _buildFotoEntrega(p.fotoEntrega!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCabecera(PedidoModel p) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Estado actual', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: FormatUtils.estadoBg(p.estado),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  p.estado.name.toUpperCase(),
                  style: TextStyle(
                    color: FormatUtils.estadoColor(p.estado),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          _infoRow('Cliente', '${p.cliente?.nombre ?? ''} ${p.cliente?.apellido ?? ''}\n${p.cliente?.email ?? ''}'),
          const SizedBox(height: 12),
          _infoRow('Dirección', p.direccion != null 
            ? '${p.direccion!.calle} ${p.direccion!.numero}, ${p.direccion!.colonia}\n${p.direccion!.ciudad}, ${p.direccion!.estado}'
            : 'Sin dirección'
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _infoRow('Creado', FormatUtils.date(p.createdAt))),
              Expanded(child: _infoRow('Recolección', FormatUtils.date(p.fechaRecoleccion))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.4)),
      ],
    );
  }

  Widget _buildPrendas(PedidoModel p) {
    double total = 0;
    for (var pr in p.prendas) {
      total += (pr.precio) * pr.cantidad;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('PRENDAS (${p.totalPrendas})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                ),
                child: const Row(
                  children: [
                    Expanded(flex: 3, child: Text('TIPO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey))),
                    Expanded(flex: 1, child: Text('CANT', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey))),
                    Expanded(flex: 2, child: Text('PRECIO', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey))),
                    Expanded(flex: 2, child: Text('SUB', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey))),
                  ],
                ),
              ),
              // Body
              ...p.prendas.map((pr) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: Text(pr.tipo.toUpperCase(), style: const TextStyle(fontSize: 13))),
                    Expanded(flex: 1, child: Text('${pr.cantidad}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13))),
                    Expanded(flex: 2, child: Text(FormatUtils.currency(pr.precio), textAlign: TextAlign.right, style: const TextStyle(fontSize: 13))),
                    Expanded(flex: 2, child: Text(FormatUtils.currency((pr.precio) * pr.cantidad), textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                  ],
                ),
              )),
              // Footer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  children: [
                    const Expanded(flex: 6, child: Text('TOTAL', textAlign: TextAlign.right, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey))),
                    Expanded(flex: 2, child: Text(FormatUtils.currency(total), textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAsignarRepartidor(EmpleadoPedidoDetalleState state, EmpleadoPedidoDetalleNotifier notifier, PedidoModel p) {
    final bool isRecoleccion = p.estado == EstadoPedido.pendiente || p.estado == EstadoPedido.confirmado;
    final String tipoStr = isRecoleccion ? 'recoleccion' : 'entrega';
    final String label = isRecoleccion ? 'ASIGNAR REPARTIDOR (RECOLECCIÓN)' : 'ASIGNAR REPARTIDOR (ENTREGA)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Repartidor disponible', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              
              if (state.repartidoresDisponibles != null && state.repartidoresDisponibles!.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text('No hay repartidores disponibles', style: TextStyle(color: Colors.red, fontSize: 13, fontStyle: FontStyle.italic)),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      hint: const Text('Seleccionar...'),
                      value: _repartidorSelId,
                      items: state.repartidoresDisponibles?.map((r) {
                        final nombre = r['usuario']['nombre'] ?? '';
                        final apellido = r['usuario']['apellido'] ?? '';
                        final double calificacion = (r['calificacionPromedio'] as num?)?.toDouble() ?? 5.0;
                        return DropdownMenuItem<String>(
                          value: r['id'],
                          child: Text('$nombre $apellido — ⭐ ${calificacion.toStringAsFixed(1)}', style: const TextStyle(fontSize: 14)),
                        );
                      }).toList() ?? [],
                      onChanged: (val) => setState(() => _repartidorSelId = val),
                    ),
                  ),
                ),
              
              if (state.asignarError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(state.asignarError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 45,
                child: FilledButton.icon(
                  onPressed: (_repartidorSelId == null || state.isAssigning) ? null : () async {
                    final exito = await notifier.asignarRepartidor(_repartidorSelId!, tipoStr);
                    if (exito && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Repartidor asignado con éxito'), backgroundColor: Colors.green));
                      setState(() => _repartidorSelId = null);
                    }
                  },
                  icon: state.isAssigning 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(state.isAssigning ? 'Asignando...' : 'Asignar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.blue.shade600,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistorial(PedidoModel p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('HISTORIAL', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: p.historial.map((h) {
              final isLast = p.historial.last == h;
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color: FormatUtils.estadoColor(h.estado),
                            shape: BoxShape.circle,
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: Colors.grey.shade300,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: isLast ? 0 : 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(h.estado.name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                if (h.nota != null && h.nota!.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Expanded(child: Text('— ${h.nota!}', style: const TextStyle(color: Colors.grey, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(FormatUtils.date(h.createdAt), style: const TextStyle(color: Colors.grey, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildFotoEntrega(String url) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(children: [
              Icon(Icons.camera_alt_outlined, color: AppColors.success, size: 18),
              const SizedBox(width: 8),
              const Text('Foto de entrega',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Verificado',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                        color: AppColors.success)),
              ),
            ]),
          ),
          GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => Scaffold(
                backgroundColor: Colors.black,
                appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white,
                    title: const Text('Foto de entrega')),
                body: Center(child: InteractiveViewer(child: Image.network(url))),
              ),
            )),
            child: Image.network(url, width: double.infinity, height: 220, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(height: 100, color: AppColors.surface,
                  child: const Center(child: Icon(Icons.broken_image_outlined, color: AppColors.textHint))),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(10),
            child: Text('Toca para ampliar',
                style: TextStyle(fontSize: 11, color: AppColors.textHint)),
          ),
        ],
      ),
    );
  }
}
