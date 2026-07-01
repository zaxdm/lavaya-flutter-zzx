// features/pedido/screens/seleccionar_direccion_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../shared/widgets/map_picker_screen.dart';
import '../providers/pedido_provider.dart';

final _direccionesProvider = FutureProvider<List<DireccionModel>>(
  (ref) => ApiService.getDirecciones(),
);

class SeleccionarDireccionScreen extends ConsumerWidget {
  const SeleccionarDireccionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state            = ref.watch(nuevoPedidoProvider);
    final direccionesAsync = ref.watch(_direccionesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('¿Dónde recogemos?')),
      body: direccionesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:   (e, _) => Center(child: Text('Error: $e')),
        data:    (direcciones) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (direcciones.isEmpty) const _EmptyDirecciones()
            else ...[
              const Text('Mis direcciones',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 12),
              ...direcciones.map((d) => _DireccionTile(
                direccion:    d,
                seleccionada: state.direccion?.id == d.id,
                onTap: () {
                  ref.read(nuevoPedidoProvider.notifier).setDireccion(d);
                  context.push('/pedido/prendas');
                },
              )),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => _agregarConMapa(context, ref),
              icon:  const Icon(Icons.add_location_alt_outlined),
              label: const Text('Agregar nueva dirección'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _agregarConMapa(BuildContext context, WidgetRef ref) async {
    final result = await abrirMapaPicker(context);
    if (result == null || !context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _ConfirmarDireccionSheet(
        resultado: result,
        onSaved: (d) {
          ref.read(nuevoPedidoProvider.notifier).setDireccion(d);
          ref.invalidate(_direccionesProvider);
          Navigator.pop(sheetCtx);
          context.push('/pedido/prendas');
        },
      ),
    );
  }
}

// ── Tile de dirección existente ───────────────────────────────
class _DireccionTile extends StatelessWidget {
  final DireccionModel direccion;
  final bool seleccionada;
  final VoidCallback onTap;
  const _DireccionTile({
    required this.direccion,
    required this.seleccionada,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: seleccionada ? AppColors.primary.withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: seleccionada ? AppColors.primary : AppColors.divider,
            width: seleccionada ? 2 : 1,
          ),
        ),
        child: Row(children: [
          Icon(
            direccion.esPrincipal ? Icons.home_outlined : Icons.location_on_outlined,
            color: seleccionada ? AppColors.primary : AppColors.textSecondary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (direccion.esPrincipal)
                const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Text('Principal',
                    style: TextStyle(fontSize: 11, color: AppColors.primary,
                      fontWeight: FontWeight.w600)),
                ),
              Text(direccion.direccionCorta,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              Text(direccion.ciudad,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ],
          )),
          if (seleccionada) const Icon(Icons.check_circle, color: AppColors.primary),
        ]),
      ),
    );
  }
}

// ── Placeholder sin direcciones ───────────────────────────────
class _EmptyDirecciones extends StatelessWidget {
  const _EmptyDirecciones();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Column(children: [
      Icon(Icons.location_off_outlined, size: 48, color: AppColors.textHint),
      SizedBox(height: 12),
      Text('Aún no tienes direcciones guardadas',
        style: TextStyle(color: AppColors.textSecondary)),
    ]),
  );
}

// ── Bottom sheet: confirmar/editar campos antes de guardar ────
class _ConfirmarDireccionSheet extends StatefulWidget {
  final MapPickerResult resultado;
  final void Function(DireccionModel) onSaved;
  const _ConfirmarDireccionSheet({required this.resultado, required this.onSaved});

  @override
  State<_ConfirmarDireccionSheet> createState() => _ConfirmarDireccionSheetState();
}

class _ConfirmarDireccionSheetState extends State<_ConfirmarDireccionSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _calle;
  late final TextEditingController _numero;
  late final TextEditingController _colonia;
  late final TextEditingController _ciudad;
  late final TextEditingController _estado;
  late final TextEditingController _cp;
  bool _principal = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.resultado;
    _calle   = TextEditingController(text: r.calle);
    _numero  = TextEditingController(text: r.numero);
    _colonia = TextEditingController(text: r.colonia);
    _ciudad  = TextEditingController(text: r.ciudad);
    _estado  = TextEditingController(text: r.estado);
    _cp      = TextEditingController(text: r.codigoPostal);
  }

  @override
  void dispose() {
    for (final c in [_calle, _numero, _colonia, _ciudad, _estado, _cp]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Handle
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
            )),
            const SizedBox(height: 16),
            const Row(children: [
              Icon(Icons.location_on, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text('Confirma tu dirección',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            const Text('Revisa y completa los campos si es necesario.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 16),

            // Calle (obligatorio) + Número (obligatorio)
            Row(children: [
              Expanded(child: _tf(_calle, 'Calle *', required: true)),
              const SizedBox(width: 12),
              SizedBox(width: 80, child: _tf(_numero, 'Núm. *', required: true)),
            ]),
            const SizedBox(height: 12),

            // Distrito (obligatorio)
            _tf(_colonia, 'Distrito *', required: true),
            const SizedBox(height: 12),

            // Ciudad (obligatoria) + Departamento (opcional)
            Row(children: [
              Expanded(child: _tf(_ciudad, 'Ciudad *', required: true)),
              const SizedBox(width: 12),
              Expanded(child: _tf(_estado, 'Departamento')),
            ]),
            const SizedBox(height: 12),

            // Código postal (opcional)
            _tf(_cp, 'Código postal', type: TextInputType.number),
            const SizedBox(height: 8),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _principal,
              onChanged: (v) => setState(() => _principal = v),
              title: const Text('Establecer como principal',
                style: TextStyle(fontSize: 14)),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _guardar,
              child: _saving
                  ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                  : const Text('Guardar dirección'),
            ),
          ]),
        ),
      ),
    );
  }

  /// [required] solo valida que el campo no esté vacío.
  /// Los campos sin [required: true] son libres de dejarse en blanco.
  Widget _tf(
    TextEditingController ctrl,
    String label, {
    TextInputType type = TextInputType.text,
    bool required = false,
  }) =>
      TextFormField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(labelText: label),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null
            : null,
      );

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final estado = _estado.text.trim();
      final codigoPostal = _cp.text.trim();
      final payload = {
        'calle':        _calle.text.trim(),
        'numero':       _numero.text.trim(),
        'colonia':      _colonia.text.trim(),
        'ciudad':       _ciudad.text.trim(),
        'estado':       estado.isNotEmpty ? estado : 'N/A',
        'codigoPostal': codigoPostal.isNotEmpty ? codigoPostal : '00000',
        'latitud':      widget.resultado.latitud,
        'longitud':     widget.resultado.longitud,
        'esPrincipal':  _principal,
      };
      debugPrint('📦 Payload agregarDireccion: $payload'); // ← para ver qué se manda
      final d = await ApiService.agregarDireccion(payload);
      widget.onSaved(d);
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.userMessage)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
