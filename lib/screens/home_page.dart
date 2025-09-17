import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/location_autocomplete.dart';
import '../services/routing_service.dart';
import '../services/location_service.dart';
import '../models/route.dart';
import '../models/location.dart';
import '../theme.dart';
import 'route_result_screen.dart';

enum MapMode {
  full,
  originOnly,
  destinationOnly,
}

class MapScreen extends StatefulWidget {
  final MapMode mode;
  
  const MapScreen({super.key, this.mode = MapMode.full});

  @override
  State<MapScreen> createState() => _MapScreenState();
}



class _MapScreenState extends State<MapScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == MapMode.originOnly ? "Pilih Lokasi Asal" :
          widget.mode == MapMode.destinationOnly ? "Pilih Tujuan" :
          "Cari Rute",
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: MapView(mode: widget.mode),
    );
  }
}



class MapView extends StatefulWidget {
  final MapMode mode;
  
  const MapView({super.key, required this.mode});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final LocationService _locationService = LocationService();
  final RoutingService _routingService = RoutingService();
  final MapController _mapController = MapController();

  Location? _startLocation;
  Location? _destinationLocation;
  RouteInfo? _currentRoute;
  bool _isLoadingRoute = false;
  
  List<Marker> _markers = [];
  List<Polyline> _polylines = [];

  // Bandung center coordinates
  static const LatLng _bandungCenter = LatLng(-6.9175, 107.6191);

  @override
  void initState() {
    super.initState();
  }

  Future<void> _calculateRoute() async {
    if (_startLocation == null || _destinationLocation == null) {
      return;
    }

    setState(() {
      _isLoadingRoute = true;
    });

    try {
      final route = await _routingService.getRoute(_startLocation!, _destinationLocation!);
      setState(() {
        _currentRoute = route;
      });

      if (route != null && route.coordinates.isNotEmpty) {
        // Validate coordinates before fitting map
        final validCoords = route.coordinates.where((coord) => 
          coord.latitude >= -90 && coord.latitude <= 90 &&
          coord.longitude >= -180 && coord.longitude <= 180
        ).toList();
        
        if (validCoords.length >= 2) {
          _fitMapToRoute(validCoords);
        } else {
          print('Not enough valid coordinates to fit map: ${validCoords.length}');
          // Center map between start and destination instead
          if (_startLocation != null && _destinationLocation != null) {
            final centerLat = (_startLocation!.coordinates.latitude + _destinationLocation!.coordinates.latitude) / 2;
            final centerLng = (_startLocation!.coordinates.longitude + _destinationLocation!.coordinates.longitude) / 2;
            _mapController.move(LatLng(centerLat, centerLng), 13);
          }
        }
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

  void _fitMapToRoute(List<LatLng> coordinates) {
    if (coordinates.isEmpty) return;

    // Validate all coordinates first
    final validCoordinates = coordinates.where((coord) {
      return coord.latitude >= -90 && coord.latitude <= 90 &&
             coord.longitude >= -180 && coord.longitude <= 180;
    }).toList();

    if (validCoordinates.isEmpty) {
      print('No valid coordinates found for bounds calculation');
      return;
    }

    if (validCoordinates.length == 1) {
      // If only one point, center on it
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

    // Add minimum padding to bounds to avoid zero-size bounds
    const double minBoundsPadding = 0.001; // About 100 meters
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

    // Validate bounds before creating LatLngBounds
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
        print('Error fitting camera to bounds: $e');
        // Fallback: center on first valid coordinate
        _mapController.move(validCoordinates.first, 14);
      }
    } else {
      print('Invalid bounds: minLat=$minLat, maxLat=$maxLat, minLng=$minLng, maxLng=$maxLng');
      // Fallback: center on first valid coordinate
      _mapController.move(validCoordinates.first, 14);
    }
  }

  void _swapLocations() {
    setState(() {
      final temp = _startLocation;
      _startLocation = _destinationLocation;
      _destinationLocation = temp;
      // Clear the existing route when swapping locations
      _currentRoute = null;
    });
  }

  void _clearRoute() {
    setState(() {
      _startLocation = null;
      _destinationLocation = null;
      _currentRoute = null;
    });
  }
  
  void _resetRoute() {
    setState(() {
      _startLocation = null;
      _destinationLocation = null;
      _currentRoute = null;
      _markers.clear();
      _polylines.clear();
    });
  }

  void _addMarker(Location location, bool isStart) {
    final marker = Marker(
      point: location.coordinates,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isStart ? Colors.green : Colors.red,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          isStart ? Icons.my_location : Icons.location_on,
          color: Colors.white,
          size: 20,
        ),
      ),
    );

    setState(() {
      _markers.removeWhere((m) => 
        (isStart && m.point == _startLocation?.coordinates) ||
        (!isStart && m.point == _destinationLocation?.coordinates)
      );
      _markers.add(marker);
    });
  }

  Future<void> _handleMapTap(LatLng latLng) async {
    // Zoom to clicked location immediately
    _mapController.move(latLng, 16);
    
    // Only handle tap for destination when in destination mode or full mode
    if (widget.mode == MapMode.originOnly) {
      // Set as origin location
      try {
        final location = await _locationService.reverseGeocode(latLng);
        if (location != null) {
          setState(() {
            _startLocation = location;
            _addMarker(location, true);
          });
        }
      } catch (e) {
        // If reverse geocoding fails, create a basic location
        final location = Location(
          id: '',
          name: 'Lokasi Terpilih',
          district: 'Bandung',
          coordinates: latLng,
          type: 'location',
          fullAddress: '${latLng.latitude.toStringAsFixed(6)}, ${latLng.longitude.toStringAsFixed(6)}',
        );
        setState(() {
          _startLocation = location;
          _addMarker(location, true);
        });
      }
    } else {
      // Set as destination location (for destination mode or full mode)
      try {
        final location = await _locationService.reverseGeocode(latLng);
        if (location != null) {
          setState(() {
            _destinationLocation = location;
            _addMarker(location, false);
          });
          
          // If in full mode and both locations are set, calculate route
          if (widget.mode == MapMode.full && _startLocation != null && _destinationLocation != null) {
            _calculateRoute();
          }
        }
      } catch (e) {
        // If reverse geocoding fails, create a basic location
        final location = Location(
          id: '',
          name: 'Lokasi Terpilih',
          district: 'Bandung',
          coordinates: latLng,
          type: 'location',
          fullAddress: '${latLng.latitude.toStringAsFixed(6)}, ${latLng.longitude.toStringAsFixed(6)}',
        );
        setState(() {
          _destinationLocation = location;
          _addMarker(location, false);
        });
        
        // If in full mode and both locations are set, calculate route
        if (widget.mode == MapMode.full && _startLocation != null && _destinationLocation != null) {
          _calculateRoute();
        }
      }
    }
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // Start location marker
    if (_startLocation != null) {
      markers.add(
        Marker(
          point: _startLocation!.coordinates,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.green,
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
            child: const Icon(Icons.play_arrow, color: Colors.white, size: 20),
          ),
        ),
      );
    }

    // Destination location marker
    if (_destinationLocation != null) {
      markers.add(
        Marker(
          point: _destinationLocation!.coordinates,
          child: Container(
            width: 40,
            height: 40,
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
            child: const Icon(Icons.place, color: Colors.white, size: 20),
          ),
        ),
      );
    }

    return markers;
  }

  List<Polyline> _buildPolylines() {
    if (_currentRoute == null) return [];

    print('Building polyline with ${_currentRoute!.coordinates.length} points');
    if (_currentRoute!.coordinates.isNotEmpty) {
      print('First point: ${_currentRoute!.coordinates.first}');
      print('Last point: ${_currentRoute!.coordinates.last}');
    }

    return [
      Polyline(
        points: _currentRoute!.coordinates,
        color: Theme.of(context).primaryColor,
        strokeWidth: 4,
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
              initialCenter: _bandungCenter,
              initialZoom: 12,
              minZoom: 10,
              maxZoom: 18,
              onTap: (tapPosition, latLng) {
                _handleMapTap(latLng);
              },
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

          // Header with title
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.of(context).padding.top + 16,
                20,
                16,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Text(
                'Rute Bandung (OSM + OSRM)',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Bottom input panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.9),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Start location input
                  if (widget.mode == MapMode.full || widget.mode == MapMode.originOnly) ...[
                      LocationAutocomplete(
                        hintText: 'Lokasi Asal',
                        prefixIcon: Icons.my_location,
                        onLocationSelected: (location) {
                          setState(() {
                            _startLocation = location;
                            if (location != null) {
                              _addMarker(location, true);
                              // Zoom to selected location on map
                              _mapController.move(location.coordinates, 16);
                            }
                          });
                          if (widget.mode == MapMode.originOnly) {
                            // Navigate back with selected origin
                            Navigator.pop(context, location);
                          } else if (_startLocation != null && _destinationLocation != null) {
                            _calculateRoute();
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    
                    if (widget.mode == MapMode.full || widget.mode == MapMode.destinationOnly) ...[
                      LocationAutocomplete(
                        hintText: 'Tujuan',
                        prefixIcon: Icons.location_on,
                        initialLocation: _destinationLocation,
                        onLocationSelected: (location) {
                          setState(() {
                            _destinationLocation = location;
                            if (location != null) {
                              _addMarker(location, false);
                              // Zoom to selected location on map
                              _mapController.move(location.coordinates, 16);
                            }
                          });
                          // Don't navigate back automatically - let user stay on the map page
                          // Only calculate route if we're in full mode
                          if (widget.mode == MapMode.full && _startLocation != null && _destinationLocation != null) {
                            _calculateRoute();
                          }
                        },
                      ),
                      if (widget.mode == MapMode.full) const SizedBox(height: 16),
                    ],

                  const SizedBox(height: 20),

                  // Action buttons
                  if (widget.mode == MapMode.full)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              // Swap locations
                              if (_startLocation != null && _destinationLocation != null) {
                                setState(() {
                                  final temp = _startLocation;
                                  _startLocation = _destinationLocation;
                                  _destinationLocation = temp;
                                  _currentRoute = null;
                                });
                              }
                            },
                            icon: const Icon(Icons.swap_vert, color: Colors.white),
                            label: const Text('Tukar', style: TextStyle(color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _resetRoute,
                            icon: Icon(Icons.clear, color: Theme.of(context).primaryColor),
                            label: Text('Reset', style: TextStyle(color: Theme.of(context).primaryColor)),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Theme.of(context).primaryColor),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else if (widget.mode == MapMode.originOnly || widget.mode == MapMode.destinationOnly)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _resetRoute,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reset'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: widget.mode == MapMode.destinationOnly && _destinationLocation != null
                                ? () {
                                    // Navigate to route result screen
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => RouteResultScreen(
                                          originLocation: Location(
                                            id: 'current',
                                            name: 'Lokasi Saya',
                                            district: 'Bandung',
                                            coordinates: const LatLng(-6.9175, 107.6191), // Default Bandung center
                                            type: 'current',
                                            fullAddress: 'Lokasi Saat Ini',
                                          ),
                                          destinationLocation: _destinationLocation!,
                                        ),
                                      ),
                                    );
                                  }
                                : widget.mode == MapMode.originOnly && _startLocation != null
                                ? () {
                                    // Return selected location
                                    Navigator.pop(context, _startLocation);
                                  }
                                : (_startLocation != null && _destinationLocation != null && !_isLoadingRoute)
                                ? () => _calculateRoute()
                                : null,
                            icon: widget.mode == MapMode.destinationOnly || widget.mode == MapMode.originOnly
                                ? const Icon(Icons.check, color: Colors.white)
                                : _isLoadingRoute
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.directions, color: Colors.white),
                            label: Text(
                              widget.mode == MapMode.destinationOnly 
                                  ? 'Pilih Tujuan'
                                  : widget.mode == MapMode.originOnly
                                  ? 'Pilih Asal'
                                  : _isLoadingRoute ? 'Menghitung...' : 'Hitung Rute',
                              style: const TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),

                  // Route information
                  if (_currentRoute != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Icon(Icons.straighten, color: Colors.white, size: 20),
                              const SizedBox(height: 4),
                              Text(
                                _routingService.formatDistance(_currentRoute!.distance),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              const Icon(Icons.access_time, color: Colors.white, size: 20),
                              const SizedBox(height: 4),
                              Text(
                                _routingService.formatDuration(_currentRoute!.duration),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}