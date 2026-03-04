import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class GeocodingResult {
  final String label;
  final LatLng position;

  const GeocodingResult({required this.label, required this.position});

  factory GeocodingResult.fromJson(Map<String, dynamic> json) {
    final coords = json['geometry']['coordinates'] as List<dynamic>;
    final props = json['properties'] as Map<String, dynamic>;
    final parts = [props['name'], props['state'], props['country']]
        .whereType<String>()
        .toList();
    return GeocodingResult(
      label: parts.join(', '),
      // GeoJSON coordinates are [lng, lat]
      position: LatLng(
        (coords[1] as num).toDouble(),
        (coords[0] as num).toDouble(),
      ),
    );
  }
}

class GeocodingService {
  static const _baseUrl = 'https://photon.komoot.io/api/';

  static Future<List<GeocodingResult>> search(String query) async {
    if (query.trim().isEmpty) return [];

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'q': query,
      'limit': '5',
      'lang': 'en',
    });

    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode != 200) return [];

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final features = body['features'] as List<dynamic>? ?? [];
    return features
        .map((f) => GeocodingResult.fromJson(f as Map<String, dynamic>))
        .toList();
  }
}
