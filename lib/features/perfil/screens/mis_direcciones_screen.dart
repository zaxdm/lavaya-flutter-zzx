// features/perfil/screens/mis_direcciones_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../shared/widgets/map_picker_screen.dart';

final _misDireccionesProvider = FutureProvider<List<DireccionModel>>(
  (ref) => ApiService.getDirecciones(),
);

class MisDireccionesScreen extends ConsumerWidget {
  const MisDireccionesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_misDireccionesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mis direcciones')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _agregarConMapa(context, ref),
        icon:  const Icon(Icons.add_location_alt),
        label: const Text('Nueva'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:   (e, _) => Center(child: Text('Error: $e')),
        data:    (dirs) {
          if (dirs.isEmpty) {
            return const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.location_off_outlined, size: 56, color: AppColors.textHint),
                SizedBox(height: 12),
                Text('No tienes direcciones guardadas',
                  style: TextStyle(color: AppColors.textSecondary)),
              ]),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            itemCount: dirs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final d = dirs[i];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: d.esPrincipal ? AppColors.primary : AppColors.divider,
                  ),
                ),
                child: Row(children: [
                  Icon(
                    d.esPrincipal ? Icons.home_outlined : Icons.location_on_outlined,
                    color: d.esPrincipal ? AppColors.primary : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (d.esPrincipal)
                        const Text('Principal',
                          style: TextStyle(fontSize: 11, color: AppColors.primary,
                            fontWeight: FontWeight.w600)),
                      Text(d.direccionCorta,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      Text(d.ciudad,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  )),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                    onPressed: () async {
                      try {
                        await ApiService.eliminarDireccion(d.id);
                        ref.invalidate(_misDireccionesProvider);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Dirección eliminada')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          final message = e is DioException ? e.userMessage : e.toString();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(message)),
                          );
                        }
                      }
                    },
                  ),
                ]),
              );
            },
          );
        },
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
        onSaved: () {
          Navigator.pop(sheetCtx);
          ref.invalidate(_misDireccionesProvider);
        },
      ),
    );
  }
}

// ── Bottom sheet: confirmar/editar campos antes de guardar ────
class _ConfirmarDireccionSheet extends StatefulWidget {
  final MapPickerResult resultado;
  final VoidCallback onSaved;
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
            const Text('Revisa y edita los campos si es necesario.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 16),

            Row(children: [
              Expanded(flex: 3, child: _tf(_calle, 'Calle *')),
              const SizedBox(width: 12),
              Expanded(flex: 1, child: _tf(_numero, 'Núm. *')),
            ]),
            const SizedBox(height: 12),
            _tf(_colonia, 'Distrito *'),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _tf(_ciudad, 'Ciudad *')),
              const SizedBox(width: 12),
              Expanded(child: _tf(_estado, 'Departamento *')),
            ]),
            const SizedBox(height: 12),
            _tf(_cp, 'Código postal *', type: TextInputType.number),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _principal,
              onChanged: (v) => setState(() => _principal = v),
              title: const Text('Dirección principal', style: TextStyle(fontSize: 14)),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _guardar,
              child: _saving
                  ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                  : const Text('Guardar'),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _tf(TextEditingController c, String l,
      {TextInputType type = TextInputType.text}) =>
      TextFormField(
        controller: c,
        keyboardType: type,
        decoration: InputDecoration(labelText: l),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
      );

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ApiService.agregarDireccion({
        'calle':        _calle.text.trim(),
        'numero':       _numero.text.trim(),
        'colonia':      _colonia.text.trim(),
        'ciudad':       _ciudad.text.trim(),
        'estado':       _estado.text.trim(),
        'codigoPostal': _cp.text.trim(),
        'latitud':      widget.resultado.latitud,
        'longitud':     widget.resultado.longitud,
        'esPrincipal':  _principal,
      });
      widget.onSaved();
    } catch (e) {
      if (mounted) {
        final message = e is DioException ? e.userMessage : e.toString();
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
