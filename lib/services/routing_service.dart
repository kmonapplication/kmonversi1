import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:venturepath/models/location.dart';
import 'package:venturepath/models/route.dart';
import 'route_service.dart';
import 'auth_service.dart';

class RoutingService {
  static final RoutingService _instance = RoutingService._internal();
  factory RoutingService() => _instance;
  RoutingService._internal();

  final RouteService _routeService = RouteService();
  final AuthService _authService = AuthService();

  // Using OSRM demo server for routing (in production, use your own OSRM server)
  static const String _osrmBaseUrl = 'https://router.project-osrm.org';

  Future<RouteInfo?> getRoute(Location start, Location destination) async {
    try {
      // Validate input coordinates first
      if (start.coordinates.latitude < -90 || start.coordinates.latitude > 90 ||
          start.coordinates.longitude < -180 || start.coordinates.longitude > 180 ||
          destination.coordinates.latitude < -90 || destination.coordinates.latitude > 90 ||
          destination.coordinates.longitude < -180 || destination.coordinates.longitude > 180) {
        print('Invalid coordinates: start=${start.coordinates}, dest=${destination.coordinates}');
        throw Exception('Invalid coordinates provided');
      }

      final startCoords = '${start.coordinates.longitude},${start.coordinates.latitude}';
      final destCoords = '${destination.coordinates.longitude},${destination.coordinates.latitude}';
      
      final url = '$_osrmBaseUrl/route/v1/driving/$startCoords;$destCoords?'
          'overview=full&geometries=polyline&steps=true&alternatives=false&continue_straight=false';

      print('OSRM request: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent': 'VenturePath/1.0',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      print('OSRM response status: ${response.statusCode}');
      print('OSRM response body: ${response.body.substring(0, response.body.length > 200 ? 200 : response.body.length)}...');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['code'] == 'Ok' && data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          print('OSRM response received successfully');
          final route = RouteInfo.fromJson(data);
          print('Route parsed: ${route.coordinates.length} coordinates, ${route.distance.toStringAsFixed(2)}km');
          
          // Save route to database
          _saveRouteToDatabase(route, start, destination);
          
          return route;
        } else {
          print('OSRM API returned no routes: ${data['code']} - ${data['message']}');
          throw Exception('No route found: ${data['message'] ?? 'Unknown error'}');
        }
      } else {
        print('OSRM API error: ${response.statusCode} - ${response.body}');
        throw Exception('Failed to get route: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting route: $e');
      rethrow; // Don't fall back to simulated route, let user know there's an issue
    }
  }

  // Fallback simulated route for when OSRM is not available
  RouteInfo _getSimulatedRoute(Location start, Location destination) {
    final Distance distance = Distance();
    final distanceKm = distance.as(LengthUnit.Kilometer, start.coordinates, destination.coordinates);
    
    // Simple straight line route
    final coordinates = [
      start.coordinates,
      destination.coordinates,
    ];

    // Estimate duration based on average city speed (25 km/h)
    final estimatedDuration = (distanceKm / 25) * 60; // Convert to minutes

    return RouteInfo(
      coordinates: coordinates,
      distance: distanceKm,
      duration: estimatedDuration,
      geometry: '',
      steps: [
        RouteStep(
          instruction: 'Mulai dari ${start.name}',
          distance: 0,
          duration: 0,
          location: start.coordinates,
        ),
        RouteStep(
          instruction: 'Menuju ${destination.name}',
          distance: distanceKm,
          duration: estimatedDuration,
          location: destination.coordinates,
        ),
      ],
    );
  }

  Future<List<RouteInfo>> getAlternativeRoutes(Location start, Location destination) async {
    try {
      final routes = <RouteInfo>[];
      
      // Get main route
      final mainRoute = await getRoute(start, destination);
      if (mainRoute != null) {
        routes.add(mainRoute);
      }

      // For now, just return one route (in real implementation, you'd get alternatives from OSRM)
      return routes;
    } catch (e) {
      print('Error getting alternative routes: $e');
      return [];
    }
  }

  // Save route to database (fire and forget)
  void _saveRouteToDatabase(RouteInfo route, Location start, Location destination) async {
    try {
      print('💾 Attempting to save route to database...');
      print('📍 Route: ${start.name} → ${destination.name}');
      
      // Get current user
      final currentUser = await _authService.getCurrentUser();
      if (currentUser == null) {
        print('? No user logged in, cannot save route');
        return;
      }

      // Create route polyline string
      final polylineString = route.coordinates
          .map((coord) => '${coord.latitude},${coord.longitude}')
          .join(';');
      
      final success = await _routeService.saveRoute(
        userId: currentUser.id,
        originName: start.name,
        originLat: start.coordinates.latitude,
        originLng: start.coordinates.longitude,
        destinationName: destination.name,
        destinationLat: destination.coordinates.latitude,
        destinationLng: destination.coordinates.longitude,
        distanceKm: route.distance / 1000, // Convert meters to km
        durationMinutes: route.duration / 60, // Convert seconds to minutes
        routePolyline: polylineString,
      );
      
      if (success) {
        print('? Route successfully saved to database');
      } else {
        print('?️ Route save returned false - check authentication');
      }
    } catch (e) {
      print('? Failed to save route to database: $e');
      print('🔍 This is a non-critical error - app will continue to work');
      // Continue execution even if saving fails
    }
  }

  // Calculate estimated time and distance
  Map<String, double> calculateRouteMetrics(List<LatLng> coordinates) {
    if (coordinates.length < 2) {
      return {'distance': 0.0, 'duration': 0.0};
    }

    final Distance distance = Distance();
    double totalDistance = 0;

    for (int i = 0; i < coordinates.length - 1; i++) {
      totalDistance += distance.as(
        LengthUnit.Kilometer,
        coordinates[i],
        coordinates[i + 1],
      );
    }

    // Estimate duration based on average city speed (25 km/h)
    final estimatedDuration = (totalDistance / 25) * 60; // Convert to minutes

    return {
      'distance': totalDistance,
      'duration': estimatedDuration,
    };
  }

  // Format duration for display
  String formatDuration(double minutes) {
    if (minutes < 60) {
      return '${minutes.round()} menit';
    } else {
      final hours = (minutes / 60).floor();
      final remainingMinutes = (minutes % 60).round();
      if (remainingMinutes == 0) {
        return '$hours jam';
      }
      return '$hours jam $remainingMinutes menit';
    }
  }

  // Format distance for display
  String formatDistance(double kilometers) {
    if (kilometers < 1) {
      return '${(kilometers * 1000).round()} m';
    } else {
      return '${kilometers.toStringAsFixed(1)} km';
    }
  }
}
