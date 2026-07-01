import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

class EmpleadoCatalogoScreen extends ConsumerStatefulWidget {
  const EmpleadoCatalogoScreen({super.key});

  @override
  ConsumerState<EmpleadoCatalogoScreen> createState() =>
      _EmpleadoCatalogoScreenState();
}

class _EmpleadoCatalogoScreenState
    extends ConsumerState<EmpleadoCatalogoScreen> {
  List<CatalogoPrendaModel> _catalogo = [];
  bool _loading = true;
  bool _mostrarTodos = true;
  CatalogoPrendaModel? _editando;
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _precioUnitarioController = TextEditingController();
  final _precioExtraController = TextEditingController();
  bool _activo = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getCatalogoEmpleado(todos: true);
      if (mounted) {
        setState(() => _catalogo = data);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error cargando catálogo'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _abrirCrear() {
    _editando = null;
    _nombreController.clear();
    _descripcionController.clear();
    _precioUnitarioController.clear();
    _precioExtraController.clear();
    _activo = true;
    _mostrarModal();
  }

  void _abrirEditar(CatalogoPrendaModel p) {
    _editando = p;
    _nombreController.text = p.nombre;
    _descripcionController.text = p.descripcion ?? '';
    _precioUnitarioController.text = p.precioUnitario.toString();
    _precioExtraController.text = p.precioExtra.toString();
    _activo = p.activo;
    _mostrarModal();
  }

  void _mostrarModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _editando != null
                          ? 'Editar — ${_editando!.nombre}'
                          : 'Nueva prenda',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.empleadoTextPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      color: AppColors.empleadoTextSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Nombre
                TextFormField(
                  controller: _nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del tipo de prenda *',
                    hintText: 'camisa, pantalon, vestido...',
                    helperText:
                        'Se guarda en minúsculas automáticamente',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'El nombre es obligatorio';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Descripción
                TextFormField(
                  controller: _descripcionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText: 'Descripción breve...',
                  ),
                ),
                const SizedBox(height: 16),
                // Precios row
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _precioUnitarioController,
                        keyboardType: const TextInputType
                            .numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Precio base (PE) *',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'El precio base es obligatorio';
                          }
                          final num = double.tryParse(value);
                          if (num == null || num <= 0) {
                            return 'El precio base debe ser mayor a 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _precioExtraController,
                        keyboardType: const TextInputType
                            .numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Cargo extra (+10)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Preview
                if (_precioUnitarioController.text.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.empleadoSurface,
                      border:
                          Border.all(color: AppColors.empleadoBorder),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Precio normal:',
                              style: TextStyle(
                                color: AppColors.empleadoTextSecondary,
                              ),
                            ),
                            Text(
                              'S/ ${_precioUnitarioController.text}/prenda',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        if (_precioExtraController.text.isNotEmpty)
                          const SizedBox(height: 4),
                        if (_precioExtraController.text.isNotEmpty)
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Con cargo extra (+10):',
                                style: TextStyle(
                                  color: Color(0xFFd97706),
                                ),
                              ),
                              Text(
                                'S/ ${(double.tryParse(_precioUnitarioController.text) ?? 0 + (double.tryParse(_precioExtraController.text) ?? 0)).toStringAsFixed(2)}/prenda',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFd97706),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                // Toggle activo
                if (_editando != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Divider(
                        color: AppColors.empleadoBorder, height: 1),
                  ),
                if (_editando != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Prenda activa'),
                    subtitle: Text(
                      _activo
                          ? 'Visible para los clientes'
                          : 'Oculta para los clientes',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.empleadoTextSecondary,
                      ),
                    ),
                    value: _activo,
                    onChanged: (v) {
                      _activo = v;
                      setModalState(() {});
                    },
                    activeColor: AppColors.success,
                  ),
                const SizedBox(height: 24),
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12),
                          side: const BorderSide(
                              color: AppColors.empleadoBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving
                            ? null
                            : () async {
                                await _guardar();
                                if (mounted) {
                                  Navigator.pop(context);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12),
                          backgroundColor: const Color(0xFF7c3aed),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation(
                                      Colors.white),
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_editando != null
                                ? 'Guardar cambios'
                                : 'Crear prenda'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleActivo(CatalogoPrendaModel p) async {
    try {
      await ApiService.actualizarPrendaCatalogo(
        p.id,
        activo: !p.activo,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Prenda ${!p.activo ? 'activada' : 'desactivada'}'),
            backgroundColor: AppColors.success,
          ),
        );
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al cambiar estado'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_editando != null) {
        await ApiService.actualizarPrendaCatalogo(
          _editando!.id,
          nombre: _nombreController.text.toLowerCase().trim(),
          descripcion: _descripcionController.text.isEmpty
              ? null
              : _descripcionController.text.trim(),
          precioUnitario:
              double.tryParse(_precioUnitarioController.text) ?? 0,
          precioExtra:
              double.tryParse(_precioExtraController.text) ?? 0,
          activo: _activo,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Prenda actualizada'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        await ApiService.crearPrendaCatalogo(
          nombre: _nombreController.text.toLowerCase().trim(),
          descripcion: _descripcionController.text.isEmpty
              ? null
              : _descripcionController.text.trim(),
          precioUnitario:
              double.tryParse(_precioUnitarioController.text) ?? 0,
          precioExtra: double.tryParse(_precioExtraController.text),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Prenda creada'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
      if (mounted) {
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al guardar'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  List<CatalogoPrendaModel> get _visibles {
    return _mostrarTodos
        ? _catalogo
        : _catalogo.where((p) => p.activo).toList();
  }

  int get _activosCount => _catalogo.where((p) => p.activo).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: const Color(0xFF7C3AED),
            foregroundColor: Colors.white,
            title: const Text('Catálogo de prendas'),
            actions: [
              // IconButton(
              //   icon: const Icon(Icons.refresh),
              //   onPressed: _load,
              // ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Catálogo de prendas',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '$_activosCount activas · ${_catalogo.length} total',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: _abrirCrear,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Nueva prenda'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7c3aed),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Filter buttons
                  Row(
                    children: [
                      FilterChip(
                        label: const Text('Todas'),
                        selected: _mostrarTodos,
                        onSelected: (v) => setState(() => _mostrarTodos = v),
                        selectedColor: const Color(0xFF7c3aed).withOpacity(0.1),
                        checkmarkColor: const Color(0xFF7c3aed),
                        labelStyle: TextStyle(
                          color: _mostrarTodos
                              ? const Color(0xFF7c3aed)
                              : AppColors.empleadoTextSecondary,
                          fontWeight: _mostrarTodos ? FontWeight.w600 : null,
                        ),
                        side: BorderSide(
                          color: _mostrarTodos
                              ? const Color(0xFF7c3aed)
                              : AppColors.empleadoBorder,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Solo activas'),
                        selected: !_mostrarTodos,
                        onSelected: (v) => setState(() => _mostrarTodos = !v),
                        selectedColor: const Color(0xFF7c3aed).withOpacity(0.1),
                        checkmarkColor: const Color(0xFF7c3aed),
                        labelStyle: TextStyle(
                          color: !_mostrarTodos
                              ? const Color(0xFF7c3aed)
                              : AppColors.empleadoTextSecondary,
                          fontWeight: !_mostrarTodos ? FontWeight.w600 : null,
                        ),
                        side: BorderSide(
                          color: !_mostrarTodos
                              ? const Color(0xFF7c3aed)
                              : AppColors.empleadoBorder,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Info box
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7c3aed).withOpacity(0.06),
                      border: Border.all(
                        color: const Color(0xFF7c3aed).withOpacity(0.2),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.local_shipping,
                          size: 16,
                          color: Color(0xFF7c3aed),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Precio base aplica para pedidos de hasta 10 prendas. El cargo extra se suma al precio base en pedidos con más de 10 prendas.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Loading or content
                  if (_loading)
                    const Center(child: CircularProgressIndicator())
                  else if (_visibles.isEmpty)
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 60),
                          const Icon(
                            Icons.local_shipping,
                            size: 40,
                            color: AppColors.empleadoTextHint,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No hay prendas en el catálogo',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.empleadoTextHint,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _abrirCrear,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Crear primera prenda'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF7c3aed),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 24,
                        columns: const [
                          DataColumn(label: Text('Prenda')),
                          DataColumn(label: Text('Descripción')),
                          DataColumn(label: Text('Precio base')),
                          DataColumn(label: Text('Cargo +10')),
                          DataColumn(label: Text('Total +10')),
                          DataColumn(label: Text('Estado')),
                          DataColumn(label: Text('Acciones')),
                        ],
                        rows: _visibles.map((p) {
                          return DataRow(
                            color: WidgetStateProperty.resolveWith<Color?>(
                              (states) {
                                if (states.contains(WidgetState.hovered)) {
                                  return AppColors.empleadoSurface;
                                }
                                return null;
                              },
                            ),
                            cells: [
                              // Prenda
                              DataCell(
                                Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF7c3aed).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: const Icon(
                                        Icons.local_shipping,
                                        size: 16,
                                        color: Color(0xFF7c3aed),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      p.nombre,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Descripción
                              DataCell(
                                SizedBox(
                                  width: 180,
                                  child: Text(
                                    p.descripcion ?? '—',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                      fontStyle: p.descripcion == null
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                              // Precio base
                              DataCell(
                                Text(
                                  'S/ ${p.precioUnitario.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              // Cargo extra
                              DataCell(
                                Text(
                                  p.precioExtra > 0
                                      ? '+S/ ${p.precioExtra.toStringAsFixed(2)}'
                                      : '—',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: p.precioExtra > 0
                                        ? const Color(0xFFd97706)
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              // Total +10
                              DataCell(
                                p.precioExtra > 0
                                    ? Text(
                                        'S/ ${(p.precioUnitario + p.precioExtra).toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    : Text(
                                        '—',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary
                                              .withOpacity(0.4),
                                        ),
                                      ),
                              ),
                              // Estado
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.activo
                                        ? AppColors.success.withOpacity(0.1)
                                        : const Color(0xFFef4444).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    p.activo ? 'Activo' : 'Inactivo',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: p.activo
                                          ? AppColors.success
                                          : const Color(0xFFef4444),
                                    ),
                                  ),
                                ),
                              ),
                              // Acciones
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: () => _abrirEditar(p),
                                      tooltip: 'Editar',
                                      icon: const Icon(Icons.edit, size: 18),
                                      color: AppColors.textSecondary,
                                      style: IconButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _toggleActivo(p),
                                      tooltip: p.activo ? 'Desactivar' : 'Activar',
                                      icon: Icon(
                                        p.activo
                                            ? Icons.toggle_on
                                            : Icons.toggle_off,
                                        size: 24,
                                      ),
                                      color: p.activo
                                          ? AppColors.success
                                          : const Color(0xFFef4444),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Note
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFf59e0b).withOpacity(0.06),
                      border: Border.all(
                        color: const Color(0xFFf59e0b).withOpacity(0.2),
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('ℹ', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 12,
                                color: const Color(0xFF92400e),
                              ),
                              children: const [
                                TextSpan(text: 'El '),
                                TextSpan(
                                  text: 'cargo extra',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                TextSpan(
                                  text:
                                      ' se aplica automáticamente cuando un pedido supera las 10 prendas. Se suma al precio base de cada prenda.',
                                ),
                              ],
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
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioUnitarioController.dispose();
    _precioExtraController.dispose();
    super.dispose();
  }
}
