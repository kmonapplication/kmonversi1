import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../theme.dart';
import '../models/location.dart';
import '../services/routing_service.dart';
import '../services/route_service.dart';
import '../widgets/common_bottom_navbar.dart';
import 'main_screen.dart';
import 'route_result_screen.dart';
import 'profile_screen.dart';

class BerandaScreen extends StatefulWidget {
  const BerandaScreen({Key? key}) : super(key: key);

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final RoutingService _routingService = RoutingService();
  final RouteService _routeService = RouteService();

  // Current location (default Bandung center)
  final Location _currentLocation = Location(
    name: 'Lokasi Saat Ini',
    coordinates: LatLng(-6.917464, 107.619123),
    address: 'Bandung, Jawa Barat',
  );

  List<Map<String, dynamic>> _popularDestinations = [];
  bool _isLoadingDestinations = true;
  int _selectedBottomIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadPopularDestinations();
  }

  Future<void> _loadPopularDestinations() async {
    try {
      print('📍 Loading popular destinations from database...');
      setState(() {
        _isLoadingDestinations = true;
      });

      final locations = await _routeService.getPopularDestinations();

      final destinations = locations.map((location) => {
        'name': location.name,
        'address': location.address ?? 'Lokasi di Bandung',
        'icon': _getIconForDestination(location.name),
        'location': location,
      }).toList();

      setState(() {
        _popularDestinations = destinations;
        _isLoadingDestinations = false;
      });

      print('✅ Loaded ${destinations.length} popular destinations');
    } catch (e) {
      print('❌ Error loading popular destinations: $e');
      setState(() {
        _isLoadingDestinations = false;
      });
    }
  }

  IconData _getIconForDestination(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('rumah') || lowerName.contains('home')) {
      return Icons.home;
    } else if (lowerName.contains('mall') || lowerName.contains('market') || lowerName.contains('pasar')) {
      return Icons.shopping_cart;
    } else if (lowerName.contains('sekolah') || lowerName.contains('universitas') || lowerName.contains('kampus') || lowerName.contains('institut')) {
      return Icons.school;
    } else if (lowerName.contains('hospital') || lowerName.contains('rumah sakit') || lowerName.contains('klinik') || lowerName.contains('apotek')) {
      return Icons.local_hospital;
    } else if (lowerName.contains('kantor') || lowerName.contains('office')) {
      return Icons.business;
    } else if (lowerName.contains('station') || lowerName.contains('stasiun')) {
      return Icons.train;
    } else if (lowerName.contains('bandung')) {
      return Icons.location_city;
    } else if (lowerName.contains('jalan') || lowerName.contains('braga')) {
      return Icons.route;
    } else if (lowerName.contains('walk') || lowerName.contains('cihampelas')) {
      return Icons.storefront;
    } else if (lowerName.contains('java') || lowerName.contains('paris')) {
      return Icons.store;
    } else {
      return Icons.place;
    }
  }

  void _onDestinationSelected(Map<String, dynamic> destination) async {
    try {
      // Calculate route from current location to selected destination
      final route = await _routingService.getRoute(
        _currentLocation,
        destination['location'] as Location,
      );

      if (route != null && mounted) {
        // Navigate directly to route result screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RouteResultScreen(
              originLocation: _currentLocation,
              destinationLocation: destination['location'] as Location,
            ),
          ),
        ).then((_) {
          // Refresh popular destinations when returning
          _loadPopularDestinations();
        });
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat menghitung rute ke lokasi ini'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: lightTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFF4A5568),
        body: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Row(
                  children: [
                    // Logo
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: LightModeColors.lightPrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.hexagon,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'KMON',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: LightModeColors.lightPrimary,
                              ),
                    ),
                    const Spacer(),
                    // Profile picture
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ProfileScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Icon(
                            Icons.person,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Banner
              Container(
                width: double.infinity,
                padding:
                    EdgeInsets.only(left: 16, top: 14, right: 16, bottom: 12),
                color: Colors.grey[400],
                child: Text(
                  'ANDA DALAM JANGKAUAN OJEK LOKAL KAWASAN PERMATA BIRU',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
              ),

              // Main content
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),

                      // Main text
                      Text(
                        'Mau pergi-pergi cepet??',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'YUK KITA KMON!!!',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 40),

                      // Search bar
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MainScreen(),
                            ),
                          ).then((_) {
                            // Refresh destinations when returning from map
                            _loadPopularDestinations();
                          });
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF64748B),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search,
                                color: Colors.white70,
                                size: 24,
                              ),
                              const SizedBox(width: 16),
                              Text(
                                'Cari lokasi tujuan',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(
                                      color: Colors.white70,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Popular destinations title
                      Row(
                        children: [
                          Text(
                            'Lokasi Terpopuler',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          if (!_isLoadingDestinations)
                            IconButton(
                              onPressed: _loadPopularDestinations,
                              icon: const Icon(
                                Icons.refresh,
                                color: Colors.white70,
                                size: 20,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Popular destinations
                      Expanded(
                        child: _isLoadingDestinations
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            : _popularDestinations.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.location_off,
                                          size: 64,
                                          color: Colors.white54,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'Belum ada rute yang dibuat',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                color: Colors.white70,
                                              ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Buat rute pertama Anda untuk melihat\nlokasi populer di sini',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: Colors.white54,
                                              ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: _popularDestinations.length,
                                    separatorBuilder: (context, index) =>
                                        const SizedBox(height: 16),
                                    itemBuilder: (context, index) {
                                      final destination = _popularDestinations[index];
                                      return GestureDetector(
                                        onTap: () => _onDestinationSelected(destination),
                                        child: Container(
                                          padding: const EdgeInsets.all(20),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF64748B),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 48,
                                                height: 48,
                                                decoration: BoxDecoration(
                                                  color: LightModeColors.lightPrimary,
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  destination['icon'] as IconData,
                                                  color: Colors.white,
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      destination['name'] as String,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleMedium
                                                          ?.copyWith(
                                                            color: Colors.white,
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      destination['address'] as String,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall
                                                          ?.copyWith(
                                                            color: Colors.white70,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: const CommonBottomNavbar(currentIndex: 0),
      ),
    );
  }
}