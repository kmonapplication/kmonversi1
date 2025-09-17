import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../theme.dart';
import '../models/location.dart';
import '../services/location_service.dart';

class OriginSearchScreen extends StatefulWidget {
  final Location? destinationLocation;
  
  const OriginSearchScreen({
    super.key,
    this.destinationLocation,
  });

  @override
  State<OriginSearchScreen> createState() => _OriginSearchScreenState();
}

class _OriginSearchScreenState extends State<OriginSearchScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _originController = TextEditingController();
  final LocationService _locationService = LocationService();
  final FocusNode _originFocusNode = FocusNode();
  
  Location? selectedOrigin;
  List<Location> originSuggestions = [];
  bool isShowingSuggestions = false;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _originFocusNode.addListener(() {
      if (_originFocusNode.hasFocus) {
        setState(() {
          isShowingSuggestions = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    _originController.dispose();
    _originFocusNode.dispose();
    super.dispose();
  }

  Future<void> _searchOriginLocations(String query) async {
    if (query.isEmpty) {
      setState(() {
        originSuggestions = [];
        isShowingSuggestions = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
      isShowingSuggestions = true;
    });

    try {
      final locations = await _locationService.searchLocations(query);
      setState(() {
        originSuggestions = locations;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        originSuggestions = [];
        isLoading = false;
      });
    }
  }

  void _selectOriginLocation(Location location) {
    setState(() {
      selectedOrigin = location;
      _originController.text = location.name;
      originSuggestions = [];
      isShowingSuggestions = false;
    });
    
    _originFocusNode.unfocus();
    
    // Zoom ke lokasi yang dipilih
    _mapController.move(location.coordinates, 16.0);
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) async {
    setState(() {
      isLoading = true;
    });

    // Zoom ke lokasi yang diklik terlebih dahulu
    _mapController.move(point, 16.0);

    try {
      final location = await _locationService.reverseGeocode(point);
      
      if (location != null) {
        setState(() {
          selectedOrigin = location;
          _originController.text = location.name;
          originSuggestions = [];
          isShowingSuggestions = false;
          isLoading = false;
        });
      }
      
      _originFocusNode.unfocus();
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mendapatkan informasi lokasi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _confirmOriginSelection() {
    if (selectedOrigin != null) {
      Navigator.pop(context, selectedOrigin);
    }
  }

  void _resetSelection() {
    setState(() {
      selectedOrigin = null;
      _originController.clear();
      originSuggestions = [];
      isShowingSuggestions = false;
    });
    
    _mapController.move(
      const LatLng(-6.9175, 107.6191), // Bandung center
      13.0
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Pilih Asal",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppTheme.primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(-6.9175, 107.6191), // Bandung
              initialZoom: 13.0,
              onTap: _onMapTap,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.venturepath',
              ),
              if (selectedOrigin != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: selectedOrigin!.coordinates,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.green,
                        size: 40,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          
          // Loading indicator
          if (isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),

          // Search input and suggestions
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                // Origin input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _originController,
                    focusNode: _originFocusNode,
                    onChanged: _searchOriginLocations,
                    decoration: InputDecoration(
                      hintText: 'Lokasi Asal',
                      hintStyle: TextStyle(color: Colors.grey[600]),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(16),
                      prefixIcon: const Icon(Icons.my_location, color: Colors.green),
                      suffixIcon: _originController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.grey),
                              onPressed: () {
                                _originController.clear();
                                setState(() {
                                  originSuggestions = [];
                                  isShowingSuggestions = false;
                                });
                              },
                            )
                          : null,
                    ),
                  ),
                ),

                // Suggestions list
                if (isShowingSuggestions && originSuggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: originSuggestions.length,
                      itemBuilder: (context, index) {
                        final location = originSuggestions[index];
                        return ListTile(
                          leading: const Icon(Icons.location_on, color: Colors.grey),
                          title: Text(
                            location.name,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          onTap: () => _selectOriginLocation(location),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // Bottom buttons
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Reset button
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _resetSelection,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.refresh, color: Colors.black),
                          SizedBox(width: 8),
                          Text('Reset'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Confirm button
                  Expanded(
                    child: ElevatedButton(
                      onPressed: selectedOrigin != null ? _confirmOriginSelection : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedOrigin != null 
                            ? AppTheme.primaryColor 
                            : Colors.grey,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check, color: Colors.white),
                          SizedBox(width: 8),
                          Text('Pilih Asal'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}