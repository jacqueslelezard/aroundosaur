import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models/dinosaur_occurrence.dart';

class PaleobiodbService {
  static const _baseUrl = 'https://paleobiodb.org/data1.2/occs/list.json';

  // Converts a 100 km radius into a lat/lng bounding box and queries the
  // Paleobiology Database for Dinosauria occurrences inside it.
  static Future<List<DinosaurOccurrence>> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm = 1000,
  }) async {
    // 1 degree latitude ≈ 111.32 km; longitude degrees shrink with cos(lat).
    final dLat = radiusKm / 111.32;
    final dLng = radiusKm / (111.32 * cos(lat * pi / 180));

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'base_name': 'Dinosauria^Aves',
        'interval': 'Mesozoic',
        'pres': 'regular',
        'latmin': (lat - dLat).toStringAsFixed(4),
        'latmax': (lat + dLat).toStringAsFixed(4),
        'lngmin': (lng - dLng).toStringAsFixed(4),
        'lngmax': (lng + dLng).toStringAsFixed(4),
        'show': 'coords,ident,class',
      },
    );

    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode != 200) {
      throw Exception('PBDB API returned ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final records = body['records'] as List<dynamic>? ?? [];

    return records
        .map((r) => DinosaurOccurrence.fromJson(r as Map<String, dynamic>))
        .where(
          (o) =>
              (o.position.latitude != 0 || o.position.longitude != 0) &&
              o.family != null &&
              o.family != 'NO_FAMILY_SPECIFIED',
        )
        .toList();
  }
}
