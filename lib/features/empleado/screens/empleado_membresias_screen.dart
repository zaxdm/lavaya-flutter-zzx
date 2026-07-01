import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

class EmpleadoMembresiasScreen extends ConsumerStatefulWidget {
  final String? clienteIdInicial;
  final String? clienteNombreInicial;
  final String? clienteEmailInicial;
  final String? clienteTelefonoInicial;

  const EmpleadoMembresiasScreen({
    super.key,
    this.clienteIdInicial,
    this.clienteNombreInicial,
    this.clienteEmailInicial,
    this.clienteTelefonoInicial,
  });

  @override
  ConsumerState<EmpleadoMembresiasScreen> createState() => _EmpleadoMembresiasScreenState();
}

class _EmpleadoMembresiasScreenState extends ConsumerState<EmpleadoMembresiasScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool _buscando = false;
  Map<String, dynamic>? _clienteSel;
  List<Map<String, dynamic>> _sugeridos = [];
  List<MembresiaModel> _membresias = [];
  bool _loadingMembresias = false;
  String? _activandoTipo;
  bool _huboCambios = false;

  static const List<Map<String, dynamic>> PLANES = [
    {
      'tipo': 'BASICO',
      'nombre': 'Básico',
      'precio': 'Gratis',
      'color': Color(0xFF64748B),
      'beneficios': ['1 punto por prenda'],
      'descuento': 0,
      'pedidosGratis': 0,
    },
    {
      'tipo': 'PREMIUM',
      'nombre': 'Premium',
      'precio': 'S/149/mes',
      'color': Color(0xFF2563EB),
      'beneficios': ['x2 puntos por prenda', '10% descuento', '3 pedidos gratis/mes'],
      'descuento': 10,
      'pedidosGratis': 3,
    },
    {
      'tipo': 'EMPRESARIAL',
      'nombre': 'Empresarial',
      'precio': 'S/499/mes',
      'color': Color(0xFF7C3AED),
      'beneficios': ['x2 puntos', '20% descuento', 'Pedidos ilimitados', 'Contrato B2B'],
      'descuento': 20,
      'pedidosGratis': 9999,
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.clienteIdInicial != null) {
      _clienteSel = {
        'id': widget.clienteIdInicial,
        'nombreCompleto': widget.clienteNombreInicial,
        'email': widget.clienteEmailInicial,
        'telefono': widget.clienteTelefonoInicial,
      };
      _searchController.text = widget.clienteNombreInicial ?? '';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _cargarMembresias(widget.clienteIdInicial!);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _buscarClientes(String q) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    if (q.trim().length < 2) {
      setState(() => _sugeridos = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _buscando = true);
      try {
        final res = await ApiService.buscarClientes(q);
        if (mounted) setState(() => _sugeridos = List<Map<String, dynamic>>.from(res));
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error buscando clientes'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _buscando = false);
      }
    });
  }

  Future<void> _cargarCliente(Map<String, dynamic> cliente) async {
    setState(() {
      _clienteSel = cliente;
      _searchController.text = _nombreCliente(cliente);
      _sugeridos = [];
    });
    await _cargarMembresias(cliente['id']);
  }

  // Soporta clientes provenientes de la búsqueda (nombre/apellido) y los
  // pasados desde el detalle de cliente (nombreCompleto).
  String _nombreCliente(Map<String, dynamic> cliente) {
    final completo = cliente['nombreCompleto'] as String?;
    if (completo != null && completo.trim().isNotEmpty) return completo.trim();
    return '${cliente['nombre'] ?? ''} ${cliente['apellido'] ?? ''}'.trim();
  }

  String _formatFecha(dynamic fecha) {
    if (fecha == null) return '—';
    final dt = fecha is DateTime ? fecha : DateTime.tryParse(fecha.toString());
    if (dt == null) return '—';
    return dt.toLocal().toString().substring(0, 10);
  }

  Future<void> _cargarMembresias(String clienteId) async {
    setState(() => _loadingMembresias = true);
    try {
      final res = await ApiService.getMembresiasCliente(clienteId);
      if (mounted) setState(() => _membresias = res);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cargando membresías: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _membresias = []);
      }
    } finally {
      if (mounted) setState(() => _loadingMembresias = false);
    }
  }

  void _limpiarSeleccion() {
    setState(() {
      _clienteSel = null;
      _membresias = [];
      _searchController.clear();
      _sugeridos = [];
    });
  }

  Future<void> _activarMembresia(String tipo) async {
    if (_clienteSel == null) return;

    final yaTieneActiva = _membresiaActiva != null;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar activación'),
        content: Text(
          yaTieneActiva
              ? 'Este cliente ya tiene una membresía ${_membresiaActiva!.tipoLabel} activa. '
                  'Al activar el plan ${_nombrePlan(tipo)} se reemplazará la membresía actual. '
                  '¿Deseas continuar?'
              : '¿Activar el plan ${_nombrePlan(tipo)} para este cliente?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Activar'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;

    setState(() => _activandoTipo = tipo);
    try {
      await ApiService.activarMembresia(_clienteSel!['id'], tipo);
      if (mounted) {
        _huboCambios = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Membresía activada correctamente'),
            backgroundColor: AppColors.success,
          ),
        );
        await _cargarMembresias(_clienteSel!['id']);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error activando membresía'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _activandoTipo = null);
    }
  }

  String _nombrePlan(String tipo) {
    final plan = PLANES.firstWhere(
      (p) => p['tipo'] == tipo,
      orElse: () => {'nombre': tipo},
    );
    return plan['nombre'] as String;
  }

  MembresiaModel? get _membresiaActiva {
    try {
      return _membresias.firstWhere((m) => m.estado == 'ACTIVA');
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final canPop = Navigator.of(context).canPop();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _huboCambios);
      },
      child: Scaffold(
        backgroundColor: isDark ? Colors.grey[900] : AppColors.surface,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: isDark
                  ? AppColors.empleadoSurface
                  : AppColors.empleadoPrimary,
              foregroundColor: Colors.white,
              automaticallyImplyLeading: false,
              leading: canPop
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context, _huboCambios),
                    )
                  : null,
              title: const Text('Membresías'),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Page Header
                    const Text(
                      'Membresías',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.empleadoPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Gestionar membresías de clientes (activar, ver estado y beneficios)',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? Colors.grey[400]
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Search Card
                    Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.empleadoCard
                            : Colors.white,
                        border: Border.all(
                          color: isDark
                              ? AppColors.empleadoBorder
                              : AppColors.divider,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.search,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : AppColors.textSecondary,
                                  size: 16,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Buscar cliente por nombre, email o teléfono',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // Search Input
                            TextFormField(
                              controller: _searchController,
                              onChanged: (value) {
                                if (_clienteSel != null) _limpiarSeleccion();
                                _buscarClientes(value);
                              },
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Escribe al menos 2 caracteres...',
                                hintStyle: TextStyle(
                                  color: isDark
                                      ? Colors.grey[400]
                                      : AppColors.textSecondary,
                                ),
                                filled: true,
                                fillColor: isDark
                                    ? AppColors.empleadoSurface
                                    : AppColors.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: isDark
                                        ? AppColors.empleadoBorder
                                        : AppColors.divider,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: isDark
                                        ? AppColors.empleadoBorder
                                        : AppColors.divider,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.empleadoPrimary,
                                    width: 2,
                                  ),
                                ),
                                suffixIcon: _buscando
                                    ? const Padding(
                                        padding: EdgeInsets.all(12),
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Suggestions List
                            if (_clienteSel == null && _sugeridos.isNotEmpty)
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.empleadoBorder
                                        : AppColors.divider,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  color: isDark
                                      ? AppColors.empleadoCard
                                      : Colors.white,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: _sugeridos.map((cliente) {
                                    return InkWell(
                                      onTap: () => _cargarCliente(cliente),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${cliente['nombre']} ${cliente['apellido']}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? Colors.white
                                                    : AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              [
                                                cliente['email'],
                                                if (cliente['telefono'] != null)
                                                  cliente['telefono']
                                              ]
                                                  .where((e) => e != null)
                                                  .join(' · '),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: isDark
                                                    ? Colors.grey[400]
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),

                            // Selected Client
                            if (_clienteSel != null)
                              Container(
                                padding: const EdgeInsets.all(16),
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
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _nombreCliente(_clienteSel!),
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark
                                                      ? Colors.white
                                                      : AppColors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _clienteSel!['email'] ?? 'Email no registrado',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isDark
                                                      ? Colors.grey[400]
                                                      : AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _clienteSel!['telefono'] ?? 'Teléfono no registrado',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isDark
                                                      ? Colors.grey[400]
                                                      : AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: _limpiarSeleccion,
                                          icon: const Icon(Icons.close),
                                          color: isDark
                                              ? Colors.grey[400]
                                              : AppColors.textSecondary,
                                          style: IconButton.styleFrom(
                                            backgroundColor:
                                                AppColors.empleadoPrimary
                                                    .withOpacity(0.08),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    // Loading or Membership Info
                                    if (_loadingMembresias)
                                      const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(20),
                                          child: CircularProgressIndicator(),
                                        ),
                                      )
                                    else if (_membresiaActiva != null)
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: AppColors.success
                                              .withOpacity(0.08),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: AppColors.success
                                                .withOpacity(0.2),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.check_circle,
                                                  color: AppColors.success,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 10),
                                                Text(
                                                  'Membresía ${_membresiaActiva!.tipoLabel} activa',
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.success,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(10),
                                                    decoration: BoxDecoration(
                                                      color: isDark
                                                          ? AppColors.empleadoCard
                                                          : Colors.white,
                                                      borderRadius:
                                                          BorderRadius.circular(8),
                                                    ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          'Descuento',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: isDark
                                                                ? Colors.grey[400]
                                                                : AppColors.textSecondary,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          '${_membresiaActiva!.descuento}%',
                                                          style: TextStyle(
                                                            fontSize: 16,
                                                            fontWeight: FontWeight.bold,
                                                            color: isDark
                                                                ? Colors.white
                                                                : AppColors.textPrimary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(10),
                                                    decoration: BoxDecoration(
                                                      color: isDark
                                                          ? AppColors.empleadoCard
                                                          : Colors.white,
                                                      borderRadius:
                                                          BorderRadius.circular(8),
                                                    ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          'Pedidos gratis',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: isDark
                                                                ? Colors.grey[400]
                                                                : AppColors.textSecondary,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          '${_membresiaActiva!.pedidosGratis}',
                                                          style: TextStyle(
                                                            fontSize: 16,
                                                            fontWeight: FontWeight.bold,
                                                            color: isDark
                                                                ? Colors.white
                                                                : AppColors.textPrimary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(10),
                                                    decoration: BoxDecoration(
                                                      color: isDark
                                                          ? AppColors.empleadoCard
                                                          : Colors.white,
                                                      borderRadius:
                                                          BorderRadius.circular(8),
                                                    ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          'Válido hasta',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: isDark
                                                                ? Colors.grey[400]
                                                                : AppColors.textSecondary,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          _formatFecha(_membresiaActiva!.fechaFin),
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            fontWeight: FontWeight.bold,
                                                            color: isDark
                                                                ? Colors.white
                                                                : AppColors.textPrimary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.empleadoCard
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: isDark
                                                ? AppColors.empleadoBorder
                                                : AppColors.divider,
                                          ),
                                        ),
                                        child: Text(
                                          'Este cliente no tiene una membresía activa. Activa una desde los planes a continuación.',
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
                          ],
                        ),
                      ),
                    ),

                    // Plans and History (only if client selected)
                    if (_clienteSel != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Column(
                          children: [
                            // Plans Card
                            Container(
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.empleadoCard
                                    : Colors.white,
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.empleadoBorder
                                      : AppColors.divider,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Planes disponibles',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.grey[400]
                                            : AppColors.textSecondary,
                                        letterSpacing: 0.05,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    LayoutBuilder(
                                      builder: (context, constraints) {
                                        if (constraints.maxWidth > 600) {
                                          return Row(
                                            children: PLANES
                                                .map((plan) => Expanded(
                                                    child: Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 6),
                                                      child: _buildPlanCard(
                                                          plan, isDark),
                                                    )))
                                                .toList(),
                                          );
                                        }
                                        return Column(
                                          children: PLANES
                                              .map((plan) =>
                                                  _buildPlanCard(plan, isDark))
                                              .toList(),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // History Card
                            if (_membresias.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 24),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.empleadoCard
                                        : Colors.white,
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.empleadoBorder
                                          : AppColors.divider,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Historial de membresías',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: isDark
                                                ? Colors.grey[400]
                                                : AppColors.textSecondary,
                                            letterSpacing: 0.05,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        ..._membresias.map((membresia) {
                                          return Padding(
                                            padding:
                                                const EdgeInsets.only(bottom: 10),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.all(14),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? AppColors.empleadoSurface
                                                    : AppColors.surface,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: isDark
                                                      ? AppColors.empleadoBorder
                                                      : AppColors.divider,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          membresia.tipoLabel,
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: isDark
                                                                ? Colors.white
                                                                : AppColors
                                                                    .textPrimary,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          '${_formatFecha(membresia.fechaInicio)} - ${_formatFecha(membresia.fechaFin)}',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: isDark
                                                                ? Colors.grey[400]
                                                                : AppColors
                                                                    .textSecondary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: membresia
                                                                  .estado ==
                                                              'ACTIVA'
                                                          ? AppColors.success
                                                              .withOpacity(0.1)
                                                          : const Color(
                                                                  0xFF64748B)
                                                              .withOpacity(0.1),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                    ),
                                                    child: Text(
                                                      membresia.estado,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: membresia
                                                                    .estado ==
                                                                'ACTIVA'
                                                            ? AppColors.success
                                                            : const Color(
                                                                0xFF64748B),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ],
                                    ),
                                  ),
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
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
      ),
    );
  }

  Widget _buildPlanCard(Map<String, dynamic> plan, bool isDark) {
    final isActive = _membresiaActiva?.tipo.name.toUpperCase() == plan['tipo'];
    final isActivandoEste = _activandoTipo == plan['tipo'];
    final hayActivacionEnCurso = _activandoTipo != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.empleadoCard : Colors.white,
          border: Border.all(
            color: isActive
                ? plan['color']
                : (isDark
                    ? AppColors.empleadoBorder
                    : AppColors.divider),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  plan['nombre'],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: plan['color'],
                  ),
                ),
                if (isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: plan['color'].withOpacity(0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'ACTIVA',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: plan['color'],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              plan['precio'],
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...plan['beneficios'].map((beneficio) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Text(
                        '✓',
                        style: TextStyle(
                            color: plan['color'], fontSize: 14),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          beneficio,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.grey[400]
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: isActive || hayActivacionEnCurso
                  ? null
                  : () => _activarMembresia(plan['tipo']),
              style: ElevatedButton.styleFrom(
                backgroundColor: isActive
                    ? plan['color'].withOpacity(0.1)
                    : Colors.transparent,
                foregroundColor: plan['color'],
                elevation: 0,
                side: BorderSide(color: plan['color'], width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                disabledBackgroundColor: plan['color'].withOpacity(0.1),
                disabledForegroundColor: plan['color'],
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isActivandoEste)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  else
                    Icon(Icons.card_giftcard, size: 14, color: plan['color']),
                  const SizedBox(width: 6),
                  Text(isActive ? 'Activa' : 'Activar'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
