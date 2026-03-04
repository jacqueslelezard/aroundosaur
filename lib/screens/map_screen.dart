import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/dinosaur_occurrence.dart';
import '../services/geocoding_service.dart';
import '../services/paleobiodb_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapController = MapController();

  LatLng? _userLocation;
  bool _loadingLocation = true;
  String? _locationError;

  List<DinosaurOccurrence> _occurrences = [];
  bool _loadingDinos = false;
  Timer? _fetchDebounce;

  final _searchController = TextEditingController();
  List<GeocodingResult> _suggestions = [];
  Timer? _searchDebounce;

  // Same fallback centre as the original app (Bogotá area)
  static const _fallback = LatLng(4.672585, -74.059525);

  // Warm filter: reduces blue, boosts olive-green tones to echo the original palette.
  static const _tileFilter = ColorFilter.matrix([
    0.90, 0.10, 0.00, 0, 0,
    0.00, 0.90, 0.10, 0, 0,
    0.00, 0.30, 0.55, 0, 0,
    0.00, 0.00, 0.00, 1, 0,
  ]);

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  // ── Location ───────────────────────────────────────────────────────────────

  Future<void> _initLocation() async {
    setState(() {
      _loadingLocation = true;
      _locationError = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setLocationError('Please enable location services.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _setLocationError('Location permission denied.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      if (!mounted) return;
      final loc = LatLng(position.latitude, position.longitude);
      setState(() {
        _userLocation = loc;
        _loadingLocation = false;
      });
      _mapController.move(loc, 8);
      _fetchDinosaurs(loc);
    } catch (e) {
      if (!mounted) return;
      _setLocationError('Could not retrieve location.');
    }
  }

  void _setLocationError(String message) {
    if (!mounted) return;
    setState(() {
      _loadingLocation = false;
      _locationError = message;
    });
  }

  void _centerOnUser() {
    if (_userLocation != null) {
      _mapController.move(_userLocation!, _mapController.camera.zoom);
    } else {
      _initLocation();
    }
  }

  // ── Dinosaur fetching ──────────────────────────────────────────────────────

  Future<void> _fetchDinosaurs(LatLng center) async {
    setState(() => _loadingDinos = true);
    try {
      final results = await PaleobiodbService.fetchNearby(
        lat: center.latitude,
        lng: center.longitude,
      );
      if (!mounted) return;
      setState(() {
        _occurrences = results.take(50).toList();
        _loadingDinos = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingDinos = false);
    }
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMoveEnd) {
      _fetchDebounce?.cancel();
      _fetchDebounce = Timer(
        const Duration(milliseconds: 800),
        () => _fetchDinosaurs(_mapController.camera.center),
      );
    }
  }

  @override
  void dispose() {
    _fetchDebounce?.cancel();
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ── Search ─────────────────────────────────────────────────────────────────

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() => _suggestions = []);
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      final results = await GeocodingService.search(query);
      if (!mounted) return;
      setState(() => _suggestions = results);
    });
  }

  void _selectSuggestion(GeocodingResult result) {
    _searchController.clear();
    setState(() => _suggestions = []);
    FocusScope.of(context).unfocus();
    _mapController.move(result.position, 10);
    _fetchDinosaurs(result.position);
  }

  // ── Info sheet ─────────────────────────────────────────────────────────────

  void _showOccurrenceSheet(DinosaurOccurrence occ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF2d3a0a),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF9e8b6a),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  margin: const EdgeInsets.only(right: 14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF9e8b6a),
                    border: Border.all(color: const Color(0xFFd4c9a8), width: 1.5),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Image.asset(occ.iconAsset),
                ),
                Expanded(
                  child: Text(
                    occ.taxonName,
                    style: const TextStyle(
                      color: Color(0xFFd4c9a8),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (occ.order != null)
              _InfoRow(label: 'Order', value: occ.order!),
            if (occ.family != null)
              _InfoRow(label: 'Family', value: occ.family!),
            if (occ.genus != null)
              _InfoRow(label: 'Genus', value: occ.genus!),
            const SizedBox(height: 4),
            _InfoRow(
              label: 'Coordinates',
              value:
                  '${occ.position.latitude.toStringAsFixed(4)}, '
                  '${occ.position.longitude.toStringAsFixed(4)}',
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  final name = occ.genus ?? occ.taxonName.split(' ').first;
                  launchUrl(
                    Uri.parse('https://dinosaurpictures.org/$name-pictures'),
                    mode: LaunchMode.platformDefault,
                  );
                },
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFF63773d),
                  foregroundColor: const Color(0xFFd4c9a8),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Learn more', style: TextStyle(fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _userLocation ?? _fallback,
              initialZoom: 6,
              minZoom: 2,
              maxZoom: 17,
              onMapEvent: _onMapEvent,
            ),
            children: [
              ColorFiltered(
                colorFilter: _tileFilter,
                child: TileLayer(
                  urlTemplate: 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'me.eliiie.aroundosaur_flutter',
                  maxNativeZoom: 19,
                  tileProvider: CancellableNetworkTileProvider(),
                ),
              ),
              // Dinosaur occurrence pins
              MarkerLayer(
                markers: _occurrences.map((occ) {
                  return Marker(
                    point: occ.position,
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _showOccurrenceSheet(occ),
                      child: _DinoMarker(iconAsset: occ.iconAsset),
                    ),
                  );
                }).toList(),
              ),
              // User location
              if (_userLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _userLocation!,
                      width: 28,
                      height: 28,
                      child: const _UserLocationMarker(),
                    ),
                  ],
                ),
              const _Attribution(),
            ],
          ),

          // Search bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xF02d3a0a),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Color(0x661a2405), blurRadius: 8, offset: Offset(0, 2)),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(color: Color(0xFFd4c9a8), fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search a city…',
                      hintStyle: const TextStyle(color: Color(0xFF9e8b6a), fontSize: 14),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF9e8b6a), size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, color: Color(0xFF9e8b6a), size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _suggestions = []);
                                FocusScope.of(context).unfocus();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                if (_suggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xF02d3a0a),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Color(0x661a2405), blurRadius: 8, offset: Offset(0, 2)),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        color: Color(0x339e8b6a),
                        indent: 16,
                        endIndent: 16,
                      ),
                      itemBuilder: (_, i) {
                        final s = _suggestions[i];
                        return InkWell(
                          onTap: () => _selectSuggestion(s),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            child: Text(
                              s.label,
                              style: const TextStyle(color: Color(0xFFd4c9a8), fontSize: 13),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // GPS loading overlay
          if (_loadingLocation) const _LoadingOverlay(),

          // Location error banner
          if (!_loadingLocation && _locationError != null)
            _ErrorBanner(message: _locationError!, onRetry: _initLocation),

          // Dinosaur fetch indicator (top-right corner)
          if (_loadingDinos)
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xCC2d3a0a),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF9e8b6a),
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Loading fossils…',
                      style: TextStyle(color: Color(0xFFd4c9a8), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),

          // Occurrence count badge (bottom-right, above FAB)
          if (_occurrences.isNotEmpty && !_loadingDinos)
            Positioned(
              bottom: 90,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xCC2d3a0a),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_occurrences.length} fossil site${_occurrences.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: Color(0xFFd4c9a8),
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _centerOnUser,
        tooltip: 'My location',
        child: const Icon(Icons.my_location),
      ),
    );
  }
}

// ── Dinosaur pin marker ──────────────────────────────────────────────────────

class _DinoMarker extends StatelessWidget {
  const _DinoMarker({required this.iconAsset});

  final String iconAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF9e8b6a),
        border: Border.all(color: const Color(0xFFd4c9a8), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x661a2405), blurRadius: 4, offset: Offset(0, 1)),
        ],
      ),
      padding: const EdgeInsets.all(5),
      child: Image.asset(iconAsset),
    );
  }
}

// ── User location marker ─────────────────────────────────────────────────────

class _UserLocationMarker extends StatefulWidget {
  const _UserLocationMarker();

  @override
  State<_UserLocationMarker> createState() => _UserLocationMarkerState();
}

class _UserLocationMarkerState extends State<_UserLocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _pulse;

  static const _color = Color(0xFF63773d);

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.3, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _color,
          boxShadow: [
            BoxShadow(
              color: _color.withValues(alpha: _pulse.value * 0.7),
              blurRadius: 14 * _pulse.value,
              spreadRadius: 5 * _pulse.value,
            ),
          ],
        ),
        child: const Icon(Icons.circle, size: 12, color: Colors.white),
      ),
    );
  }
}

// ── Loading overlay ──────────────────────────────────────────────────────────

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xCC1a2405),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Color(0xFF63773d)),
            SizedBox(height: 20),
            Text(
              'Locating you…',
              style: TextStyle(
                color: Color(0xFFd4c9a8),
                fontSize: 16,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error banner ─────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      left: 16,
      right: 16,
      child: Material(
        color: const Color(0xFF2d3a0a),
        borderRadius: BorderRadius.circular(8),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.location_off, color: Color(0xFF9e8b6a)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Color(0xFFd4c9a8)),
                ),
              ),
              TextButton(
                onPressed: onRetry,
                child: const Text(
                  'Retry',
                  style: TextStyle(color: Color(0xFF63773d)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Map attribution ───────────────────────────────────────────────────────────

class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 6, bottom: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xCC1a2405),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Text(
            '© Carto · © OpenStreetMap contributors',
            style: TextStyle(color: Color(0xFFd4c9a8), fontSize: 9),
          ),
        ),
      ),
    );
  }
}

// ── Info row ──────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(color: Color(0xFF9e8b6a), fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Color(0xFFd4c9a8), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
