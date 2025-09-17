import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/location_autocomplete.dart';
import '../models/location.dart';
import '../theme.dart';
import 'route_result_screen.dart';

class DestinationSearchScreen extends StatefulWidget {
  final Location? originLocation;
  final Location? preselectedDestination;
  
  const DestinationSearchScreen({
    super.key,
    this.originLocation,
    this.preselectedDestination,
  });

  @override
  State<DestinationSearchScreen> createState() => _DestinationSearchScreenState();
}

class _DestinationSearchScreenState extends State<DestinationSearchScreen> {
  @override
  void initState() {
    super.initState();
    // If preselected destination is provided, navigate directly to route result
    if (widget.preselectedDestination != null && widget.originLocation != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => RouteResultScreen(
              originLocation: widget.originLocation!,
              destinationLocation: widget.preselectedDestination!,
            ),
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        backgroundColor: Colors.grey[200],
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mau ke mana?',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 28,
              ),
            ),
            const SizedBox(height: 24),
            LocationAutocomplete(
              hintText: 'Cari alamat tujuan',
              prefixIcon: Icons.search,
              autoFocus: true,
              onLocationSelected: (location) {
                if (location != null && widget.originLocation != null) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RouteResultScreen(
                        originLocation: widget.originLocation!,
                        destinationLocation: location,
                      ),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Lokasi Terkini',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _buildQuickLocationItem(
              icon: Icons.home,
              title: 'Rumah',
              subtitle: 'Jl. Pasteur No. 25, Bandung',
            ),
            _buildQuickLocationItem(
              icon: Icons.work,
              title: 'Kantor',
              subtitle: 'Jl. Asia Afrika No. 8, Bandung',
            ),
            _buildQuickLocationItem(
              icon: Icons.local_hospital,
              title: 'RS Hasan Sadikin',
              subtitle: 'Jl. Pasteur No. 38, Bandung',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickLocationItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          // Create location from quick location
          final location = Location(
            displayName: title,
            address: subtitle,
            coordinates: const LatLng(-6.9175, 107.6191), // Default Bandung center
          );
          
          if (widget.originLocation != null) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => RouteResultScreen(
                  originLocation: widget.originLocation!,
                  destinationLocation: location,
                ),
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}