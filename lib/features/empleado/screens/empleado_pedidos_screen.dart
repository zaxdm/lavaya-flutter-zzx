// features/empleado/screens/empleado_pedidos_screen.dart
//
// Flujo simplificado:
//  Por recoger   = PENDIENTE / CONFIRMADO  → repartidor aún no llegó
//  En lavandería = RECOLECTADO             → llegó; empleado da 1 clic "Listo"
//  En camino     = EN_CAMINO               → repartidor entrega
//  Entregado     = ENTREGADO               → completado
//  Cancelado     = CANCELADO
//
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

// ─── Grupos visuales — 4 grupos visibles ─────────────────────
enum _Grupo { todos, porRecoger, enLavanderia, enCamino, entregado }

extension _GrupoExt on _Grupo {
  String get label => switch (this) {
    _Grupo.todos         => 'Todos',
    _Grupo.porRecoger    => 'Por recoger',
    _Grupo.enLavanderia  => 'En lavandería',
    _Grupo.enCamino      => 'En camino',
    _Grupo.entregado     => 'Entregado',
  };

  IconData get icon => switch (this) {
    _Grupo.todos         => Icons.list_alt_outlined,
    _Grupo.porRecoger    => Icons.local_shipping_outlined,
    _Grupo.enLavanderia  => Icons.local_laundry_service_outlined,
    _Grupo.enCamino      => Icons.delivery_dining_outlined,
    _Grupo.entregado     => Icons.check_circle_outline,
  };

  bool coincide(EstadoPedido e) => switch (this) {
    _Grupo.todos         => true,
    _Grupo.porRecoger    => e == EstadoPedido.pendiente || e == EstadoPedido.confirmado,
    _Grupo.enLavanderia  => e == EstadoPedido.recolectado,
    _Grupo.enCamino      => e == EstadoPedido.enCamino,
    _Grupo.entregado     => e == EstadoPedido.entregado || e == EstadoPedido.cancelado,
  };
}

// ─── Pantalla principal ───────────────────────────────────────
class EmpleadoPedidosScreen extends ConsumerStatefulWidget {
  const EmpleadoPedidosScreen({super.key});
  @override
  ConsumerState<EmpleadoPedidosScreen> createState() => _State();
}

class _State extends ConsumerState<EmpleadoPedidosScreen> {
  // ── Datos
  List<PedidoModel> _pedidos    = [];
  bool              _loading    = true;
  String?           _error;

  // ── Filtros
  _Grupo  _grupo     = _Grupo.todos;
  String? _estadoApi;          // filtro de estado pasado al backend (null = todos)
  final _searchCtrl  = TextEditingController();
  String  _query     = '';

  // Lista de estados para el PopupMenu
  static const _estadosMenu = [
    'PENDIENTE', 'CONFIRMADO', 'RECOLECTADO',
    'EN_CAMINO', 'ENTREGADO', 'CANCELADO',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _searchCtrl.addListener(() {
      final q = _searchCtrl.text.trim().toLowerCase();
      if (q != _query) setState(() => _query = q);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final p = await ApiService.getPedidosEnProceso(estado: _estadoApi);
      if (mounted) setState(() => _pedidos = p);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Filtrado local: grupo + búsqueda por texto ────────────────
  List<PedidoModel> get _filtrados {
    return _pedidos.where((p) {
      if (!_grupo.coincide(p.estado)) return false;
      if (_query.isEmpty) return true;
      final id      = p.id.toLowerCase();
      final nombre  = '${p.cliente?.nombre ?? ''} ${p.cliente?.apellido ?? ''}'.toLowerCase();
      final email   = (p.cliente?.email   ?? '').toLowerCase();
      final tel     = (p.cliente?.telefono ?? '').toLowerCase();
      return id.contains(_query) ||
             nombre.contains(_query) ||
             email.contains(_query) ||
             tel.contains(_query);
    }).toList();
  }

  int _count(_Grupo g) => _pedidos.where((p) => g.coincide(p.estado)).length;

  void _setEstadoFiltro(String? api) {
    setState(() {
      _estadoApi = api;
      // Sincronizar el chip visual con el filtro del backend
      _grupo = switch (api) {
        'PENDIENTE' || 'CONFIRMADO' => _Grupo.porRecoger,
        'RECOLECTADO'               => _Grupo.enLavanderia,
        'EN_CAMINO'                 => _Grupo.enCamino,
        'ENTREGADO' || 'CANCELADO'  => _Grupo.entregado,
        _                           => _Grupo.todos,
      };
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: const Color(0xFF7C3AED),
        title: const Text('Pedidos',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        actions: [
          // ── Filtro por estado (backend) ───────────────────────
          PopupMenuButton<String?>(
            icon: Icon(
              Icons.filter_list,
              color: _estadoApi != null ? Colors.yellowAccent : Colors.white,
            ),
            tooltip: 'Filtrar por estado',
            onSelected: _setEstadoFiltro,
            itemBuilder: (_) => [
              const PopupMenuItem<String?>(
                value: null,
                child: Text('Todos los estados'),
              ),
              ..._estadosMenu.map((e) => PopupMenuItem<String>(
                value: e,
                child: Row(children: [
                  Container(
                    width: 8, height: 8,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: FormatUtils.estadoColor(EstadoPedido.fromString(e)),
                    ),
                  ),
                  Text(EstadoPedido.fromString(e).label),
                  if (_estadoApi == e) ...[
                    const Spacer(),
                    const Icon(Icons.check, size: 16, color: AppColors.primary),
                  ],
                ]),
              )),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _load,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Buscar por ID, nombre, email, teléfono…',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: Colors.white70, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                        onPressed: () { _searchCtrl.clear(); },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.15),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Chips de grupos (filtrado local) ──────────────────
          Container(
            color: const Color(0xFF7C3AED),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: _Grupo.values.map((g) {
                  final activo = _grupo == g;
                  final n = g == _Grupo.todos
                      ? _pedidos.length
                      : _count(g);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _grupo = g;
                        // Al cambiar chip, limpiar filtro backend si no corresponde
                        if (g == _Grupo.todos) {
                          _estadoApi = null;
                        }
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: activo
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(children: [
                          Icon(g.icon, size: 13,
                              color: activo ? const Color(0xFF7C3AED) : Colors.white),
                          const SizedBox(width: 5),
                          Text(
                            g.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: activo ? const Color(0xFF7C3AED) : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: activo
                                  ? const Color(0xFF7C3AED)
                                  : Colors.white.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('$n',
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                          ),
                        ]),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // ── Pill de filtro activo ─────────────────────────────
          if (_estadoApi != null)
            Container(
              width: double.infinity,
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(children: [
                Icon(Icons.filter_alt, size: 14,
                    color: FormatUtils.estadoColor(EstadoPedido.fromString(_estadoApi!))),
                const SizedBox(width: 6),
                Text(
                  'Filtrando: ${EstadoPedido.fromString(_estadoApi!).label}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: FormatUtils.estadoColor(EstadoPedido.fromString(_estadoApi!)),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _setEstadoFiltro(null),
                  child: const Text('Limpiar',
                      style: TextStyle(fontSize: 12, color: AppColors.primary,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
            ),

          // ── Lista ─────────────────────────────────────────────
          Expanded(child: _buildLista()),
        ],
      ),
    );
  }

  Widget _buildLista() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Reintentar'),
            ),
          ]),
        ),
      );
    }

    final lista = _filtrados;

    if (lista.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.inbox_outlined, size: 52, color: AppColors.textHint),
          const SizedBox(height: 10),
          Text(
            _query.isNotEmpty
                ? 'Sin resultados para "$_query"'
                : 'Sin pedidos en "${_grupo.label}"',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: lista.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _PedidoCard(
          pedido: lista[i],
          onRefresh: _load,
        ),
      ),
    );
  }
}

// ─── Card de pedido ───────────────────────────────────────────
class _PedidoCard extends ConsumerStatefulWidget {
  final PedidoModel pedido;
  final VoidCallback onRefresh;
  const _PedidoCard({required this.pedido, required this.onRefresh});
  @override
  ConsumerState<_PedidoCard> createState() => _PedidoCardState();
}

class _PedidoCardState extends ConsumerState<_PedidoCard> {
  bool _avanzando = false;

  /// Acción del empleado: 1 solo clic "Listo" cuando la ropa llegó a la lavandería.
  /// RECOLECTADO → EN_CAMINO directo (notifica a repartidores disponibles).
  ({String label, IconData icon, Color color})? get _accion {
    return switch (widget.pedido.estado) {
      EstadoPedido.recolectado => (
        label: 'Listo — Notificar repartidores',
        icon: Icons.check_circle_outline,
        color: const Color(0xFF22C55E),
      ),
      _ => null,
    };
  }

  /// Color + label de estado para el chip de la card
  ({String label, Color color}) get _estadoChip {
    final e = widget.pedido.estado;
    return (
      label: e.label,
      color: FormatUtils.estadoColor(e),
    );
  }

  Future<void> _avanzar() async {
    setState(() => _avanzando = true);
    try {
      final res = await ApiService.avanzarPedido(widget.pedido.id);
      if (!mounted) return;
      final msg = res['mensaje'] as String? ?? 'Estado actualizado';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.success),
      );
      widget.onRefresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _avanzando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p      = widget.pedido;
    final accion = _accion;
    final chip   = _estadoChip;
    final color  = chip.color;

    return Card(
      child: InkWell(
        onTap: () => context.push('/empleado/pedidos/${p.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Column(children: [

          // ── Cabecera ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              // Ícono de estado
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.local_laundry_service_outlined,
                    color: color, size: 22),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // ID + chip estado
                  Row(children: [
                    Text('#${p.id.substring(0, 8).toUpperCase()}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14,
                            fontFamily: 'monospace')),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(chip.label,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: color)),
                    ),
                  ]),
                  const SizedBox(height: 4),

                  // Cliente + prendas
                  if (p.cliente != null)
                    Row(children: [
                      const Icon(Icons.person_outline,
                          size: 12, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${p.cliente!.nombre} ${p.cliente!.apellido}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${p.totalPrendas} prendas',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600)),
                    ]),

                  // Email del cliente
                  if (p.cliente?.email != null && p.cliente!.email!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        p.cliente!.email!,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textHint),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                  // Monto
                  if (p.pago != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        FormatUtils.currency(p.pago!.monto),
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary),
                      ),
                    ),

                  // Aviso sin repartidor
                  if ((p.estado == EstadoPedido.pendiente ||
                          p.estado == EstadoPedido.confirmado) &&
                      p.repartidorRecoleccion == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(children: const [
                        Icon(Icons.warning_amber_rounded,
                            size: 12, color: Color(0xFFF59E0B)),
                        SizedBox(width: 4),
                        Text('Sin repartidor asignado',
                            style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFFF59E0B),
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
                ]),
              ),

              // Fecha + flecha detalle
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (p.fechaRecoleccion != null) ...[
                  const Icon(Icons.schedule, size: 13, color: AppColors.textHint),
                  Text(FormatUtils.dateShort(p.fechaRecoleccion),
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textHint)),
                  const SizedBox(height: 4),
                ],
                const Icon(Icons.chevron_right,
                    size: 18, color: AppColors.textHint),
              ]),
            ]),
          ),

          // ── Botón de acción (lavandería) ──────────────────────
          if (accion != null) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _avanzando ? null : _avanzar,
                  icon: _avanzando
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Icon(accion.icon, size: 18),
                  label: Text(accion.label,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  style: FilledButton.styleFrom(
                    backgroundColor: accion.color,
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ),
            ),
          ],

          // ── Banners informativos (sin acción del empleado) ────
          if (accion == null &&
              (p.estado == EstadoPedido.pendiente ||
               p.estado == EstadoPedido.confirmado)) ...[
            const Divider(height: 1),
            _InfoBanner(
              icon: Icons.local_shipping_outlined,
              color: const Color(0xFFF59E0B),
              text: p.repartidorRecoleccion != null
                  ? 'Repartidor asignado. Esperando recolección.'
                  : 'Sin repartidor asignado. Asigna uno desde el detalle.',
            ),
          ],

          if (accion == null && p.estado == EstadoPedido.enCamino) ...[
            const Divider(height: 1),
            const _InfoBanner(
              icon: Icons.delivery_dining_outlined,
              color: Color(0xFFF97316),
              text: 'Repartidor en camino al cliente.',
            ),
          ],

          if (accion == null && p.estado == EstadoPedido.entregado) ...[
            const Divider(height: 1),
            const _InfoBanner(
              icon: Icons.check_circle_outline,
              color: AppColors.success,
              text: 'Pedido entregado correctamente.',
            ),
          ],

          if (accion == null && p.estado == EstadoPedido.cancelado) ...[
            const Divider(height: 1),
            const _InfoBanner(
              icon: Icons.cancel_outlined,
              color: AppColors.error,
              text: 'Pedido cancelado.',
            ),
          ],
        ]),
      ),
    );
  }
}

// ─── Banner informativo reutilizable ─────────────────────────
class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _InfoBanner({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.85))),
          ),
        ]),
      ),
    );
  }
}
