import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/location.dart';
import '../models/route.dart';
import '../models/user.dart' as AppUser;
import '../services/routing_service.dart';
import '../services/route_service.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'driver_search_screen.dart';

class RouteResultScreen extends StatefulWidget {
  final Location originLocation;
  final Location destinationLocation;

  const RouteResultScreen({
    super.key,
    required this.originLocation,
    required this.destinationLocation,
  });

  @override
  State<RouteResultScreen> createState() => _RouteResultScreenState();
}

class _RouteResultScreenState extends State<RouteResultScreen> {
  final RoutingService _routingService = RoutingService();
  final RouteService _routeService = RouteService();
  final AuthService _authService = AuthService();
  final MapController _mapController = MapController();
  final SupabaseClient _supabase = Supabase.instance.client;
  RouteInfo? _currentRoute;
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    _calculateRoute();
  }

  Future<void> _calculateRoute() async {
    setState(() {
      _isLoadingRoute = true;
    });

    try {
      final route = await _routingService.getRoute(
        widget.originLocation,
        widget.destinationLocation,
      );
      
      setState(() {
        _currentRoute = route;
      });

      if (route != null && route.coordinates.isNotEmpty) {
        _fitMapToRoute(route.coordinates);
        // Save route to database
        await _saveRouteToDatabase(route);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error calculating route: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoadingRoute = false;
      });
    }
  }

  Future<void> _saveRouteToDatabase(RouteInfo route) async {
    try {
      print('========== ROUTE RESULT SCREEN SAVE START ==========');
      print('🚗 Starting route save process...');
      print('📍 Origin: ${widget.originLocation.displayName}');
      print('📍 Destination: ${widget.destinationLocation.displayName}');
      print('📏 Distance: ${route.distance}m, Duration: ${route.duration}s');
      
      // Get current user with detailed logging
      print('👤 Getting current user...');
      final currentUser = await _authService.getCurrentUser();
      AppUser.User? userToUse;
      
      if (currentUser == null) {
        print('❌ getCurrentUser() returned null, trying local user...');
        final localUser = await _authService.getCurrentUserLocally();
        if (localUser != null) {
          print('📱 Local user found: ${localUser.id} (${localUser.phone})');
          print('📱 Local user name: ${localUser.name}');
          print('📱 Local user created_at: ${localUser.createdAt}');
          userToUse = localUser;
        } else {
          print('📱 No local user found either - cannot save route');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('User not logged in. Please login again.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }
      } else {
        print('✅ getCurrentUser() successful');
        print('👤 User ID: ${currentUser.id}');
        print('👤 User phone: ${currentUser.phone}');
        print('👤 User name: ${currentUser.name}');
        userToUse = currentUser;
      }

      print('✅ Final user to use: ${userToUse.id} (${userToUse.phone ?? 'no phone'}) - ${userToUse.name ?? 'no name'}');

      // Check Supabase session
      final session = _supabase.auth.currentSession;
      if (session != null) {
        print('🔐 Supabase session active: ${session.user.id}');
        print('🔐 Session email: ${session.user.email}');
        print('🔐 Session role: ${session.user.role}');
      } else {
        print('⚠️ No active Supabase session - using service account fallback');
      }

      // Create route polyline string
      final polylineString = route.coordinates
          .map((coord) => '${coord.latitude},${coord.longitude}')
          .join(';');

      print('🗺️ Polyline created: ${polylineString.length} characters');
      print('🗺️ First 100 chars: ${polylineString.length > 100 ? polylineString.substring(0, 100) : polylineString}...');
      print('🗺️ Route coordinates count: ${route.coordinates.length}');

      // Prepare parameters for logging
      final saveParams = {
        'userId': userToUse.id,
        'originName': widget.originLocation.displayName,
        'originLat': widget.originLocation.coordinates.latitude,
        'originLng': widget.originLocation.coordinates.longitude,
        'destinationName': widget.destinationLocation.displayName,
        'destinationLat': widget.destinationLocation.coordinates.latitude,
        'destinationLng': widget.destinationLocation.coordinates.longitude,
        'distanceKm': route.distance / 1000,
        'durationMinutes': route.duration / 60,
        'routePolylineLength': polylineString.length,
      };
      
      print('💾 Save parameters prepared:');
      saveParams.forEach((key, value) {
        print('   $key: $value');
      });

      // Save route using RouteService
      print('💾 Calling RouteService.saveRoute...');
      final success = await _routeService.saveRoute(
        userId: userToUse.id,
        originName: widget.originLocation.displayName,
        originLat: widget.originLocation.coordinates.latitude,
        originLng: widget.originLocation.coordinates.longitude,
        destinationName: widget.destinationLocation.displayName,
        destinationLat: widget.destinationLocation.coordinates.latitude,
        destinationLng: widget.destinationLocation.coordinates.longitude,
        distanceKm: route.distance / 1000, // Convert meters to km
        durationMinutes: route.duration / 60, // Convert seconds to minutes
        routePolyline: polylineString,
      );
      
      print('🔄 RouteService.saveRoute returned: $success');

      if (success) {
        print('✅ ROUTE SAVE COMPLETELY SUCCESSFUL!');
        print('========== ROUTE RESULT SCREEN SAVE SUCCESS ==========');
        // Show success message to user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Rute berhasil disimpan!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        print('❌ ROUTE SAVE FAILED - RouteService returned false');
        print('❌ Check RouteService logs above for detailed error information');
        print('========== ROUTE RESULT SCREEN SAVE FAILED ==========');
        
        // Get the detailed error message from RouteService
        final errorMessage = _routeService.lastError ?? 'Gagal menyimpan rute. Coba lagi.';
        
        // Show error message to user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $errorMessage'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      print('========== ROUTE RESULT SCREEN SAVE EXCEPTION ==========');
      print('❌ EXCEPTION while saving route to database: $e');
      print('🔍 Exception type: ${e.runtimeType}');
      print('🔍 Full exception details: ${e.toString()}');
      
      if (e.toString().contains('StackTrace')) {
        print('📚 Stack trace included in error message');
      }
      
      print('========== ROUTE RESULT SCREEN SAVE EXCEPTION END ==========');
      
      // Show error message to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _fitMapToRoute(List<LatLng> coordinates) {
    if (coordinates.isEmpty) return;

    final validCoordinates = coordinates.where((coord) {
      return coord.latitude >= -90 && coord.latitude <= 90 &&
             coord.longitude >= -180 && coord.longitude <= 180;
    }).toList();

    if (validCoordinates.isEmpty) return;

    if (validCoordinates.length == 1) {
      _mapController.move(validCoordinates.first, 15);
      return;
    }

    double minLat = validCoordinates.first.latitude;
    double maxLat = validCoordinates.first.latitude;
    double minLng = validCoordinates.first.longitude;
    double maxLng = validCoordinates.first.longitude;

    for (final coord in validCoordinates) {
      minLat = coord.latitude < minLat ? coord.latitude : minLat;
      maxLat = coord.latitude > maxLat ? coord.latitude : maxLat;
      minLng = coord.longitude < minLng ? coord.longitude : minLng;
      maxLng = coord.longitude > maxLng ? coord.longitude : maxLng;
    }

    const double minBoundsPadding = 0.001;
    if ((maxLat - minLat) < minBoundsPadding) {
      double center = (minLat + maxLat) / 2;
      minLat = center - minBoundsPadding / 2;
      maxLat = center + minBoundsPadding / 2;
    }
    if ((maxLng - minLng) < minBoundsPadding) {
      double center = (minLng + maxLng) / 2;
      minLng = center - minBoundsPadding / 2;
      maxLng = center + minBoundsPadding / 2;
    }

    if (minLat >= -90 && maxLat <= 90 && minLng >= -180 && maxLng <= 180 && 
        minLat < maxLat && minLng < maxLng) {
      try {
        final bounds = LatLngBounds(
          LatLng(minLat, minLng),
          LatLng(maxLat, maxLng),
        );

        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(50),
          ),
        );
      } catch (e) {
        _mapController.move(validCoordinates.first, 14);
      }
    } else {
      _mapController.move(validCoordinates.first, 14);
    }
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // Start location marker (green)
    markers.add(
      Marker(
        point: widget.originLocation.coordinates,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Icons.my_location, color: Colors.white, size: 24),
        ),
      ),
    );

    // Destination location marker (red)
    markers.add(
      Marker(
        point: widget.destinationLocation.coordinates,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Icons.location_on, color: Colors.white, size: 24),
        ),
      ),
    );

    return markers;
  }

  List<Polyline> _buildPolylines() {
    if (_currentRoute == null) return [];

    return [
      Polyline(
        points: _currentRoute!.coordinates,
        color: AppTheme.primaryColor,
        strokeWidth: 5,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.originLocation.coordinates,
              initialZoom: 12,
              minZoom: 10,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.venturepath.app',
              ),
              PolylineLayer(polylines: _buildPolylines()),
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),

          // Back button
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),

          // Bottom info panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Destination info
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.location_on,
                            color: AppTheme.primaryColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.destinationLocation.displayName,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.destinationLocation.address,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Route details
                    if (_currentRoute != null && !_isLoadingRoute) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Estimasi waktu',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _routingService.formatDuration(_currentRoute!.duration),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Jarak',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _routingService.formatDistance(_currentRoute!.distance),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total biaya',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rp 13,000',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ] else if (_isLoadingRoute) ...[
                      Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Action buttons
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              if (_currentRoute != null) {
                                final route = TripRoute(
                                  origin: widget.originLocation.displayName,
                                  destination: widget.destinationLocation.displayName,
                                  geometry: _currentRoute!.coordinates,
                                  distance: _currentRoute!.distance,
                                  duration: _currentRoute!.duration.toInt(),
                                );
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => DriverSearchScreen(route: route),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Mencari Driver',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Batal',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.black54,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}