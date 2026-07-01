// features/fidelizacion/screens/fidelizacion_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import 'dart:math';

// Plan configuration (matches backend constants)
const Map<String, Map<String, dynamic>> planConfig = {
  'BASICO': {
    'precio': 0.0,
    'descuento': 0.0,
    'pedidosGratis': 0,
    'beneficios': ['1 punto por prenda', 'Historial completo', 'Soporte estándar'],
    'color': AppColors.textSecondary,
  },
  'PREMIUM': {
    'precio': 149.0,
    'descuento': 10.0,
    'pedidosGratis': 3,
    'beneficios': ['x2 puntos por prenda', '10% descuento en pedidos', '3 pedidos gratis/mes', 'Soporte prioritario'],
    'color': AppColors.primary,
  },
  'EMPRESARIAL': {
    'precio': 499.0,
    'descuento': 20.0,
    'pedidosGratis': 999,
    'beneficios': ['x2 puntos', '20% descuento', 'Pedidos ilimitados', 'Contrato B2B', 'Facturación'],
    'color': Color(0xFF7C3AED),
  },
};

// Providers — públicos para poder invalidarlos desde otras pantallas
// (ej: tracking_screen cuando el pedido llega a ENTREGADO)
final puntosClienteProvider = FutureProvider<PuntosModel>((ref) => ApiService.getPuntos());
final membresiasClienteProvider = FutureProvider<List<MembresiaModel>>((ref) => ApiService.getMembresias());

class FidelizacionScreen extends ConsumerStatefulWidget {
  const FidelizacionScreen({super.key});

  @override
  ConsumerState<FidelizacionScreen> createState() => _FidelizacionScreenState();
}

class _FidelizacionScreenState extends ConsumerState<FidelizacionScreen> {
  @override
  void initState() {
    super.initState();
    // Invalidar siempre al entrar: los puntos pueden haber cambiado
    // desde la última vez que se visitó esta pantalla (pedidos entregados, canjes, etc.)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(puntosClienteProvider);
      ref.invalidate(membresiasClienteProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final puntosAsync = ref.watch(puntosClienteProvider);
    final membresiasAsync = ref.watch(membresiasClienteProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Puntos y membresías')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(puntosClienteProvider);
          ref.invalidate(membresiasClienteProvider);
          await Future.wait([
            ref.refresh(puntosClienteProvider.future),
            ref.refresh(membresiasClienteProvider.future),
          ]);
        },
        child: puntosAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (puntos) => membresiasAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (membresias) {
              final activeMembership = membresias
                  .where((m) => m.activa)
                  .toList()
                  .firstOrNull;

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (activeMembership != null) ...[
                    _ActiveMembershipCard(membresia: activeMembership),
                    const SizedBox(height: 24),
                  ],
                  _PuntosCard(puntos: puntos, membresiaActiva: activeMembership),
                  const SizedBox(height: 24),
                  const Text(
                    '¿Cómo gano puntos?',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  ...[
                    ('1 punto por prenda lavada', Icons.local_laundry_service_outlined),
                    ('x2 puntos con membresía Premium o Empresarial', Icons.upgrade_outlined),
                    ('50 puntos mínimos para canjear en tu próximo pedido', Icons.redeem_outlined),
                  ].map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Icon(item.$2, color: AppColors.warning, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(item.$1,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                    ]),
                  )),
                  const SizedBox(height: 24),
                  const Text(
                    'Membresías disponibles',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Suscríbete para obtener más beneficios y puntos extras.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  ...planConfig.entries.map((entry) {
                    final planKey = entry.key;
                    final plan = entry.value;
                    final isActive = activeMembership?.tipo.name.toUpperCase() == planKey;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _PlanCard(
                        planKey: planKey,
                        plan: plan,
                        isActive: isActive,
                        onSuscribir: () => _mostrarSuscribirDialog(planKey, plan),
                      ),
                    );
                  }),
                  const SizedBox(height: 24),
                  if (puntos.movimientos.isNotEmpty) ...[
                    const Text(
                      'Historial de puntos',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    ...puntos.movimientos.take(10).map((m) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: m.esGanado
                                ? AppColors.success.withValues(alpha: 0.1)
                                : AppColors.error.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            m.esGanado ? Icons.add_rounded : Icons.remove_rounded,
                            color: m.esGanado ? AppColors.success : AppColors.error,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m.concepto,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          Text(FormatUtils.dateShort(m.createdAt),
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ])),
                        Text(
                          m.esGanado ? '+${m.cantidad}' : '${m.cantidad}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: m.esGanado ? AppColors.success : AppColors.error,
                          ),
                        ),
                      ]),
                    )),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _mostrarCanjearDialog(BuildContext context, WidgetRef ref, int saldo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CanjearSheet(saldo: saldo, onCanjeado: () {
        ref.invalidate(puntosClienteProvider);
      }),
    );
  }

  void _mostrarSuscribirDialog(String planKey, Map<String, dynamic> plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SuscribirSheet(
        planKey: planKey,
        plan: plan,
        onSuscripcionCompletada: () {
          ref.invalidate(membresiasClienteProvider);
        },
      ),
    );
  }
}

class _ActiveMembershipCard extends StatelessWidget {
  final MembresiaModel membresia;

  const _ActiveMembershipCard({required this.membresia});

  @override
  Widget build(BuildContext context) {
    final plan = planConfig[membresia.tipo.name.toUpperCase()]!;
    final color = plan['color'] as Color;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.9),
            color,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                'Membresía ${membresia.tipoLabel}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Activa',
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${(plan['descuento'] as double).toInt()}%',
                      style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900),
                    ),
                    const Text(
                      'Descuento',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (plan['pedidosGratis'] as int) > 100 ? '∞' : '${plan['pedidosGratis']}',
                      style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900),
                    ),
                    const Text(
                      'Pedidos gratis',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Válido hasta: ${FormatUtils.date(membresia.fechaFin)}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _PuntosCard extends ConsumerWidget {
  final PuntosModel puntos;
  final MembresiaModel? membresiaActiva;

  const _PuntosCard({required this.puntos, this.membresiaActiva});

  bool get _tieneMultiplicador {
    if (membresiaActiva == null) return false;
    final tipo = membresiaActiva!.tipo.name.toUpperCase();
    return tipo == 'PREMIUM' || tipo == 'EMPRESARIAL';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
          blurRadius: 16, offset: const Offset(0, 8),
        )],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.star_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          const Text('Mis puntos', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          if (_tieneMultiplicador) ...[
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.bolt, color: Colors.white, size: 13),
                SizedBox(width: 3),
                Text('x2 activo', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ]),
            ),
          ],
        ]),
        const SizedBox(height: 12),
        Text(
          '${puntos.saldo}',
          style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900, height: 1),
        ),
        const Text(
          'puntos disponibles',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Row(children: [
          _StatChip('${puntos.totalGanados} ganados'),
          const SizedBox(width: 10),
          _StatChip('${puntos.totalCanjeados} canjeados'),
        ]),
        if (puntos.saldo >= 50) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                context.findAncestorStateOfType<_FidelizacionScreenState>()?._mostrarCanjearDialog(context, ref, puntos.saldo);
              },
              icon: const Icon(Icons.redeem, color: Colors.white, size: 18),
              label: const Text('Canjear puntos',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white60),
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  const _StatChip(this.label);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}

class _PlanCard extends StatelessWidget {
  final String planKey;
  final Map<String, dynamic> plan;
  final bool isActive;
  final VoidCallback onSuscribir;

  const _PlanCard({
    required this.planKey,
    required this.plan,
    required this.isActive,
    required this.onSuscribir,
  });

  @override
  Widget build(BuildContext context) {
    final color = plan['color'] as Color;
    final precio = plan['precio'] as double;
    final beneficios = plan['beneficios'] as List<String>;
    final nombre = planKey[0] + planKey.substring(1).toLowerCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? color : color.withValues(alpha: 0.4),
          width: isActive ? 2 : 1.5,
        ),
        boxShadow: isActive ? [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ] : [],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(
            nombre,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color),
          ),
          if (isActive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Activa',
                style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 12),
              ),
            )
          else
            Text(
              precio == 0 ? 'Gratis' : '${FormatUtils.currency(precio).replaceFirst('S/', 'S/ ')}/mes',
              style: TextStyle(fontWeight: FontWeight.w700, color: color),
            ),
        ]),
        const SizedBox(height: 10),
        ...beneficios.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [
            Icon(Icons.check_circle_outline, size: 14, color: color),
            const SizedBox(width: 6),
            Text(b, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ]),
        )),
        if (precio > 0 && !isActive) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onSuscribir,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                minimumSize: const Size(double.infinity, 40),
              ),
              child: const Text('Suscribirme'),
            ),
          ),
        ],
      ]),
    );
  }
}

class _CanjearSheet extends StatefulWidget {
  final int saldo;
  final VoidCallback onCanjeado;
  const _CanjearSheet({required this.saldo, required this.onCanjeado});

  @override
  State<_CanjearSheet> createState() => _CanjearSheetState();
}

class _CanjearSheetState extends State<_CanjearSheet> {
  int _cantidad = 50;
  bool _canjeando = false;

  int get _maxCanjear => (widget.saldo ~/ 50) * 50;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4,
          decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Row(children: [
          Icon(Icons.redeem, color: AppColors.warning, size: 22),
          SizedBox(width: 10),
          Text('Canjear puntos', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        Text(
          'Tienes ${widget.saldo} puntos. Cada 50 puntos equivalen a S/5 de descuento en tu próximo pedido.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        Row(children: [
          const Text('Puntos a canjear:', style: TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('$_cantidad pts', style: const TextStyle(
              fontWeight: FontWeight.w800, color: AppColors.warning, fontSize: 15)),
          ),
        ]),
        Slider(
          value: _cantidad.toDouble(),
          min: 50,
          max: _maxCanjear.toDouble().clamp(50, double.infinity),
          divisions: max(1, (_maxCanjear ~/ 50) - 1),
          activeColor: AppColors.warning,
          onChanged: (v) => setState(() => _cantidad = (v ~/ 50) * 50),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Descuento equivalente:', style: TextStyle(fontSize: 13)),
            Text('S/${(_cantidad / 50 * 5).toInt()}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.success)),
          ]),
        ),
        const SizedBox(height: 8),
        const Text(
          'El descuento se aplicará automáticamente en tu próximo pedido.',
          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _canjeando ? null : _canjear,
          icon: _canjeando
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.check_circle_outline),
          label: Text(_canjeando ? 'Canjeando...' : 'Canjear $_cantidad puntos'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
        ),
      ]),
    );
  }

  Future<void> _canjear() async {
    setState(() => _canjeando = true);
    try {
      await ApiService.canjearPuntos(_cantidad, '');
      if (mounted) {
        Navigator.pop(context);
        widget.onCanjeado();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡$_cantidad puntos canjeados! Aplica en tu próximo pedido.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _canjeando = false);
    }
  }
}

class _SuscribirSheet extends StatefulWidget {
  final String planKey;
  final Map<String, dynamic> plan;
  final VoidCallback onSuscripcionCompletada;

  const _SuscribirSheet({
    required this.planKey,
    required this.plan,
    required this.onSuscripcionCompletada,
  });

  @override
  State<_SuscribirSheet> createState() => _SuscribirSheetState();
}

class _SuscribirSheetState extends State<_SuscribirSheet> {
  bool _processing = false;
  bool _paypalLaunched = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.plan['color'] as Color;
    final precio = widget.plan['precio'] as double;
    final beneficios = widget.plan['beneficios'] as List<String>;
    final nombre = widget.planKey[0] + widget.planKey.substring(1).toLowerCase();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4,
          decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        Container(
          width: 60, height: 60,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.workspace_premium, color: color, size: 30),
        ),
        const SizedBox(height: 14),
        Text('Membresía $nombre',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        Text(
          precio == 0 ? 'Gratis' : '${FormatUtils.currency(precio).replaceFirst('S/', 'S/ ')}/mes',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ...beneficios.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Icon(Icons.check_circle, color: color, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(b, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary))),
          ]),
        )),
        const SizedBox(height: 20),

        if (precio > 0)
          FilledButton.icon(
            onPressed: _processing ? null : _procesarPago,
            icon: _processing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.payment),
            label: Text(_processing ? 'Procesando...' : 'Pagar con PayPal'),
            style: FilledButton.styleFrom(
              backgroundColor: color,
              padding: const EdgeInsets.symmetric(vertical: 16),
              minimumSize: const Size(double.infinity, 56),
            ),
          )
        else
          FilledButton.icon(
            onPressed: _activarGratis,
            icon: const Icon(Icons.check),
            label: const Text('Activar gratuita'),
            style: FilledButton.styleFrom(
              backgroundColor: color,
              padding: const EdgeInsets.symmetric(vertical: 16),
              minimumSize: const Size(double.infinity, 56),
            ),
          ),

        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar', style: TextStyle(color: AppColors.textSecondary)),
        ),
      ]),
    );
  }

  Future<void> _activarGratis() async {
    setState(() => _processing = true);
    try {
      final paypalConfig = await ApiService.crearOrdenPaypalMembresia(widget.planKey);
      if (mounted) {
        Navigator.pop(context);
        widget.onSuscripcionCompletada();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Membresía activada exitosamente!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _procesarPago() async {
    setState(() => _processing = true);
    try {
      // Create mock orden for PayPal (simulating what we do in React)
      // In a real app, you'd use flutter_paypal or similar here
      final paypalConfig = await ApiService.crearOrdenPaypalMembresia(widget.planKey);

      // Simulate PayPal flow for now (since we need to add Flutter PayPal package)
      // In real app, here you'd launch the PayPal UI
      await Future.delayed(const Duration(seconds: 2));

      // Mock capture (for testing)
      await ApiService.capturarPagoPaypalMembresia(
        tipo: widget.planKey,
        paypalOrderId: paypalConfig['paypalOrderId'] ?? 'mock_order',
        paypalCaptureId: paypalConfig['paypalCaptureId'] ?? 'mock_capture',
      );

      if (mounted) {
        Navigator.pop(context);
        widget.onSuscripcionCompletada();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Membresía activada exitosamente!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }
}