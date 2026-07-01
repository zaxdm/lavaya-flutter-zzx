// features/auth/screens/onboarding_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/storage/secure_storage.dart';

class _OnboardingPage {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  const _OnboardingPage({required this.icon, required this.title, required this.subtitle, required this.color});
}

const _pages = [
  _OnboardingPage(
    icon: Icons.local_laundry_service,
    title: 'Ropa limpia sin salir de casa',
    subtitle: 'Recogemos tus prendas, las lavamos y las devolvemos limpias a tu puerta.',
    color: AppColors.primary,
  ),
  _OnboardingPage(
    icon: Icons.inventory_2_outlined,
    title: 'Fácil y rápido',
    subtitle: 'Selecciona las prendas por cantidad, programa el recojo y listo. Sin pesos, sin complicaciones.',
    color: Color(0xFF7C3AED),
  ),
  _OnboardingPage(
    icon: Icons.track_changes_outlined,
    title: 'Rastrea tu pedido',
    subtitle: 'Sigue en tiempo real dónde está tu pedido y cuándo llega tu ropa limpia.',
    color: AppColors.success,
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl = PageController();
  int _current = 0;

  void _next() {
    if (_current < _pages.length - 1) {
      _ctrl.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await PreferencesService.setOnboardingDone();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_current];
    return Scaffold(
      backgroundColor: page.color,
      body: SafeArea(
        child: Column(
          children: [
            // Skip
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _finish,
                child: const Text('Saltar', style: TextStyle(color: Colors.white70, fontSize: 14)),
              ),
            ),

            // Páginas
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                onPageChanged: (i) => setState(() => _current = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 130, height: 130,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(p.icon, size: 64, color: Colors.white),
                        ),
                        const SizedBox(height: 40),
                        Text(p.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2)),
                        const SizedBox(height: 16),
                        Text(p.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, color: Colors.white.withOpacity(0.85), height: 1.5)),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Indicador + botón
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
              child: Column(
                children: [
                  SmoothPageIndicator(
                    controller: _ctrl,
                    count: _pages.length,
                    effect: const WormEffect(
                      dotHeight: 8, dotWidth: 8,
                      spacing: 8,
                      activeDotColor: Colors.white,
                      dotColor: Colors.white30,
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _next,
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: page.color),
                      child: Text(_current < _pages.length - 1 ? 'Siguiente' : 'Comenzar',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
