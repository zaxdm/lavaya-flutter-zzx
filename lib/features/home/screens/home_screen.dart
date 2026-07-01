// features/home/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pedido/providers/pedido_provider.dart';
import '../widgets/pedido_activo_card.dart';
import '../widgets/acceso_rapido_grid.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull?.user;
    final pedidoActivo = ref.watch(pedidoActivoProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(pedidoActivoProvider.future),
        child: CustomScrollView(
          slivers: [
            // ─── Header ───────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 160,
              floating: false,
              pinned: true,
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, Color(0xFF1D4ED8)],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Hola, ${user?.nombre ?? ''} 👋',
                                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                const SizedBox(height: 2),
                                const Text('LavaYa',
                                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                              ]),
                              CircleAvatar(
                                backgroundColor: Colors.white.withOpacity(0.2),
                                child: Text(
                                  '${user?.nombre[0] ?? ''}${user?.apellido[0] ?? ''}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── Pedido activo ─────────────────────────────────
                    pedidoActivo.when(
                      data: (pedido) => pedido != null
                          ? PedidoActivoCard(pedido: pedido)
                          : const SizedBox.shrink(),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),

                    // ─── CTA crear pedido ──────────────────────────────
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => context.push('/pedido/direccion'),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFF0EA5E9)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 12, offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('Nuevo pedido', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                              SizedBox(height: 4),
                              Text('Recogemos y entregamos tu ropa limpia', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            ]),
                          ),
                          Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 20),
                        ]),
                      ),
                    ),

                    // ─── Accesos rápidos ───────────────────────────────
                    const SizedBox(height: 28),
                    const Text('Acceso rápido',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 14),
                    const AccesoRapidoGrid(),

                    // ─── Servicios ─────────────────────────────────────
                    const SizedBox(height: 28),
                    const Text('Nuestros servicios',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 14),
                    _ServiciosSection(),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiciosSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final servicios = [
      _Servicio(
        titulo: 'Lavado y planchado',
        sub: 'Desde S/25 por prenda',
        icon: Icons.local_laundry_service,
        color: AppColors.primary,
        descripcion: 'Lavamos y planchamos toda tu ropa con cuidado profesional. '
            'El precio base es de S/25 por prenda para pedidos de hasta 10 prendas. '
            'Para pedidos mayores se aplica un cargo extra por prenda.\n\n'
            '✓ Lavado con detergente premium\n'
            '✓ Planchado incluido\n'
            '✓ Entrega en 24-48 horas\n'
            '✓ 1 punto por prenda lavada',
      ),
      _Servicio(
        titulo: 'Ropa de cama',
        sub: 'Sábanas y edredones',
        icon: Icons.bed_outlined,
        color: const Color(0xFF7C3AED),
        descripcion: 'Limpieza especializada para sábanas, fundas, edredones y cobijas. '
            'Usamos ciclos de lavado adecuados para cada tipo de tela.\n\n'
            '✓ Sábanas individuales, matrimoniales y king\n'
            '✓ Edredones y cobijas de cualquier tamaño\n'
            '✓ Secado completo incluido\n'
            '✓ Entrega doblada y embolsada',
      ),
      _Servicio(
        titulo: 'Trajes y vestidos',
        sub: 'Cuidado especial',
        icon: Icons.checkroom_outlined,
        color: AppColors.warning,
        descripcion: 'Manejo especializado para prendas delicadas que requieren cuidado extra. '
            'Revisamos las etiquetas y usamos el proceso adecuado para cada prenda.\n\n'
            '✓ Trajes de hombre y mujer\n'
            '✓ Vestidos de noche y gala\n'
            '✓ Prendas de tela delicada (seda, lino, lana)\n'
            '✓ Limpieza en seco disponible',
      ),
    ];
    return Column(
      children: servicios.map((s) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GestureDetector(
          onTap: () => _mostrarDetalle(context, s),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: const Border.fromBorderSide(BorderSide(color: AppColors.divider)),
            ),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: s.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(s.icon, color: s.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.titulo, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(s.sub, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ])),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ]),
          ),
        ),
      )).toList(),
    );
  }

  void _mostrarDetalle(BuildContext context, _Servicio s) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, ctrl) => SingleChildScrollView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Handle
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
            )),
            const SizedBox(height: 20),
            // Icono + título
            Row(children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: s.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(s.icon, color: s.color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.titulo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                Text(s.sub, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ])),
            ]),
            const SizedBox(height: 20),
            // Descripción
            Text(s.descripcion, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.6)),
            const SizedBox(height: 28),
            // CTA
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                context.push('/pedido/direccion');
              },
              icon: const Icon(Icons.local_laundry_service_outlined),
              label: const Text('Hacer un pedido ahora'),
              style: FilledButton.styleFrom(backgroundColor: s.color),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Servicio {
  final String titulo, sub, descripcion;
  final IconData icon;
  final Color color;
  const _Servicio({
    required this.titulo,
    required this.icon,
    required this.sub,
    required this.color,
    required this.descripcion,
  });
}
