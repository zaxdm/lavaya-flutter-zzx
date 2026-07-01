// shared/widgets/camera_screen.dart
//
// Pantalla de cámara nativa que corre dentro de la propia Activity de Flutter.
// Evita el problema de pérdida de estado en Android con poca RAM que ocurre
// cuando image_picker delega a una Activity externa.
//
// Uso:
//   final path = await Navigator.push<String>(
//     context,
//     MaterialPageRoute(builder: (_) => const CameraScreen()),
//   );
//   if (path != null) { /* usar el archivo */ }
//
// También hay un helper estático:
//   final path = await CameraScreen.capturar(context);

import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/theme/app_theme.dart';

class CameraScreen extends StatefulWidget {
  /// Calidad JPEG 0–100 (default 80).
  final int imageQuality;

  /// Ancho máximo en px (null = sin límite).
  final double? maxWidth;

  const CameraScreen({
    super.key,
    this.imageQuality = 80,
    this.maxWidth,
  });

  // ── Helper estático ──────────────────────────────────────────
  /// Solicita permiso, muestra la pantalla de cámara y devuelve la ruta del
  /// archivo capturado, o null si el usuario canceló o no hay permiso.
  static Future<String?> capturar(
    BuildContext context, {
    int imageQuality = 80,
    double? maxWidth,
  }) async {
    // Verificar disponibilidad de plataforma
    if (!Platform.isAndroid && !Platform.isIOS) return null;

    // Solicitar permiso de cámara
    final status = await Permission.camera.request();
    if (status.isPermanentlyDenied) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Permiso de cámara bloqueado. Actívalo en Ajustes.'),
            backgroundColor: AppColors.error,
            action: SnackBarAction(
              label: 'Ajustes',
              textColor: Colors.white,
              onPressed: openAppSettings,
            ),
          ),
        );
      }
      return null;
    }
    if (!status.isGranted) return null;

    if (!context.mounted) return null;
    return Navigator.push<String>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CameraScreen(
          imageQuality: imageQuality,
          maxWidth: maxWidth,
        ),
      ),
    );
  }

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _camIndex = 0; // 0 = trasera (preferida), 1 = delantera
  bool _ready = false;
  bool _capturando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  // Gestión del ciclo de vida — pausa/reanuda la cámara cuando la app
  // pasa a segundo plano y vuelve al frente.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      ctrl.dispose();
      _controller = null;
      if (mounted) setState(() => _ready = false);
    } else if (state == AppLifecycleState.resumed) {
      _initCamera(index: _camIndex);
    }
  }

  Future<void> _initCamera({int index = 0}) async {
    if (mounted) setState(() { _ready = false; _error = null; });
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) setState(() => _error = 'No se encontró ninguna cámara.');
        return;
      }

      // Elegir cámara según índice; si solo hay una se usa siempre esa
      _camIndex = index.clamp(0, _cameras.length - 1);

      final ctrl = CameraController(
        _cameras[_camIndex],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _controller = ctrl;
      await ctrl.initialize();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'Error al iniciar la cámara: $e');
    }
  }

  Future<void> _capturar() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _capturando) return;

    setState(() => _capturando = true);
    try {
      final xFile = await ctrl.takePicture();
      if (mounted) Navigator.pop(context, xFile.path);
    } catch (e) {
      if (mounted) {
        setState(() => _capturando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al capturar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _alternarCamara() async {
    if (_cameras.length < 2) return;
    await _controller?.dispose();
    _controller = null;
    await _initCamera(index: _camIndex == 0 ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Vista previa ─────────────────────────────────────
            if (_ready && _controller != null)
              Center(
                child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio,
                  child: CameraPreview(_controller!),
                ),
              )
            else if (_error != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.camera_alt_outlined,
                        color: Colors.white54, size: 56),
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: _initCamera,
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                      child: const Text('Reintentar'),
                    ),
                  ]),
                ),
              )
            else
              const Center(child: CircularProgressIndicator(color: Colors.white)),

            // ── Barra superior: cerrar ────────────────────────────
            Positioned(
              top: 8, left: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(context, null),
              ),
            ),

            // ── Alternar cámara (si hay más de una) ───────────────
            if (_cameras.length > 1)
              Positioned(
                top: 8, right: 8,
                child: IconButton(
                  icon: const Icon(Icons.cameraswitch_outlined,
                      color: Colors.white, size: 28),
                  onPressed: _ready ? _alternarCamara : null,
                ),
              ),

            // ── Botón de captura ──────────────────────────────────
            Positioned(
              bottom: 32,
              left: 0, right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: (_ready && !_capturando) ? _capturar : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: _capturando ? 64 : 72,
                    height: _capturando ? 64 : 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _capturando
                          ? Colors.white54
                          : Colors.white,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: _capturando
                        ? const Padding(
                            padding: EdgeInsets.all(18),
                            child: CircularProgressIndicator(
                              color: Colors.black54,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
