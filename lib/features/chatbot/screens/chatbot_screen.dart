// features/chatbot/screens/chatbot_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/api_service.dart';
import 'package:go_router/go_router.dart';

// ── Modelos ──────────────────────────────────────────────────────

class ChatOption {
  final String label;
  final String value;
  const ChatOption({required this.label, required this.value});
}

class ChatMessage {
  final bool esBot;
  final String texto;
  final List<ChatOption> opciones;
  final DateTime hora;
  final String? pedidoId;

  const ChatMessage({
    required this.esBot,
    required this.texto,
    this.opciones = const [],
    required this.hora,
    this.pedidoId,
  });
}

// ── Pantalla ─────────────────────────────────────────────────────

class ChatbotScreen extends ConsumerStatefulWidget {
  const ChatbotScreen({super.key});

  @override
  ConsumerState<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends ConsumerState<ChatbotScreen> {
  final _msgs        = <ChatMessage>[];
  final _ctrl        = TextEditingController();
  final _scroll      = ScrollController();
  String? _sessionId;
  bool   _cargando   = false;
  bool   _opcsUsadas = false; // si ya se usaron las opciones del último mensaje

  @override
  void initState() {
    super.initState();
    // Mensaje de bienvenida local (sin llamada API)
    WidgetsBinding.instance.addPostFrameCallback((_) => _enviarSaludo());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ── Enviar saludo inicial ────────────────────────────────────────
  Future<void> _enviarSaludo() async {
    await _llamarBot('hola', opcion: 'hola');
  }

  // ── Llamar al backend ────────────────────────────────────────────
  Future<void> _llamarBot(String mensaje, {String? opcion}) async {
    if (_cargando) return;

    // Agregar mensaje del usuario (solo si viene de texto libre, no de opciones)
    if (opcion == null && mensaje.trim().isNotEmpty) {
      setState(() {
        _msgs.add(ChatMessage(
          esBot: false,
          texto: mensaje.trim(),
          hora: DateTime.now(),
        ));
        _opcsUsadas = true;
      });
    } else if (opcion != null) {
      // Mostrar el label de la opción como mensaje del usuario
      final lastMsg = _msgs.isNotEmpty ? _msgs.last : null;
      if (lastMsg != null && lastMsg.esBot) {
        final opt = lastMsg.opciones.where((o) => o.value == opcion).firstOrNull;
        if (opt != null) {
          setState(() {
            _msgs.add(ChatMessage(
              esBot: false,
              texto: opt.label,
              hora: DateTime.now(),
            ));
            _opcsUsadas = true;
          });
        }
      }
    }

    setState(() => _cargando = true);
    _scrollToBottom();

    try {
      final res = await ApiService.chatbotMensaje(
        sessionId: _sessionId,
        mensaje: opcion == null ? mensaje : '',
        opcion: opcion,
      );

      _sessionId = res['sessionId'] as String?;
      final text    = res['text']    as String? ?? '';
      final rawOpts = res['options'] as List?   ?? [];
      final pedidoId = res['pedidoId'] as String?;

      final opciones = rawOpts
          .map((o) => ChatOption(
                label: o['label'] as String,
                value: o['value'] as String,
              ))
          .toList();

      setState(() {
        _msgs.add(ChatMessage(
          esBot: true,
          texto: text,
          opciones: opciones,
          hora: DateTime.now(),
          pedidoId: pedidoId,
        ));
        _opcsUsadas = false;
      });

      // Si el bot devolvió un pedidoId, ofrecer navegar al historial
      if (pedidoId != null) {
        await Future.delayed(const Duration(milliseconds: 400));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('¡Pedido creado! Toca para verlo.'),
              backgroundColor: AppColors.success,
              action: SnackBarAction(
                label: 'Ver pedido',
                textColor: Colors.white,
                onPressed: () => context.push('/historial/$pedidoId'),
              ),
              duration: const Duration(seconds: 6),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _msgs.add(ChatMessage(
          esBot: true,
          texto: '❌ Ocurrió un error al conectar. Por favor intenta de nuevo.',
          opciones: [const ChatOption(label: '🔄 Reintentar', value: 'menu')],
          hora: DateTime.now(),
        ));
      });
    } finally {
      setState(() => _cargando = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 200,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _enviarTexto() {
    final texto = _ctrl.text.trim();
    if (texto.isEmpty || _cargando) return;
    _ctrl.clear();
    _llamarBot(texto);
  }

  // ── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Center(
                child: Text('🤖', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Asistente LavaYa',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Row(children: [
                  Container(
                    width: 7, height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4ADE80),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Text('En línea', style: TextStyle(fontSize: 11, color: Colors.white70)),
                ]),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── Lista de mensajes ──────────────────────────────────
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              itemCount: _msgs.length + (_cargando ? 1 : 0),
              itemBuilder: (ctx, i) {
                if (i == _msgs.length) return _buildTyping();
                return _buildMensaje(_msgs[i], i == _msgs.length - 1);
              },
            ),
          ),

          // ── Input de texto ─────────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(12, 8, 12,
                MediaQuery.of(context).padding.bottom + 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  onSubmitted: (_) => _enviarTexto(),
                  textInputAction: TextInputAction.send,
                  decoration: InputDecoration(
                    hintText: 'Escribe un mensaje...',
                    hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
                    filled: true,
                    fillColor: const Color(0xFFF5F7FA),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _enviarTexto,
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildMensaje(ChatMessage msg, bool esUltimo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment:
            msg.esBot ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          // Burbuja
          Row(
            mainAxisAlignment:
                msg.esBot ? MainAxisAlignment.start : MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (msg.esBot) ...[
                Container(
                  width: 30, height: 30,
                  margin: const EdgeInsets.only(right: 8, bottom: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Center(child: Text('🤖', style: TextStyle(fontSize: 14))),
                ),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  decoration: BoxDecoration(
                    color: msg.esBot ? Colors.white : AppColors.primary,
                    borderRadius: BorderRadius.only(
                      topLeft:     const Radius.circular(18),
                      topRight:    const Radius.circular(18),
                      bottomLeft:  Radius.circular(msg.esBot ? 4 : 18),
                      bottomRight: Radius.circular(msg.esBot ? 18 : 4),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _buildTextoFormateado(msg.texto, msg.esBot),
                ),
              ),
            ],
          ),
          // Hora
          Padding(
            padding: EdgeInsets.only(
              left: msg.esBot ? 46 : 0,
              top: 3,
            ),
            child: Text(
              '${msg.hora.hour.toString().padLeft(2, '0')}:${msg.hora.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 10, color: AppColors.textHint),
            ),
          ),
          // Opciones (chips) — solo del último mensaje bot
          if (msg.esBot && msg.opciones.isNotEmpty && esUltimo && !_opcsUsadas)
            Padding(
              padding: const EdgeInsets.only(left: 46, top: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: msg.opciones.map((opt) => _buildOpcion(opt)).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextoFormateado(String texto, bool esBot) {
    // Renderizar *negrita* de forma simple
    final spans = <TextSpan>[];
    final regex = RegExp(r'\*(.+?)\*');
    int lastEnd = 0;
    final color = esBot ? AppColors.textPrimary : Colors.white;

    for (final m in regex.allMatches(texto)) {
      if (m.start > lastEnd) {
        spans.add(TextSpan(
          text: texto.substring(lastEnd, m.start),
          style: TextStyle(fontSize: 14, color: color, height: 1.4),
        ));
      }
      spans.add(TextSpan(
        text: m.group(1),
        style: TextStyle(
          fontSize: 14,
          color: color,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
      ));
      lastEnd = m.end;
    }
    if (lastEnd < texto.length) {
      spans.add(TextSpan(
        text: texto.substring(lastEnd),
        style: TextStyle(fontSize: 14, color: color, height: 1.4),
      ));
    }

    return RichText(text: TextSpan(children: spans));
  }

  Widget _buildOpcion(ChatOption opt) {
    return GestureDetector(
      onTap: () => _llamarBot('', opcion: opt.value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          opt.label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildTyping() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 30, height: 30,
            margin: const EdgeInsets.only(right: 8, bottom: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Center(child: Text('🤖', style: TextStyle(fontSize: 14))),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const _TypingIndicator(),
          ),
        ],
      ),
    );
  }
}

// ── Indicador de escritura ────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final offset = ((_ctrl.value * 3) - i).clamp(0.0, 1.0);
            final bounce = (offset < 0.5 ? offset : 1 - offset) * 2;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 8, height: 8,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.4 + bounce * 0.6),
                shape: BoxShape.circle,
              ),
              transform: Matrix4.translationValues(0, -bounce * 5, 0),
            );
          }),
        );
      },
    );
  }
}
