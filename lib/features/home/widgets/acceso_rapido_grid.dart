// features/home/widgets/acceso_rapido_grid.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';

class AccesoRapidoGrid extends StatelessWidget {
  const AccesoRapidoGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      _Item('Mis pedidos',  Icons.receipt_long_outlined, AppColors.primary,             '/historial'),
      _Item('Mis puntos',   Icons.star_outline,          const Color(0xFFF59E0B),       '/fidelizacion'),
      _Item('Direcciones',  Icons.location_on_outlined,  AppColors.success,             '/perfil/direcciones'),
      _Item('Ayuda',        Icons.help_outline,           AppColors.textSecondary,       '/perfil'),
    ];
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      children: items.map((item) => GestureDetector(
        onTap: () => context.push(item.route),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: item.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(item.icon, color: item.color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(item.label, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        ]),
      )).toList(),
    );
  }
}

class _Item {
  final String label, route;
  final IconData icon;
  final Color color;
  const _Item(this.label, this.icon, this.color, this.route);
}
