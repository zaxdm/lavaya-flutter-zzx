// features/pedido/screens/programar_recojo_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/pedido_provider.dart';

class ProgramarRecojoScreen extends ConsumerStatefulWidget {
  const ProgramarRecojoScreen({super.key});
  @override
  ConsumerState<ProgramarRecojoScreen> createState() => _State();
}

class _State extends ConsumerState<ProgramarRecojoScreen> {
  DateTime? _fechaSeleccionada;
  TimeOfDay? _horaInicio;
  TimeOfDay? _horaFin;
  final _notasCtrl = TextEditingController();
  String? _errorFecha;
  late final DateFormat _fmt;

  @override
  void initState() {
    super.initState();
    _fmt = DateFormat('EEEE d \'de\' MMMM', 'es_PE');
  }

  @override
  void dispose() { _notasCtrl.dispose(); super.dispose(); }

  /// Formatea TimeOfDay como "HH:MM"
  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Construye el string de franja "HH:MM-HH:MM" si ambas horas están definidas
  String? get _franjaStr {
    if (_horaInicio == null || _horaFin == null) return null;
    return '${_fmtTime(_horaInicio!)}-${_fmtTime(_horaFin!)}';
  }

  Future<void> _seleccionarFecha() async {
    final ahora = DateTime.now();
    final minDate = DateTime(ahora.year, ahora.month, ahora.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: minDate,
      firstDate: minDate,
      lastDate: ahora.add(const Duration(days: 30)),
      locale: const Locale('es', 'PE'),
      helpText: 'Selecciona fecha de recojo',
      confirmText: 'Confirmar',
      cancelText: 'Cancelar',
    );
    if (picked != null) {
      setState(() {
        _fechaSeleccionada = picked;
        _horaInicio = null;
        _horaFin = null;
        _errorFecha = null;
      });
    }
  }

  Future<void> _seleccionarHoraInicio() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _horaInicio ?? const TimeOfDay(hour: 8, minute: 0),
      helpText: 'Hora de inicio del recojo',
      confirmText: 'Confirmar',
      cancelText: 'Cancelar',
    );
    if (picked != null) setState(() { _horaInicio = picked; _errorFecha = null; });
  }

  Future<void> _seleccionarHoraFin() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _horaFin ?? const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Hora de fin del recojo',
      confirmText: 'Confirmar',
      cancelText: 'Cancelar',
    );
    if (picked != null) setState(() { _horaFin = picked; _errorFecha = null; });
  }

  void _continuar() {
    final notifier = ref.read(nuevoPedidoProvider.notifier);

    // Sin fecha → coordinar después
    if (_fechaSeleccionada == null) {
      notifier.setFechaRecoleccion(null);
      notifier.setFranjaRecoleccion(null);
      notifier.setNotas(_notasCtrl.text);
      context.push('/pedido/resumen');
      return;
    }

    // Con fecha pero sin hora inicio o fin
    if (_horaInicio == null || _horaFin == null) {
      setState(() => _errorFecha = 'Selecciona una hora de inicio y de fin para el recojo');
      return;
    }

    // Construir DateTime: inicio de la franja seleccionada
    final fecha = DateTime(
      _fechaSeleccionada!.year,
      _fechaSeleccionada!.month,
      _fechaSeleccionada!.day,
      _horaInicio!.hour,
      _horaInicio!.minute,
    );

    notifier.setFechaRecoleccion(fecha);
    notifier.setFranjaRecoleccion(_franjaStr);
    notifier.setNotas(_notasCtrl.text);
    context.push('/pedido/resumen');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Programar recojo')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ─── Encabezado ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Elige el día y la franja horaria en que recogeremos tu ropa. '
                    'Si lo dejas vacío, te contactaremos para coordinar.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ─── Selector de fecha ───────────────────────────────────
            const Text('¿Qué día?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _seleccionarFecha,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _fechaSeleccionada != null ? AppColors.primary : AppColors.divider,
                    width: _fechaSeleccionada != null ? 2 : 1,
                  ),
                  boxShadow: _fechaSeleccionada != null ? [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.1),
                        blurRadius: 8, offset: const Offset(0, 2)),
                  ] : null,
                ),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: _fechaSeleccionada != null
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.divider.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.calendar_today_outlined,
                        color: _fechaSeleccionada != null ? AppColors.primary : AppColors.textSecondary,
                        size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        _fechaSeleccionada != null
                            ? _fmt.format(_fechaSeleccionada!)
                            : 'Toca para seleccionar fecha',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: _fechaSeleccionada != null ? FontWeight.w700 : FontWeight.w400,
                          color: _fechaSeleccionada != null ? AppColors.textPrimary : AppColors.textSecondary,
                        ),
                      ),
                      if (_fechaSeleccionada != null)
                        const Text('Máx. 30 días en el futuro',
                            style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ]),
                  ),
                  if (_fechaSeleccionada != null)
                    GestureDetector(
                      onTap: () => setState(() { _fechaSeleccionada = null; _horaInicio = null; _horaFin = null; }),
                      child: const Icon(Icons.close, color: AppColors.textSecondary, size: 18),
                    )
                  else
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ]),
              ),
            ),

            // ─── Franja horaria libre ────────────────────────────────
            if (_fechaSeleccionada != null) ...[
              const SizedBox(height: 22),
              const Text('¿En qué franja horaria?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              const Text('Elige la hora de inicio y de fin del recojo',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              Row(
                children: [
                  // ── Hora inicio ──
                  Expanded(
                    child: GestureDetector(
                      onTap: _seleccionarHoraInicio,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _horaInicio != null ? AppColors.primary : AppColors.divider,
                            width: _horaInicio != null ? 2 : 1,
                          ),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Desde',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _horaInicio != null ? AppColors.primary : AppColors.textSecondary,
                              )),
                          const SizedBox(height: 4),
                          Row(children: [
                            Icon(Icons.access_time,
                                size: 16,
                                color: _horaInicio != null ? AppColors.primary : AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              _horaInicio != null ? _fmtTime(_horaInicio!) : 'HH:MM',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: _horaInicio != null ? AppColors.textPrimary : AppColors.textHint,
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('–', style: TextStyle(fontSize: 20, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
                  ),
                  // ── Hora fin ──
                  Expanded(
                    child: GestureDetector(
                      onTap: _seleccionarHoraFin,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _horaFin != null ? AppColors.primary : AppColors.divider,
                            width: _horaFin != null ? 2 : 1,
                          ),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Hasta',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _horaFin != null ? AppColors.primary : AppColors.textSecondary,
                              )),
                          const SizedBox(height: 4),
                          Row(children: [
                            Icon(Icons.access_time,
                                size: 16,
                                color: _horaFin != null ? AppColors.primary : AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              _horaFin != null ? _fmtTime(_horaFin!) : 'HH:MM',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: _horaFin != null ? AppColors.textPrimary : AppColors.textHint,
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                ],
              ),
              if (_horaInicio != null && _horaFin != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(children: [
                    const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'Franja: ${_fmtTime(_horaInicio!)} – ${_fmtTime(_horaFin!)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ]),
                ),
              ],
            ],

            // ─── Error ──────────────────────────────────────────────
            if (_errorFecha != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Row(children: [
                  const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_errorFecha!,
                      style: const TextStyle(fontSize: 13, color: AppColors.error))),
                ]),
              ),
            ],

            // ─── Notas ──────────────────────────────────────────────
            const SizedBox(height: 24),
            const Text('Instrucciones para el repartidor',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            const Text('Opcional',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 10),
            _NotasField(controller: _notasCtrl),

            const SizedBox(height: 24),

            // ─── Botones ─────────────────────────────────────────────
            FilledButton(
              onPressed: _continuar,
              child: const Text('Ver resumen del pedido'),
            ),
            if (_fechaSeleccionada != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () {
                  setState(() { _fechaSeleccionada = null; _horaInicio = null; _horaFin = null; _errorFecha = null; });
                  ref.read(nuevoPedidoProvider.notifier).setFechaRecoleccion(null);
                  ref.read(nuevoPedidoProvider.notifier).setFranjaRecoleccion(null);
                  context.push('/pedido/resumen');
                },
                child: const Text('Continuar sin fecha (coordinar después)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotasField extends StatelessWidget {
  const _NotasField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    maxLines: 3,
    maxLength: 500,
    decoration: const InputDecoration(
      hintText: 'Ej: Tocar el timbre, dejar en recepción, llamar antes...',
    ),
  );
}
