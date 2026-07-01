// features/repartidor/screens/repartidor_shell.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../providers/repartidor_provider.dart';
import 'repartidor_dashboard_screen.dart';
import 'repartidor_pedidos_screen.dart';
import 'repartidor_perfil_screen.dart';

class RepartidorShell extends ConsumerStatefulWidget {
  const RepartidorShell({super.key});
  @override
  ConsumerState<RepartidorShell> createState() => _RepartidorShellState();
}

class _RepartidorShellState extends ConsumerState<RepartidorShell>
    with WidgetsBindingObserver {
  int _tab = 0;
  StreamSubscription<String>? _fcmSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Carga inicial completa al abrir la app
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargarCompleto());
    // Escuchar notificaciones push de "pedido_listo" → solo recarga pedidos disponibles
    _fcmSub = FcmService.instance.onPedidoListo.listen((_) {
      if (!mounted) return;
      setState(() => _tab = 1); // Tab "Pedidos"
      // Solo actualiza mis pedidos porque el push indica que uno está listo
      ref.read(repartidorProvider.notifier).cargarMisPedidos();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🚚 ¡Hay un pedido listo para entrega!'),
          backgroundColor: Color(0xFF14B8A6),
          duration: Duration(seconds: 4),
        ),
      );
    });
  }

  @override
  void dispose() {
    _fcmSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Al volver al primer plano hacer carga completa (puede haber pasado cualquier cosa)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cargarCompleto();
    }
  }

  /// Carga completa — solo al iniciar o reanudar la app.
  Future<void> _cargarCompleto() async {
    if (!mounted) return;
    await ref.read(repartidorProvider.notifier).cargar();
  }

  /// Recarga solo la sección correspondiente a la tab activa.
  Future<void> _recargarTab(int tab) async {
    if (!mounted) return;
    final notifier = ref.read(repartidorProvider.notifier);
    switch (tab) {
      case 0: // Dashboard — muestra pedidos disponibles y estado
        await Future.wait([
          notifier.cargarDisponibles(),
          notifier.cargarEstado(),
        ]);
      case 1: // Pedidos — mis pedidos activos
        await notifier.cargarMisPedidos();
      case 2: // Perfil — no necesita recarga de pedidos
        await notifier.cargarEstado();
    }
  }

  void _goToTab(int index) => setState(() => _tab = index);

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(repartidorProvider).estadoActual;
    final estaInactivo = estado == EstadoRepartidor.inactivo;

    final screens = [
      RepartidorDashboardScreen(onTabChange: _goToTab),
      const RepartidorPedidosScreen(),
      const RepartidorPerfilScreen(),
    ];

    return Scaffold(
      body: Column(
        children: [
          // ─── Banner de cuenta inactiva ──────────────────────────
          if (estaInactivo)
            Material(
              color: AppColors.error,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Tu cuenta está inactiva. Contacta al administrador para reactivarla.',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                    // Botón de refresco manual
                    GestureDetector(
                      onTap: _cargarCompleto,
                      child: const Icon(Icons.refresh, color: Colors.white, size: 18),
                    ),
                  ]),
                ),
              ),
            ),

          // ─── Contenido de la tab activa ─────────────────────────
          Expanded(
            child: IndexedStack(index: _tab, children: screens),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) {
            setState(() => _tab = i);
            // Al cambiar de tab solo recarga lo que esa sección necesita
            _recargarTab(i);
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.local_shipping_outlined),
              activeIcon: Icon(Icons.local_shipping),
              label: 'Pedidos',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
