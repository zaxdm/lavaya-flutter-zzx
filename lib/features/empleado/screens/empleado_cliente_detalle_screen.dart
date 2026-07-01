import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lavaya/core/constants/app_colors.dart';
import 'package:lavaya/core/providers/theme_provider.dart';
import 'package:lavaya/data/models/models.dart';
import 'package:lavaya/data/services/api_service.dart';
import 'package:lavaya/features/empleado/screens/empleado_membresias_screen.dart';

class EmpleadoClienteDetalleScreen extends ConsumerStatefulWidget {
  final String clienteId;
  final String clienteNombre;
  final String? clienteEmail;
  final String? clienteTelefono;

  const EmpleadoClienteDetalleScreen({
    super.key,
    required this.clienteId,
    required this.clienteNombre,
    this.clienteEmail,
    this.clienteTelefono,
  });

  @override
  ConsumerState<EmpleadoClienteDetalleScreen> createState() =>
      _EmpleadoClienteDetalleScreenState();
}

class _EmpleadoClienteDetalleScreenState
    extends ConsumerState<EmpleadoClienteDetalleScreen> {
  List<PedidoModel> _pedidos = [];
  List<DireccionModel> _direcciones = [];
  List<MembresiaModel> _membresias = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final [pedidos, direcciones, membresias] = await Future.wait([
        ApiService.getPedidosCliente(widget.clienteId),
        ApiService.getDireccionesCliente(widget.clienteId),
        ApiService.getMembresiasCliente(widget.clienteId),
      ]);
      if (mounted) {
        setState(() {
          _pedidos = pedidos as List<PedidoModel>;
          _direcciones = direcciones as List<DireccionModel>;
          _membresias = membresias as List<MembresiaModel>;
        });
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  MembresiaModel? get _membresiaActiva {
    try {
      return _membresias.firstWhere((m) => m.estado == 'ACTIVA');
    } catch (e) {
      return null;
    }
  }

  Future<void> _irAGestionarMembresias() async {
    final cambios = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EmpleadoMembresiasScreen(
          clienteIdInicial: widget.clienteId,
          clienteNombreInicial: widget.clienteNombre,
          clienteEmailInicial: widget.clienteEmail,
          clienteTelefonoInicial: widget.clienteTelefono,
        ),
      ),
    );
    if (cambios == true) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : AppColors.surface,
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.empleadoPrimary,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: isDark
                  ? AppColors.empleadoSurface
                  : AppColors.empleadoPrimary,
              foregroundColor: Colors.white,
              title: Text(widget.clienteNombre),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.clienteNombre,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.empleadoPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (widget.clienteEmail != null)
                        Text(
                          widget.clienteEmail!,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark
                                ? Colors.grey[400]
                                : AppColors.textSecondary,
                          ),
                        ),
                      if (widget.clienteTelefono != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            widget.clienteTelefono!,
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? Colors.grey[400]
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      const SizedBox(height: 32),

                      // Datos del cliente
                      _buildSection(
                        title: 'Datos del cliente',
                        isDark: isDark,
                        children: [
                          if (widget.clienteEmail != null)
                            _buildInfoRow(
                              icon: Icons.email,
                              label: 'Email',
                              value: widget.clienteEmail!,
                              isDark: isDark,
                            ),
                          if (widget.clienteTelefono != null)
                            _buildInfoRow(
                              icon: Icons.phone,
                              label: 'Teléfono',
                              value: widget.clienteTelefono!,
                              isDark: isDark,
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Direcciones
                      _buildSection(
                        title: 'Direcciones',
                        isDark: isDark,
                        children: [
                          if (_direcciones.isEmpty)
                            Text(
                              'No hay direcciones registradas',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.grey[400]
                                    : AppColors.textSecondary,
                              ),
                            )
                          else ..._direcciones.map((dir) => _buildAddressCard(dir, isDark)),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Historial de pedidos
                      _buildSection(
                        title: 'Historial de pedidos',
                        isDark: isDark,
                        children: [
                          if (_pedidos.isEmpty)
                            Text(
                              'Sin historial real todavía...',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.grey[400]
                                    : AppColors.textSecondary,
                              ),
                            )
                          else ..._pedidos.map((pedido) => _buildOrderCard(pedido, isDark)),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Membresías
                      _buildSection(
                        title: 'Membresías',
                        isDark: isDark,
                        children: [
                          if (_membresiaActiva != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Membresía activa: ${_membresiaActiva!.tipoLabel.toUpperCase()}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white : AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Descuento: ${_membresiaActiva!.descuento}% · Válida hasta: ${_membresiaActiva!.fechaFin.toLocal().toString().substring(0, 10)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isDark ? Colors.grey[400] : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              'Este cliente no tiene una membresía activa.',
                              style: TextStyle(
                                color: isDark ? Colors.grey[400] : AppColors.textSecondary,
                              ),
                            ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _irAGestionarMembresias,
                            icon: const Icon(Icons.key, color: Colors.white),
                            label: const Text('Gestionar membresías'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.empleadoPrimary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required bool isDark,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.empleadoCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppColors.empleadoBorder
              : AppColors.divider,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark
                  ? Colors.white
                  : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.empleadoPrimary.withOpacity(0.15)
                  : AppColors.empleadoPrimary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 22,
              color: AppColors.empleadoPrimary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.grey[400]
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? Colors.white
                        : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressCard(DireccionModel dir, bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.empleadoSurface
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? AppColors.empleadoBorder
              : AppColors.divider,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.empleadoPrimary.withOpacity(0.15)
                  : AppColors.empleadoPrimary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.location_on,
              size: 22,
              color: AppColors.empleadoPrimary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dir.calle} ${dir.numero}, ${dir.colonia}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? Colors.white
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dir.ciudad}, ${dir.estado} ${dir.codigoPostal}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? Colors.grey[400]
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (dir.esPrincipal)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.empleadoPrimary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Principal',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.empleadoPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(PedidoModel pedido, bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.empleadoSurface
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? AppColors.empleadoBorder
              : AppColors.divider,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.empleadoPrimary.withOpacity(0.15)
                  : AppColors.empleadoPrimary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shopping_bag,
              size: 22,
              color: AppColors.empleadoPrimary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pedido #${pedido.id.substring(0, 8)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? Colors.white
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Estado: ${pedido.estado.name}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? Colors.grey[400]
                        : AppColors.textSecondary,
                  ),
                ),
                if (pedido.pago != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Total: \$${pedido.pago!.monto.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? Colors.grey[400]
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            pedido.createdAt.toString().substring(0, 10),
            style: TextStyle(
              fontSize: 12,
              color: isDark
                  ? Colors.grey[400]
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
