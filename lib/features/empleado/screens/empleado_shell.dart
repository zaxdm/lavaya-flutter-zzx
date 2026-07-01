// features/empleado/screens/empleado_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import 'empleado_dashboard_screen.dart';
import 'empleado_pedidos_screen.dart';
import 'empleado_nuevo_pedido_screen.dart';
import 'empleado_clientes_screen.dart';
import 'empleado_membresias_screen.dart';
import 'empleado_catalogo_screen.dart';
import 'empleado_cuenta_screen.dart';

// Índices del bottom nav móvil (sin Membresías):
// 0 = Dashboard, 1 = Pedidos, 2 = [FAB Nuevo], 3 = Clientes, 4 = Mi cuenta
// La pantalla "Catálogo" sigue accesible desde el sidebar desktop
// La pantalla "Membresías" se accede desde el detalle de cliente

class EmpleadoShell extends ConsumerStatefulWidget {
  const EmpleadoShell({super.key});

  @override
  ConsumerState<EmpleadoShell> createState() => _EmpleadoShellState();
}

class _EmpleadoShellState extends ConsumerState<EmpleadoShell> {
  // Índice de la pantalla principal (para bottom nav / sidebar)
  // 0=Dashboard 1=Pedidos 2=NuevoPedido 3=Catálogo 4=MiCuenta
  // 5=Clientes (tab en bottom nav móvil y sidebar desktop)
  // 6=Membresías (sólo desktop sidebar)
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    EmpleadoDashboardScreen(),   // 0
    EmpleadoPedidosScreen(),     // 1
    EmpleadoNuevoPedidoScreen(), // 2
    EmpleadoCatalogoScreen(),    // 3
    EmpleadoCuentaScreen(),      // 4
    EmpleadoClientesScreen(),    // 5 – acceso desde top-left (móvil) / sidebar (desktop)
    EmpleadoMembresiasScreen(),  // 6 – sólo sidebar desktop
  ];

  // Items del bottom nav móvil: Dashboard | Pedidos | [FAB] | Clientes | Mi cuenta
  static const List<Map<String, dynamic>> _bottomItems = [
    {'label': 'Dashboard',  'icon': Icons.dashboard_outlined,  'activeIcon': Icons.dashboard},
    {'label': 'Pedidos',    'icon': Icons.shopping_bag_outlined,'activeIcon': Icons.shopping_bag},
    // índice 2 = hueco para el FAB central (no se renderiza como tab normal)
    {'label': 'Clientes',   'icon': Icons.people_outline,       'activeIcon': Icons.people},
    {'label': 'Mi cuenta',  'icon': Icons.person_outline,       'activeIcon': Icons.person},
  ];

  // Items del sidebar desktop (incluye Clientes y Membresías)
  static const List<Map<String, dynamic>> _sidebarItems = [
    {'label': 'Dashboard',      'icon': Icons.dashboard_outlined,       'activeIcon': Icons.dashboard,           'screenIdx': 0},
    {'label': 'Pedidos activos','icon': Icons.shopping_bag_outlined,    'activeIcon': Icons.shopping_bag,         'screenIdx': 1},
    {'label': 'Nuevo pedido',   'icon': Icons.add_circle_outline,       'activeIcon': Icons.add_circle,           'screenIdx': 2, 'highlight': true},
    {'label': 'Clientes',       'icon': Icons.people_outline,           'activeIcon': Icons.people,               'screenIdx': 5},
    {'label': 'Catálogo',       'icon': Icons.inventory_2_outlined,     'activeIcon': Icons.inventory_2,          'screenIdx': 3},
    {'label': 'Mi cuenta',      'icon': Icons.person_outline,           'activeIcon': Icons.person,               'screenIdx': 4},
  ];

  // Mapeo bottom nav index real (0,1,2,3) → screenIdx
  // El "hueco" del FAB es posición central en la barra, los tabs son:
  // navIdx: 0=Dashboard, 1=Pedidos, 2=Clientes, 3=MiCuenta
  int _bottomNavToScreen(int navIdx) {
    const map = [0, 1, 5, 4];
    return map[navIdx];
  }

  int _screenToBottomNav(int screenIdx) {
    switch (screenIdx) {
      case 0: return 0;
      case 1: return 1;
      case 5: return 2;
      case 4: return 3;
      default: return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    // Para el bottom nav mostramos índice 5 (Clientes) sin resaltar ningún tab
    final showingNuevo    = _currentIndex == 2;
    final bottomNavIndex  = !showingNuevo
        ? _screenToBottomNav(_currentIndex)
        : -1; // -1 = ninguno seleccionado (FAB activo)

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Row(
        children: [
          if (!isMobile) _buildSidebar(),
          Expanded(
            child: _screens[_currentIndex],
          ),
        ],
      ),
      // FAB central: "Nuevo pedido" – sólo en móvil
      floatingActionButton: isMobile
          ? FloatingActionButton(
              onPressed: () => setState(() => _currentIndex = 2),
              backgroundColor: showingNuevo
                  ? AppColors.empleadoPrimaryDark
                  : AppColors.empleadoPrimary,
              elevation: showingNuevo ? 0 : 6,
              shape: const CircleBorder(),
              child: Icon(
                showingNuevo ? Icons.add_circle : Icons.add_circle_outline,
                color: Colors.white,
                size: 28,
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: isMobile ? _buildBottomNavBar(bottomNavIndex) : null,
    );
  }

  Widget _buildBottomNavBar(int currentNavIndex) {
    final user = ref.watch(authStateProvider).valueOrNull?.user;

    return BottomAppBar(
      color: const Color(0xFF120A2E),
      notchMargin: 8,
      shape: const CircularNotchedRectangle(),
      child: SizedBox(
        height: 56,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Tab 0: Dashboard
            _buildNavItem(0, _bottomItems[0], currentNavIndex == 0),
            // Tab 1: Pedidos
            _buildNavItem(1, _bottomItems[1], currentNavIndex == 1),
            // Hueco central para el FAB
            const SizedBox(width: 56),
            // Tab 2 (screen 5): Clientes
            _buildNavItem(2, _bottomItems[2], currentNavIndex == 2),
            // Tab 3 (screen 4): Mi cuenta – icono de avatar
            _buildNavItemAvatar(3, user?.nombre, currentNavIndex == 3),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int navIdx, Map<String, dynamic> item, bool isActive) {
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _currentIndex = _bottomNavToScreen(navIdx)),
        borderRadius: BorderRadius.circular(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? item['activeIcon'] : item['icon'],
              color: isActive ? AppColors.empleadoPrimary : Colors.white54,
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              item['label'],
              style: TextStyle(
                fontSize: 10,
                color: isActive ? AppColors.empleadoPrimary : Colors.white54,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItemAvatar(int navIdx, String? nombre, bool isActive) {
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _currentIndex = _bottomNavToScreen(navIdx)),
        borderRadius: BorderRadius.circular(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? AppColors.empleadoPrimary
                    : Colors.white.withOpacity(0.15),
                border: isActive
                    ? Border.all(color: Colors.white, width: 1.5)
                    : null,
              ),
              child: Center(
                child: Text(
                  (nombre?.isNotEmpty == true) ? nombre![0].toUpperCase() : 'E',
                  style: TextStyle(
                    color: isActive ? Colors.white : Colors.white60,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Mi cuenta',
              style: TextStyle(
                fontSize: 10,
                color: isActive ? AppColors.empleadoPrimary : Colors.white54,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    final user = ref.watch(authStateProvider).valueOrNull?.user;

    return Container(
      width: 240,
      decoration: const BoxDecoration(
        color: Color(0xFF120A2E),
      ),
      child: Column(
        children: [
          // Avatar / perfil clickeable → Mi cuenta
          Padding(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: () => setState(() => _currentIndex = 4),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _currentIndex == 4
                      ? Colors.white.withOpacity(0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              (user?.nombre.isNotEmpty == true)
                                  ? user!.nombre[0].toUpperCase()
                                  : 'E',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.success,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: const Color(0xFF120A2E),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${user?.nombre ?? ''} ${user?.apellido ?? ''}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Empleado',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(color: Colors.white12, height: 1, thickness: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              itemCount: _sidebarItems.length,
              itemBuilder: (context, index) {
                final item = _sidebarItems[index];
                final screenIdx = item['screenIdx'] as int;
                final isActive = _currentIndex == screenIdx;
                final isHighlight = item['highlight'] == true;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: InkWell(
                    onTap: () => setState(() => _currentIndex = screenIdx),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.empleadoPrimary
                            : (isHighlight
                                ? Colors.teal.withOpacity(0.18)
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(10),
                        border: isHighlight && !isActive
                            ? Border.all(
                                color: Colors.teal.withOpacity(0.3))
                            : null,
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: AppColors.empleadoPrimary
                                      .withOpacity(0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isActive
                                ? item['activeIcon']
                                : item['icon'],
                            size: 16,
                            color: isActive
                                ? Colors.white
                                : isHighlight
                                    ? Colors.teal
                                    : Colors.white70,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item['label'],
                              style: TextStyle(
                                color: isActive
                                    ? Colors.white
                                    : isHighlight
                                        ? Colors.teal
                                        : Colors.white70,
                                fontSize: 14,
                                fontWeight: isActive
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (isHighlight && !isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.teal.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'NUEVO',
                                style: TextStyle(
                                  color: Colors.teal,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.04,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(color: Colors.white12, height: 1, thickness: 1),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: InkWell(
              onTap: () {
                ref.read(authStateProvider.notifier).logout();
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.logout, size: 16, color: Colors.white70),
                    SizedBox(width: 10),
                    Text(
                      'Cerrar sesión',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
