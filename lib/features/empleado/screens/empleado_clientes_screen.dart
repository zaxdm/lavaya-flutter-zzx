import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lavaya/core/constants/app_colors.dart';
import 'package:lavaya/core/providers/theme_provider.dart';
import 'package:lavaya/data/services/api_service.dart';
import 'package:lavaya/features/empleado/screens/empleado_cliente_detalle_screen.dart';

class EmpleadoClientesScreen extends ConsumerStatefulWidget {
  const EmpleadoClientesScreen({super.key});

  @override
  ConsumerState<EmpleadoClientesScreen> createState() =>
      _EmpleadoClientesScreenState();
}

class _EmpleadoClientesScreenState extends ConsumerState<EmpleadoClientesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<Map<String, dynamic>> _allClientes = [];
  List<Map<String, dynamic>> _filteredClientes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClientes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadClientes() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final clientes = await ApiService.getClientes();
      if (mounted) {
        setState(() {
          _allClientes.clear();
          _allClientes.addAll(clientes);
          _filteredClientes = List.from(_allClientes);
        });
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _search(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) {
      setState(() => _filteredClientes = List.from(_allClientes));
    } else {
      setState(() {
        _filteredClientes = _allClientes.where((cliente) {
          final nombre = cliente['nombre']?.toString().toLowerCase() ?? '';
          final apellido = cliente['apellido']?.toString().toLowerCase() ?? '';
          final email = cliente['email']?.toString().toLowerCase() ?? '';
          final telefono = cliente['telefono']?.toString().toLowerCase() ?? '';
          return nombre.contains(q) ||
              apellido.contains(q) ||
              email.contains(q) ||
              telefono.contains(q);
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : AppColors.surface,
      body: RefreshIndicator(
        onRefresh: _loadClientes,
        color: AppColors.empleadoPrimary,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: isDark
                  ? AppColors.empleadoSurface
                  : AppColors.empleadoPrimary,
              foregroundColor: Colors.white,
              title: const Text('Clientes'),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Clientes',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Gestiona y busca clientes',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? Colors.grey[400]
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Search field
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.empleadoCard
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? AppColors.empleadoBorder
                              : AppColors.divider,
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _search,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Buscar cliente por nombre, email o teléfono',
                          hintStyle: TextStyle(
                            color: isDark
                                ? Colors.grey[400]
                                : AppColors.textSecondary,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: isDark
                                ? Colors.grey[400]
                                : AppColors.textSecondary,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: _isLoading
                  ? const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _filteredClientes.isEmpty
                      ? SliverFillRemaining(
                          hasScrollBody: false,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 80,
                                color: isDark
                                    ? Colors.grey[500]
                                    : AppColors.empleadoPrimary.withOpacity(0.5),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchController.text.isEmpty
                                    ? 'Aún no hay clientes registrados'
                                    : 'No se encontraron clientes',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 32),
                                child: Text(
                                  'Por ahora el sistema solo puede mostrar datos que estén registrados en pedidos existentes. Si no aparece información, prueba creando un pedido nuevo para ese cliente.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : SliverList.separated(
                          itemCount: _filteredClientes.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final cliente = _filteredClientes[index];
                            final nombre = '${cliente['nombre'] ?? ''} ${cliente['apellido'] ?? ''}'.trim();
                            return InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => EmpleadoClienteDetalleScreen(
                                      clienteId: cliente['id'],
                                      clienteNombre: nombre,
                                      clienteEmail: cliente['email'],
                                      clienteTelefono: cliente['telefono'],
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.empleadoCard
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.empleadoBorder
                                        : AppColors.divider,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.empleadoPrimary.withOpacity(0.2)
                                            : AppColors.empleadoPrimary.withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.person,
                                        size: 26,
                                        color: AppColors.empleadoPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            nombre,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: isDark
                                                  ? Colors.white
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          if (cliente['email'] != null)
                                            Text(
                                              cliente['email'],
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: isDark
                                                    ? Colors.grey[400]
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          if (cliente['telefono'] != null)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 4),
                                              child: Text(
                                                cliente['telefono'],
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
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.chevron_right,
                                      color: isDark
                                          ? Colors.grey[500]
                                          : AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}
