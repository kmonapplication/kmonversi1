import 'package:latlong2/latlong.dart';
import 'package:maps_toolkit/maps_toolkit.dart' as toolkit;

class TripRoute {
  final String origin;
  final String destination;
  final List<LatLng> geometry;
  final double distance;
  final int duration;

  TripRoute({
    required this.origin,
    required this.destination,
    required this.geometry,
    required this.distance,
    required this.duration,
  });
}

class RouteInfo {
  final String? id;
  final List<LatLng> coordinates;
  final double distance;
  final double duration;
  final String geometry;
  final List<RouteStep> steps;

  RouteInfo({
    this.id,
    required this.coordinates,
    required this.distance,
    required this.duration,
    required this.geometry,
    required this.steps,
  });

  factory RouteInfo.fromJson(Map<String, dynamic> json) {
    final route = json['routes']?[0];
    if (route == null) {
      throw Exception('No route found');
    }

    final geometry = route['geometry'] ?? '';
    print('OSRM geometry string: ${geometry.substring(0, geometry.length > 100 ? 100 : geometry.length)}...');
    var coordinates = _decodePolyline(geometry);
    print('Decoded ${coordinates.length} coordinates from polyline');
    
    // If decoding failed or resulted in no valid coordinates, create a basic route
    if (coordinates.isEmpty) {
      print('Failed to decode polyline, creating fallback route');
      // Try to get waypoints from the route legs as fallback
      final legs = route['legs'] as List<dynamic>? ?? [];
      if (legs.isNotEmpty) {
        for (final leg in legs) {
          final steps = leg['steps'] as List<dynamic>? ?? [];
          for (final step in steps) {
            final maneuver = step['maneuver'] ?? {};
            final location = maneuver['location'] as List<dynamic>? ?? [];
            if (location.length >= 2) {
              final lat = location[1].toDouble();
              final lng = location[0].toDouble();
              if (lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180) {
                coordinates.add(LatLng(lat, lng));
              }
            }
          }
        }
      }
    }
    
    final steps = <RouteStep>[];
    final legs = route['legs'] as List<dynamic>? ?? [];
    for (final leg in legs) {
      final stepsList = leg['steps'] as List<dynamic>? ?? [];
      for (final step in stepsList) {
        try {
          steps.add(RouteStep.fromJson(step));
        } catch (e) {
          print('Error parsing route step: $e');
        }
      }
    }

    return RouteInfo(
      id: route['id']?.toString(),
      coordinates: coordinates,
      distance: (route['distance']?.toDouble() ?? 0.0) / 1000, // Convert to km
      duration: (route['duration']?.toDouble() ?? 0.0) / 60, // Convert to minutes
      geometry: geometry,
      steps: steps,
    );
  }

  static List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    if (encoded.isEmpty) return points;
    
    try {
      // Use maps_toolkit for more reliable polyline decoding
      final decodedPoints = toolkit.PolygonUtil.decode(encoded);
      
      for (final point in decodedPoints) {
        // Validate coordinates before adding
        if (point.latitude >= -90 && point.latitude <= 90 && 
            point.longitude >= -180 && point.longitude <= 180) {
          points.add(LatLng(point.latitude, point.longitude));
        }
      }
      
      print('Successfully decoded ${points.length} polyline points');
    } catch (e) {
      print('Error decoding polyline with maps_toolkit: $e');
      // Fallback to manual decoding if library fails
      points = _manualDecodePolyline(encoded);
    }
    
    return points;
  }

  // Convert to database format
  Map<String, dynamic> toDatabase(String userId, String originName, double originLat, double originLng, String destinationName, double destinationLat, double destinationLng) {
    return {
      'user_id': userId,
      'origin_name': originName,
      'origin_lat': originLat,
      'origin_lng': originLng,
      'destination_name': destinationName,
      'destination_lat': destinationLat,
      'destination_lng': destinationLng,
      'distance_km': distance,
      'duration_minutes': duration.round(),
      'route_polyline': geometry,
    };
  }

  // Create from database record
  factory RouteInfo.fromDatabase(Map<String, dynamic> data) {
    List<LatLng> coordinates = [];
    String geometry = data['route_polyline'] ?? '';
    
    if (geometry.isNotEmpty) {
      coordinates = _decodePolyline(geometry);
    }
    
    return RouteInfo(
      id: data['id']?.toString(),
      coordinates: coordinates,
      distance: (data['distance_km'] ?? 0.0).toDouble(),
      duration: (data['duration_minutes'] ?? 0).toDouble(),
      geometry: geometry,
      steps: [], // Steps not stored in database for now
    );
  }

  static List<LatLng> _manualDecodePolyline(String encoded) {
    List<LatLng> points = [];
    if (encoded.isEmpty) return points;
    
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    try {
      while (index < len) {
        // Decode latitude
        int shift = 0;
        int result = 0;
        int byte;
        
        do {
          if (index >= len) break;
          byte = encoded.codeUnitAt(index++) - 63;
          result |= (byte & 0x1f) << shift;
          shift += 5;
        } while (byte >= 0x20);
        
        int deltaLat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
        lat += deltaLat;

        // Decode longitude
        shift = 0;
        result = 0;
        
        do {
          if (index >= len) break;
          byte = encoded.codeUnitAt(index++) - 63;
          result |= (byte & 0x1f) << shift;
          shift += 5;
        } while (byte >= 0x20);
        
        int deltaLng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
        lng += deltaLng;

        double decodedLat = lat / 1E5;
        double decodedLng = lng / 1E5;
        
        // Validate coordinates before adding
        if (decodedLat >= -90 && decodedLat <= 90 && 
            decodedLng >= -180 && decodedLng <= 180) {
          points.add(LatLng(decodedLat, decodedLng));
        }
      }
    } catch (e) {
      print('Error in manual polyline decoding: $e');
    }
    
    return points;
  }
}

class RouteStep {
  final String instruction;
  final double distance;
  final double duration;
  final LatLng location;

  RouteStep({
    required this.instruction,
    required this.distance,
    required this.duration,
    required this.location,
  });

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    final maneuver = json['maneuver'] ?? {};
    final location = maneuver['location'] as List<dynamic>? ?? [0, 0];
    
    return RouteStep(
      instruction: json['name'] ?? json['maneuver']?['instruction'] ?? '',
      distance: (json['distance']?.toDouble() ?? 0.0) / 1000,
      duration: (json['duration']?.toDouble() ?? 0.0) / 60,
      location: LatLng(location[1].toDouble(), location[0].toDouble()),
    );
  }
}