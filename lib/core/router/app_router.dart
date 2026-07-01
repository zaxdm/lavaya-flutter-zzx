// core/router/app_router.dart
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/email_verification_screen.dart';
import '../../features/auth/screens/empleado_login_screen.dart';
import '../../features/auth/screens/admin_login_screen.dart';
// Cliente
import '../../features/home/screens/home_screen.dart';
import '../../features/pedido/screens/seleccionar_direccion_screen.dart';
import '../../features/pedido/screens/seleccionar_prendas_screen.dart';
import '../../features/pedido/screens/programar_recojo_screen.dart';
import '../../features/pedido/screens/resumen_pedido_screen.dart';
import '../../features/tracking/screens/tracking_screen.dart';
import '../../features/pagos/screens/pago_screen.dart';
import '../../features/historial/screens/historial_screen.dart';
import '../../features/historial/screens/detalle_pedido_screen.dart';
import '../../features/fidelizacion/screens/fidelizacion_screen.dart';
import '../../features/perfil/screens/perfil_screen.dart';
import '../../features/perfil/screens/editar_perfil_screen.dart';
import '../../features/perfil/screens/mis_direcciones_screen.dart';
import '../../shared/widgets/main_shell.dart';
import '../../features/chatbot/screens/chatbot_screen.dart';
// Repartidor
import '../../features/repartidor/screens/repartidor_shell.dart';
// Empleado
import '../../features/empleado/screens/empleado_shell.dart';
import '../../features/empleado/screens/empleado_pedido_detalle_screen.dart';
// Admin
import '../../features/admin/screens/admin_shell.dart';

String _homeForRole(String rol) => switch (rol) {
  'REPARTIDOR' => '/repartidor',
  'EMPLEADO'   => '/empleado',
  'ADMIN'      => '/admin',
  _            => '/home',
};

// ── ChangeNotifier que escucha al authStateProvider ──────────
// Permite que GoRouter reaccione a cambios de auth SIN recrearse.
class _AuthNotifier extends ChangeNotifier {
  _AuthNotifier(this._ref) {
    // Escuchar cambios del authStateProvider y notificar al router
    _ref.listen<AsyncValue<AuthState>>(authStateProvider, (_, __) {
      notifyListeners();
    });
  }
  final Ref _ref;
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthNotifier(ref);

  // El router se crea UNA SOLA VEZ y usa refreshListenable
  // en lugar de recrearse en cada cambio de auth.
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,

    redirect: (context, state) {
      final authState   = ref.read(authStateProvider);
      final authLoading = authState.isLoading;
      final auth        = authState.valueOrNull;
      final path        = state.matchedLocation;

      // Mientras carga, no redirigir
      if (authLoading) return null;

      final isLoggedIn = auth?.isAuthenticated ?? false;

      // Rutas especiales de móvil
      if (path == '/splash' || path == '/onboarding') {
        if (kIsWeb) return isLoggedIn ? _homeForRole(auth!.user!.rol) : '/login';
        return null;
      }

      final publicRoutes = ['/login', '/register', '/forgot-password'];
      final isPublic = publicRoutes.contains(path) || path.startsWith('/verificar-email');

      // Sin sesión y en ruta protegida → login
      if (!isLoggedIn && !isPublic) return '/login';

      // Con sesión en ruta pública → home del rol
      if (isLoggedIn && isPublic) {
        return _homeForRole(auth!.user!.rol);
      }

      // Protección cruzada entre portales
      if (isLoggedIn && auth?.user != null) {
        final rol = auth!.user!.rol;
        if (rol == 'CLIENTE' &&
            (path.startsWith('/repartidor') ||
             path.startsWith('/empleado') ||
             path.startsWith('/admin'))) {
          return '/home';
        }
        if (rol == 'REPARTIDOR' &&
            (path.startsWith('/empleado') || path.startsWith('/admin'))) {
          return '/repartidor';
        }
        if (rol == 'EMPLEADO' && path.startsWith('/admin')) {
          return '/empleado';
        }
      }

      return null;
    },

    routes: [
      // ─── Auth ──────────────────────────────────────────────────
      GoRoute(path: '/splash',     builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login',      builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register',   builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(
        path: '/verificar-email',
        builder: (_, state) {
          final email = state.uri.queryParameters['email'] ?? '';
          return EmailVerificationScreen(email: email);
        },
      ),
      GoRoute(path: '/login/empleado', builder: (_, _) => const EmpleadoLoginScreen()),
      GoRoute(path: '/login/admin', builder: (_, _) => const AdminLoginScreen()),

      // ─── Portal Cliente ────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home',         builder: (_, _) => const HomeScreen()),
          GoRoute(path: '/historial',    builder: (_, _) => const HistorialScreen()),
          GoRoute(path: '/fidelizacion', builder: (_, _) => const FidelizacionScreen()),
          GoRoute(path: '/perfil',       builder: (_, _) => const PerfilScreen()),
        ],
      ),
      GoRoute(path: '/pedido/direccion', builder: (_, _) => const SeleccionarDireccionScreen()),
      GoRoute(path: '/pedido/prendas',   builder: (_, _) => const SeleccionarPrendasScreen()),
      GoRoute(path: '/pedido/programar', builder: (_, _) => const ProgramarRecojoScreen()),
      GoRoute(path: '/pedido/resumen',   builder: (_, _) => const ResumenPedidoScreen()),
      GoRoute(
        path: '/tracking/:pedidoId',
        builder: (_, state) => TrackingScreen(pedidoId: state.pathParameters['pedidoId']!),
      ),
      GoRoute(
        path: '/pago/:pedidoId',
        builder: (_, state) => PagoScreen(pedidoId: state.pathParameters['pedidoId']!),
      ),
      GoRoute(
        path: '/historial/:pedidoId',
        builder: (_, state) => DetallePedidoScreen(pedidoId: state.pathParameters['pedidoId']!),
      ),
      GoRoute(path: '/perfil/editar',      builder: (_, _) => const EditarPerfilScreen()),
      GoRoute(path: '/perfil/direcciones', builder: (_, _) => const MisDireccionesScreen()),
      GoRoute(path: '/chatbot',            builder: (_, _) => const ChatbotScreen()),

      // ─── Portal Repartidor ─────────────────────────────────────
      GoRoute(path: '/repartidor', builder: (_, _) => const RepartidorShell()),

      // ─── Portal Empleado ───────────────────────────────────────
      GoRoute(path: '/empleado', builder: (_, _) => const EmpleadoShell()),
      GoRoute(
        path: '/empleado/pedidos/:id',
        builder: (_, state) => EmpleadoPedidoDetalleScreen(pedidoId: state.pathParameters['id']!),
      ),

      // ─── Portal Admin ──────────────────────────────────────────
      GoRoute(path: '/admin', builder: (_, _) => const AdminShell()),
    ],
  );

  // Limpiar el notifier cuando el provider se destruye
  ref.onDispose(() => notifier.dispose());

  return router;
});
