import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

class RoutingService {
  static final Dio _dio = Dio();

  static Future<List<LatLng>> getRoute(LatLng start, LatLng end) async {
    try {
      final String url =
          'http://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?geometries=geojson';
      
      final response = await _dio.get(url);

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          final geometry = data['routes'][0]['geometry']['coordinates'] as List;
          
          List<LatLng> points = geometry.map((coord) {
            // OSRM returns [longitude, latitude]
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();
          
          return points;
        }
      }
      return [];
    } catch (e) {
      print('Error fetching route: $e');
      return [];
    }
  }
}
