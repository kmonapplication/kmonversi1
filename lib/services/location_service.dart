import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:venturepath/models/location.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  static const String _nominatimBaseUrl = 'https://nominatim.openstreetmap.org/search';
  
  // Cache for API results
  final Map<String, List<Location>> _cache = {};
  
  /// Simple API-only search method
  Future<List<Location>> searchLocations(String query) async {
    if (query.isEmpty) return [];
    
    return await _searchWithAPI(query);
  }
  
  /// Simple API search
  Future<List<Location>> _searchWithAPI(String query) async {
    final queryKey = query.toLowerCase().trim();
    
    // Check cache first
    if (_cache.containsKey(queryKey)) {
      return _cache[queryKey]!;
    }
    
    try {
      final uri = Uri.parse(_nominatimBaseUrl).replace(queryParameters: {
        'q': '$query bandung',
        'format': 'json',
        'limit': '10',
        'addressdetails': '1',
        'countrycodes': 'id',
        'viewbox': '107.2,-7.5,108.2,-6.4',
        'bounded': '0',
        'accept-language': 'id,en',
        'dedupe': '1',
      });
        
      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'VenturePath/1.0 (Flutter App)',
        },
      ).timeout(const Duration(seconds: 5));
      
      if (response.statusCode != 200) {
        return [];
      }
      
      final List<dynamic> results = json.decode(response.body);
      
      final locations = results.map<Location>((result) {
        final lat = double.tryParse(result['lat'].toString()) ?? 0.0;
        final lon = double.tryParse(result['lon'].toString()) ?? 0.0;
        
        final address = result['address'] as Map<String, dynamic>? ?? {};
        final displayName = result['display_name'] as String? ?? '';
        
        return Location(
          id: result['place_id']?.toString() ?? '',
          name: _extractLocationName(result, address),
          district: _extractDistrict(address),
          coordinates: LatLng(lat, lon),
          type: _determineLocationType(result),
          fullAddress: displayName,
        );
      }).where((location) => 
        location.coordinates.latitude != 0.0 && 
        location.coordinates.longitude != 0.0 &&
        location.name.isNotEmpty
      ).take(8).toList();
      
      // Cache the results
      _cache[queryKey] = locations;
      
      return locations;
    } catch (e) {
      print('Error searching locations: $e');
      return [];
    }
  }
  
  String _determineLocationType(Map<String, dynamic> result) {
    final category = result['category'] as String? ?? '';
    final type = result['type'] as String? ?? '';
    final classType = result['class'] as String? ?? '';
    
    switch (classType) {
      case 'amenity':
        switch (type) {
          case 'hospital': case 'clinic': return 'hospital';
          case 'school': case 'university': case 'college': return 'university';
          case 'marketplace': return 'market';
          case 'restaurant': case 'cafe': case 'food_court': return 'restaurant';
          case 'fuel': return 'fuel';
          case 'bank': return 'bank';
          case 'atm': return 'atm';
          case 'pharmacy': return 'pharmacy';
          case 'post_office': return 'post_office';
          default: return 'amenity';
        }
      case 'shop': return 'shopping';
      case 'tourism': return 'landmark';
      case 'leisure': return 'park';
      case 'place':
        switch (type) {
          case 'city': case 'town': return 'city';
          case 'village': case 'hamlet': return 'village';
          case 'suburb': case 'neighbourhood': return 'district';
          default: return 'place';
        }
      case 'highway': return 'road';
      case 'railway': return 'station';
      case 'aeroway': return 'airport';
      default: return 'location';
    }
  }
  
  String _extractDistrict(Map<String, dynamic> address) {
    return address['suburb'] ?? 
           address['neighbourhood'] ?? 
           address['district'] ?? 
           address['subdistrict'] ??
           address['city_district'] ??
           address['city'] ?? 
           'Bandung';
  }
  
  String _extractLocationName(Map<String, dynamic> result, Map<String, dynamic> address) {
    String name = result['name'] as String? ?? '';
    
    if (name.isEmpty) {
      name = address['name'] ??
             address['amenity'] ??
             address['shop'] ??
             address['tourism'] ??
             address['leisure'] ??
             address['road'] ??
             address['suburb'] ??
             address['neighbourhood'] ??
             result['display_name']?.toString().split(',').first ??
             'Unknown Location';
    }
    
    return name;
  }
  
  /// Reverse geocoding
  Future<Location?> reverseGeocode(LatLng coordinates) async {
    try {
      final uri = Uri.parse('https://nominatim.openstreetmap.org/reverse').replace(queryParameters: {
        'lat': coordinates.latitude.toString(),
        'lon': coordinates.longitude.toString(),
        'format': 'json',
        'addressdetails': '1',
        'accept-language': 'id,en',
      });
      
      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'VenturePath/1.0 (Flutter App)',
        },
      );
      
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        final address = result['address'] as Map<String, dynamic>? ?? {};
        
        return Location(
          id: result['place_id']?.toString() ?? '',
          name: _extractLocationName(result, address),
          district: _extractDistrict(address),
          coordinates: coordinates,
          type: _determineLocationType(result),
          fullAddress: result['display_name'] as String? ?? '',
        );
      }
    } catch (e) {
      print('Error in reverse geocoding: $e');
    }
    return null;
  }
  
  /// Get location by name
  Future<Location?> getLocationByName(String name) async {
    final results = await searchLocations(name);
    if (results.isNotEmpty) {
      for (final location in results) {
        if (location.name.toLowerCase() == name.toLowerCase()) {
          return location;
        }
      }
      return results.first;
    }
    return null;
  }
  
  /// Clear cache
  void clearCache() {
    _cache.clear();
    print('LocationService: Cache cleared');
  }
}