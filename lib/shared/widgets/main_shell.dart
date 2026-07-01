// shared/widgets/main_shell.dart — Shell con Bottom Navigation
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class MainShell extends StatelessWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _selectedIndex(BuildContext context) {
    final path = GoRouterState.of(context).matchedLocation;
    if (path.startsWith('/home'))          return 0;
    if (path.startsWith('/historial'))     return 1;
    if (path.startsWith('/fidelizacion'))  return 2;
    if (path.startsWith('/perfil'))        return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/chatbot'),
        backgroundColor: AppColors.primary,
        elevation: 4,
        tooltip: 'Asistente LavaYa',
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Text('🤖', style: TextStyle(fontSize: 24)),
            // Punto verde de "en línea"
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFF4ADE80),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex(context),
          onTap: (i) {
            switch (i) {
              case 0: context.go('/home');          break;
              case 1: context.go('/historial');     break;
              case 2: context.go('/fidelizacion');  break;
              case 3: context.go('/perfil');        break;
            }
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined),       activeIcon: Icon(Icons.home),               label: 'Inicio'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined),activeIcon: Icon(Icons.receipt_long),       label: 'Pedidos'),
            BottomNavigationBarItem(icon: Icon(Icons.star_outline),         activeIcon: Icon(Icons.star),               label: 'Puntos'),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline),       activeIcon: Icon(Icons.person),             label: 'Perfil'),
          ],
        ),
      ),
    );
  }
}
