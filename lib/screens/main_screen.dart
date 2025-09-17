import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../theme.dart';
import '../models/location.dart';
import '../services/location_service.dart';
import '../widgets/common_bottom_navbar.dart';
import 'map_screen.dart';
import 'destination_search_screen.dart';
import 'origin_search_screen.dart';
import 'route_result_screen.dart';
import 'beranda_screen.dart';

class MainScreen extends StatefulWidget {
  final Location? initialOriginLocation;
  final Location? initialDestinationLocation;
  
  const MainScreen({
    super.key,
    this.initialOriginLocation,
    this.initialDestinationLocation,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  String currentLocation = "ARUNIKA CLUSTER RASB PROPERTY";
  final TextEditingController _searchController = TextEditingController();
  final LocationService _locationService = LocationService();
  List<Location> _suggestions = [];
  bool _showSuggestions = false;
  bool _isLoading = false;
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {});
    });
  }

  Future<void> _searchLocations(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _suggestions.clear();
        _showSuggestions = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _showSuggestions = true;
    });

    try {
      final locations = await _locationService.searchLocations(query);
      setState(() {
        _suggestions = locations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _suggestions.clear();
        _isLoading = false;
      });
    }
  }

  void _onLocationSelected(Location location) {
    final originLocation = Location(
      displayName: "Rumah Arunika",
      address: currentLocation,
      coordinates: const LatLng(-6.9175, 107.6191),
    );
    
    setState(() {
      _showSuggestions = false;
      _searchController.clear();
    });

    // Navigate to route result screen or map screen with both locations set
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DestinationSearchScreen(
          originLocation: originLocation,
          preselectedDestination: location,
        ),
      ),
    );
  }

  final List<PopularLocation> popularLocations = [
    PopularLocation(
      name: "Rumah Arunika", 
      address: "Jl. Arunika Raya No. 123, Bandung",
      icon: Icons.home,
      coordinates: const LatLng(-6.9175, 107.6191),
    ),
    PopularLocation(
      name: "Apotek Jaya Abadi", 
      address: "Jl. Buahbatu No. 456, Bandung",
      icon: Icons.local_pharmacy,
      coordinates: const LatLng(-6.9340, 107.6050),
    ),
    PopularLocation(
      name: "Mall Buahbatu", 
      address: "Jl. Buah Batu No. 207, Bandung",
      icon: Icons.shopping_bag,
      coordinates: const LatLng(-6.9420, 107.6040),
    ),
    PopularLocation(
      name: "Bandara Hussein", 
      address: "Jl. Raya Bandara No. 89, Bandung",
      icon: Icons.flight,
      coordinates: const LatLng(-6.9006, 107.5763),
    ),
    PopularLocation(
      name: "Rumah Sakit Hasan Sadikin", 
      address: "Jl. Pasteur No. 38, Bandung",
      icon: Icons.local_hospital,
      coordinates: const LatLng(-6.8979, 107.6099),
    ),
    PopularLocation(
      name: "Universitas Padjadjaran", 
      address: "Jl. Dipati Ukur No. 35, Bandung",
      icon: Icons.school,
      coordinates: const LatLng(-6.8793, 107.5758),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 50, 16, 20),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const BerandaScreen()),
                    );
                  },
                  child: Icon(Icons.arrow_back, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Mau ke mana hari ini?",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current Location Section
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A3F5F),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: AppTheme.accentColor,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Lokasi Terkini",
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[400],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currentLocation,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            final result = await Navigator.push<Location>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const OriginSearchScreen(),
                              ),
                            );
                            
                            if (result != null) {
                              setState(() {
                                currentLocation = result.displayName ?? result.fullAddress ?? result.address ?? "Lokasi Terpilih";
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.accentColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "Ubah",
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Search Box with Suggestions
                  Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: "Cari alamat tujuan...",
                            hintStyle: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 16,
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.grey[400],
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear, color: Colors.grey[400]),
                                    onPressed: () {
                                      setState(() {
                                        _searchController.clear();
                                        _suggestions.clear();
                                        _showSuggestions = false;
                                      });
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          onChanged: (value) {
                            _searchLocations(value);
                          },
                        ),
                      ),
                      
                      // Suggestions List
                      if (_showSuggestions)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: _isLoading
                              ? Container(
                                  padding: const EdgeInsets.all(20),
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              : _suggestions.isEmpty
                                  ? Container(
                                      padding: const EdgeInsets.all(20),
                                      child: Text(
                                        "Tidak ada hasil ditemukan",
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 14,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    )
                                  : ListView.separated(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: _suggestions.length > 5 ? 5 : _suggestions.length,
                                      separatorBuilder: (context, index) => Divider(
                                        height: 1,
                                        color: Colors.grey[200],
                                      ),
                                      itemBuilder: (context, index) {
                                        final location = _suggestions[index];
                                        return ListTile(
                                          leading: Icon(
                                            Icons.location_on,
                                            color: AppTheme.accentColor,
                                            size: 20,
                                          ),
                                          title: Text(
                                            location.name,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          subtitle: Text(
                                            location.address ?? '',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          onTap: () => _onLocationSelected(location),
                                          dense: true,
                                          contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 4,
                                          ),
                                        );
                                      },
                                    ),
                        ),
                    ],
                  ),
                  
                  // Action Buttons
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              // Create origin location from current location
                              final originLocation = Location(
                                displayName: "Rumah Arunika",
                                address: currentLocation,
                                coordinates: const LatLng(-6.9175, 107.6191), // Default Bandung center
                              );
                              
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const MapScreen(mode: MapMode.destinationOnly),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.accentColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppTheme.accentColor,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    color: AppTheme.accentColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Pilih lewat peta",
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: AppTheme.accentColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.primaryColor,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add,
                                  color: AppTheme.primaryColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "Tambah tujuan",
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Popular Locations
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      "Lokasi Populer",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                  ),
                  
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: popularLocations.length,
                    itemBuilder: (context, index) {
                      final location = popularLocations[index];
                      return GestureDetector(
                        onTap: () {
                          // Create origin location from current location
                          final originLocation = Location(
                            displayName: "Rumah Arunika",
                            address: currentLocation,
                            coordinates: const LatLng(-6.9175, 107.6191), // Default Bandung center
                          );
                          
                          // Create destination location from popular location
                          final destinationLocation = Location(
                            displayName: location.name,
                            address: location.address,
                            coordinates: location.coordinates,
                          );
                          
                          // Navigate directly to RouteResultScreen (mencari driver)
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RouteResultScreen(
                                originLocation: originLocation,
                                destinationLocation: destinationLocation,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.accentColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  location.icon,
                                  color: AppTheme.accentColor,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      location.name,
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[800],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      location.address,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios,
                                color: Colors.grey[400],
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 100), // Space for bottom navigation
                ],
              ),
            ),
          ),
        ],
      ),
      
      // Bottom Navigation
      bottomNavigationBar: const CommonBottomNavbar(currentIndex: 0),
    );
  }
}

class PopularLocation {
  final String name;
  final String address;
  final IconData icon;
  final LatLng coordinates;
  
  PopularLocation({
    required this.name,
    required this.address,
    required this.icon,
    required this.coordinates,
  });
}