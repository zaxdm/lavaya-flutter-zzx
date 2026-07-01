import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/nuevo_pedido_provider.dart';
import 'paso_cliente_widget.dart';
import 'paso_entrega_widget.dart';
import 'paso_prendas_widget.dart';
import 'paso_pago_widget.dart';

class NuevoPedidoStepper extends ConsumerWidget {
  const NuevoPedidoStepper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(nuevoPedidoProvider);
    final notifier = ref.read(nuevoPedidoProvider.notifier);

    final hasEntrega = state.requiereEntrega;

    List<Step> buildSteps() {
      int idx = 0;
      final stepCliente = Step(
        title: const Text('Cliente'),
        content: const PasoClienteWidget(),
        isActive: state.pasoActual >= idx,
        state: state.pasoActual > idx ? StepState.complete : StepState.editing,
      );
      idx++;

      Step? stepEntrega;
      if (hasEntrega) {
        stepEntrega = Step(
          title: const Text('Entrega a Domicilio'),
          content: const PasoEntregaWidget(),
          isActive: state.pasoActual >= idx,
          state: state.pasoActual > idx ? StepState.complete : StepState.editing,
        );
        idx++;
      }

      final stepPrendas = Step(
        title: const Text('Prendas'),
        content: const PasoPrendasWidget(),
        isActive: state.pasoActual >= idx,
        state: state.pasoActual > idx ? StepState.complete : StepState.editing,
      );
      idx++;

      final stepPago = Step(
        title: const Text('Pago y Resumen'),
        content: const PasoPagoWidget(),
        isActive: state.pasoActual >= idx,
        state: state.pasoActual > idx ? StepState.complete : StepState.editing,
      );

      return [
        stepCliente,
        if (stepEntrega != null) stepEntrega,
        stepPrendas,
        stepPago,
      ];
    }

    final steps = buildSteps();

    // Seguridad: si por reactividad el state.pasoActual quedó desfasado (ej: apagaron entrega estando en paso 3), ajustarlo
    final safeStepIndex = state.pasoActual < steps.length ? state.pasoActual : steps.length - 1;
    if (safeStepIndex != state.pasoActual) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifier.setPaso(safeStepIndex);
      });
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: 0,
        maxHeight: double.infinity,
      ),
      child: SingleChildScrollView(
        child: Stepper(
          type: StepperType.vertical,
          currentStep: safeStepIndex,
          physics: const NeverScrollableScrollPhysics(),
          onStepTapped: (step) {
            // Permitimos volver a pasos anteriores libremente
            if (step < safeStepIndex) {
              notifier.setPaso(step);
            }
          },
          onStepContinue: () {
            final error = notifier.validarAntesDeAvanzarAlPaso(safeStepIndex, hasEntrega);
            if (error != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(error), backgroundColor: Colors.orange.shade800),
              );
              return;
            }
            if (safeStepIndex < steps.length - 1) {
              notifier.setPaso(safeStepIndex + 1);
            }
          },
          onStepCancel: () {
            if (safeStepIndex > 0) {
              notifier.setPaso(safeStepIndex - 1);
            }
          },
          controlsBuilder: (context, details) {
            final isLastStep = details.stepIndex == steps.length - 1;
            if (isLastStep) {
              return const SizedBox.shrink(); // PasoPagoWidget ya tiene su propio botón "Registrar Pedido"
            }
            return Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Row(
                children: [
                  Expanded(  // 👈 SOLUCIÓN: Envuelve el FilledButton con Expanded
                    child: FilledButton(
                      onPressed: details.onStepContinue,
                      child: const Text('Continuar'),
                    ),
                  ),
                  if (details.stepIndex > 0) ...[
                    const SizedBox(width: 12),
                    Expanded(  // 👈 SOLUCIÓN: Envuelve el TextButton con Expanded también
                      child: TextButton(
                        onPressed: details.onStepCancel,
                        child: const Text('Atrás'),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
          steps: steps,
        ),
      ),
    );
  }
}