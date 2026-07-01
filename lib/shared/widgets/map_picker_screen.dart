// shared/widgets/map_picker_screen.dart
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_theme.dart';

class MapPickerResult {
  final double latitud;
  final double longitud;
  final String calle;
  final String numero;
  final String colonia;
  final String ciudad;
  final String estado;
  final String codigoPostal;

  const MapPickerResult({
    required this.latitud,
    required this.longitud,
    required this.calle,
    required this.numero,
    required this.colonia,
    required this.ciudad,
    required this.estado,
    required this.codigoPostal,
  });
}

class NominatimResult {
  final String displayName;
  final LatLng location;
  final Map<String, dynamic> address;
  NominatimResult({required this.displayName, required this.location, required this.address});
}

Future<MapPickerResult?> abrirMapaPicker(BuildContext context) {
  return Navigator.push<MapPickerResult>(
    context,
    MaterialPageRoute(builder: (_) => const MapPickerScreen()),
  );
}

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key});
  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  static const _defaultPos = LatLng(-12.0464, -77.0428);

  final MapController _mapCtrl = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  LatLng _mapCenter = _defaultPos;
  bool _loadingLocation = false;
  bool _geocoding = false;
  bool _initializing = true;
  bool _searching = false;
  Timer? _debounce;

  List<NominatimResult> _searchResults = [];
  String? _searchError;

  String _calle = '';
  String _numero = '';
  String _colonia = '';
  String _ciudad = '';
  String _estado = '';
  String _cp = '';
  String? _geocodingError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initUbicacion());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initUbicacion() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) { setState(() => _initializing = false); return; }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        setState(() => _initializing = false);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final newPos = LatLng(pos.latitude, pos.longitude);
      setState(() { _mapCenter = newPos; _initializing = false; });
      _moveMapTo(newPos);
      await _geocodePosition(newPos);
    } catch (_) {
      if (mounted) setState(() => _initializing = false);
    }
  }

  Future<void> _geocodePosition(LatLng pos) async {
    setState(() { _geocoding = true; _geocodingError = null; });
    try {
      final response = await Dio().get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': pos.latitude,
          'lon': pos.longitude,
          'format': 'json',
          'addressdetails': 1,
          'countrycodes': 'pe',
          'accept-language': 'es',
        },
        options: Options(
          headers: {'User-Agent': 'LavayaApp/1.0 (contacto@lavaya.com)'},
          validateStatus: (status) => status != null && status < 600,
        ),
      );

      if (response.statusCode == 200 && response.data is Map && mounted) {
        final addr = Map<String, dynamic>.from(response.data['address'] ?? {});
        final calle = addr['road']
            ?? addr['pedestrian']
            ?? addr['footway']
            ?? addr['path']
            ?? addr['cycleway']
            ?? addr['residential']
            ?? '';
        final numero = addr['house_number'] ?? '';
        final colonia = addr['suburb']
            ?? addr['neighbourhood']
            ?? addr['city_district']
            ?? addr['quarter']
            ?? addr['hamlet']
            ?? '';
        final ciudad = addr['city']
            ?? addr['town']
            ?? addr['village']
            ?? addr['municipality']
            ?? addr['county']
            ?? '';
        setState(() {
          _calle = calle.isNotEmpty ? calle : 'Calle desconocida';
          _numero = numero.isNotEmpty ? numero : 'S/N';
          _colonia = colonia.isNotEmpty ? colonia : 'Distrito desconocido';
          _ciudad = ciudad.isNotEmpty ? ciudad : 'Ciudad desconocida';
          _estado  = addr['state'] ?? 'N/A';
          _cp      = addr['postcode'] ?? '00000';
          _geocodingError = null;
        });
      } else if (mounted) {
        setState(() {
          _geocodingError = 'No se encontró dirección en Perú. Usa el buscador.';
          _calle = 'Calle desconocida';
          _numero = 'S/N';
          _colonia = 'Distrito desconocido';
          _ciudad = 'Ciudad desconocida';
          _estado = 'N/A';
          _cp = '00000';
        });
      }
    } catch (_) {
      if (mounted) setState(() {
        _geocodingError = 'Sin conexión. Usa el buscador.';
        _calle = 'Calle desconocida';
        _numero = 'S/N';
        _colonia = 'Distrito desconocido';
        _ciudad = 'Ciudad desconocida';
        _estado = 'N/A';
        _cp = '00000';
      });
    } finally {
      if (mounted) setState(() => _geocoding = false);
    }
  }

  void _updateAddressFromPlace(NominatimResult place) {
    final calle = place.address['road']
        ?? place.address['pedestrian']
        ?? place.address['footway']
        ?? place.address['path']
        ?? place.address['cycleway']
        ?? place.address['residential']
        ?? '';
    final numero = place.address['house_number'] ?? '';
    final colonia = place.address['suburb']
        ?? place.address['neighbourhood']
        ?? place.address['city_district']
        ?? place.address['quarter']
        ?? place.address['hamlet']
        ?? '';
    final ciudad = place.address['city']
        ?? place.address['town']
        ?? place.address['village']
        ?? place.address['municipality']
        ?? place.address['county']
        ?? '';
    
    setState(() {
      _mapCenter = place.location;
      _searchCtrl.text = place.displayName;
      _searchCtrl.selection = TextSelection.collapsed(offset: place.displayName.length);
      _calle = calle.isNotEmpty ? calle : 'Calle desconocida';
      _numero = numero.isNotEmpty ? numero : 'S/N';
      _colonia = colonia.isNotEmpty ? colonia : 'Distrito desconocido';
      _ciudad = ciudad.isNotEmpty ? ciudad : 'Ciudad desconocida';
      _estado  = place.address['state'] ?? 'N/A';
      _cp      = place.address['postcode'] ?? '00000';
      _searchResults  = [];
      _searchError    = null;
      _geocodingError = null;
    });
    _moveMapTo(place.location);
  }

  void _moveMapTo(LatLng position, {double zoom = 17}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mapCtrl.move(position, zoom);
    });
  }

  Future<void> _searchPlaces(String query) async {
    if (query.trim().isEmpty) {
      setState(() { _searchResults = []; _searchError = null; });
      return;
    }
    setState(() { _searching = true; _searchError = null; });
    try {
      final response = await Dio().get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'format': 'json',
          'addressdetails': 1,
          'countrycodes': 'pe',
          'limit': 6,
          'accept-language': 'es',
        },
        options: Options(headers: {'User-Agent': 'LavayaApp/1.0 (contacto@lavaya.com)'}),
      );
      final items = (response.data as List).cast<Map<String, dynamic>>();
      final results = items.map((item) {
        final lat = double.tryParse(item['lat']?.toString() ?? '') ?? 0;
        final lon = double.tryParse(item['lon']?.toString() ?? '') ?? 0;
        return NominatimResult(
          displayName: item['display_name'] ?? '',
          location: LatLng(lat, lon),
          address: Map<String, dynamic>.from(item['address'] ?? {}),
        );
      }).toList();
      if (mounted) setState(() { _searchResults = results; _searching = false; });
    } catch (_) {
      if (mounted) setState(() { _searchError = 'No se encontraron direcciones en Perú'; _searchResults = []; _searching = false; });
    }
  }

  void _onSearchTextChanged(String value) {
    setState(() { _searchError = null; _searchResults = []; });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _searchPlaces(value));
  }

  Future<void> _irUbicacionActual() async {
    setState(() => _loadingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) { _showMsg('Activa el servicio de ubicación.'); return; }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) { _showMsg('Permiso denegado.'); return; }
      }
      if (permission == LocationPermission.deniedForever) {
        _showMsg('Permiso denegado permanentemente. Actívalo en Configuración.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final newPos = LatLng(pos.latitude, pos.longitude);
      setState(() { _mapCenter = newPos; _searchCtrl.clear(); _searchResults = []; _searchError = null; });
      _moveMapTo(newPos);
      await _geocodePosition(newPos);
    } catch (e) {
      _showMsg('No se pudo obtener la ubicación.');
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _confirmar() {
    // Solo ciudad es obligatoria para confirmar
    if (_ciudad.trim().isEmpty) {
      _showMsg('Mueve el mapa o busca una dirección primero.');
      return;
    }
    Navigator.pop(context, MapPickerResult(
      latitud: _mapCenter.latitude,
      longitud: _mapCenter.longitude,
      calle: _calle,
      numero: _numero,
      colonia: _colonia,
      ciudad: _ciudad,
      estado: _estado,
      codigoPostal: _cp,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return Scaffold(
        appBar: AppBar(title: const Text('Seleccionar ubicación')),
        body: const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Obteniendo tu ubicación...', style: TextStyle(color: AppColors.textSecondary)),
          ]),
        ),
      );
    }

    final direccionTexto = [
      if (_calle.isNotEmpty) '$_calle${_numero.isNotEmpty ? ' $_numero' : ''}',
      if (_colonia.isNotEmpty) _colonia,
      if (_ciudad.isNotEmpty) _ciudad,
      if (_estado.isNotEmpty) _estado,
      if (_cp.isNotEmpty) 'Código postal $_cp',
    ].join(', ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seleccionar ubicación'),
        actions: [
          if (_geocoding)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
        ],
      ),
      body: Stack(
        children: [
          // ── Mapa ──────────────────────────────────────────────
          FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: _mapCenter,
              initialZoom: 14,
              onPositionChanged: (MapCamera camera, bool hasGesture) {
                if (!hasGesture) return;
                _debounce?.cancel();
                _mapCenter = camera.center;
                _debounce = Timer(const Duration(milliseconds: 600), () {
                  _geocodePosition(_mapCenter);
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lavaya',
              ),
            ],
          ),

          // ── Pin fijo en el centro ──────────────────────────────
          const Align(
            alignment: Alignment.center,
            child: Padding(
              padding: EdgeInsets.only(bottom: 48),
              child: Icon(Icons.location_pin, size: 48, color: AppColors.primary),
            ),
          ),

          // ── Buscador ──────────────────────────────────────────
          Positioned(
            left: 16, right: 16, top: 16,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: _onSearchTextChanged,
                    decoration: InputDecoration(
                      hintText: 'Buscar dirección',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.close), onPressed: () { _searchCtrl.clear(); _searchPlaces(''); })
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  if (_searching || _searchResults.isNotEmpty || _searchError != null)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 250),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
                      ),
                      child: _searching
                          ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                          : _searchError != null
                              ? Padding(padding: const EdgeInsets.all(16), child: Text(_searchError!, style: const TextStyle(color: Colors.red)))
                              : Material(
                                  color: Colors.white,
                                  child: ListView.builder(
                                    padding: EdgeInsets.zero,
                                    shrinkWrap: true,
                                    itemCount: _searchResults.length,
                                    itemBuilder: (context, index) {
                                      final place = _searchResults[index];
                                      return ListTile(
                                        title: Text(place.displayName, maxLines: 2, overflow: TextOverflow.ellipsis),
                                        onTap: () => _updateAddressFromPlace(place),
                                      );
                                    },
                                  ),
                                ),
                    ),
                ],
              ),
            ),
          ),

          // ── Panel inferior ────────────────────────────────────
          Positioned(
            left: 16, right: 16, bottom: 20,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 18, offset: const Offset(0, 5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_geocoding)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 10),
                        Text('Obteniendo dirección...', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ]),
                    )
                  else if (_geocodingError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        const Icon(Icons.info_outline, size: 15, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_geocodingError!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
                      ]),
                    )
                  else if (direccionTexto.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Dirección seleccionada', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(direccionTexto, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: _geocoding ? null : _confirmar,
                    icon: const Icon(Icons.check),
                    label: const Text('Confirmar ubicación'),
                  ),
                ],
              ),
            ),
          ),

          // ── Botón mi ubicación ────────────────────────────────
          Positioned(
            right: 16,
            bottom: 160,
            child: FloatingActionButton.small(
              heroTag: 'my_location',
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              tooltip: 'Mi ubicación',
              onPressed: _loadingLocation ? null : _irUbicacionActual,
              child: _loadingLocation
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location),
            ),
          ),
        ],
      ),
    );
  }
}
