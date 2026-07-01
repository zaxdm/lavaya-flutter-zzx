// core/utils/format_utils.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/models/models.dart';
import '../theme/app_theme.dart';

class FormatUtils {
  FormatUtils._();

  static const double tasaCambioPENUSD = 3.75;

  static double convertirPenAUsd(double montoPen) {
    final montoUsd = montoPen / tasaCambioPENUSD;
    return double.parse(montoUsd.toStringAsFixed(2));
  }
  
  static String currency(double amount) =>
      NumberFormat.currency(locale: 'es_PE', symbol: 'S/').format(amount);

  static String date(DateTime? d) {
    if (d == null) return '—';
    return DateFormat('dd MMM yyyy, HH:mm', 'es_PE').format(d.toLocal());
  }

  static String dateShort(DateTime? d) {
    if (d == null) return '—';
    return DateFormat('dd MMM yyyy', 'es_PE').format(d.toLocal());
  }

  static Color estadoColor(EstadoPedido e) => switch (e) {
    EstadoPedido.pendiente    => const Color(0xFFD97706),
    EstadoPedido.confirmado   => AppColors.primary,
    EstadoPedido.recolectado  => const Color(0xFF6366F1),
    EstadoPedido.enProceso    => const Color(0xFF7C3AED),
    EstadoPedido.listo        => const Color(0xFF0D9488),
    EstadoPedido.enCamino     => const Color(0xFFF97316),
    EstadoPedido.entregado    => AppColors.success,
    EstadoPedido.cancelado    => AppColors.error,
    EstadoPedido.retrasado    => const Color(0xFFDC2626), // rojo intenso — alerta
    EstadoPedido.reprogramado => const Color(0xFF0891B2), // cyan — nueva programación
  };

  static Color estadoBg(EstadoPedido e) => switch (e) {
    EstadoPedido.pendiente    => AppColors.estadoPendiente,
    EstadoPedido.confirmado   => AppColors.estadoConfirmado,
    EstadoPedido.recolectado  => AppColors.estadoRecolectado,
    EstadoPedido.enProceso    => AppColors.estadoEnProceso,
    EstadoPedido.listo        => AppColors.estadoListo,
    EstadoPedido.enCamino     => AppColors.estadoEnCamino,
    EstadoPedido.entregado    => AppColors.estadoEntregado,
    EstadoPedido.cancelado    => AppColors.estadoCancelado,
    EstadoPedido.retrasado    => const Color(0xFFFFEDED),
    EstadoPedido.reprogramado => const Color(0xFFE0F7FA),
  };
}
