import 'package:latlong2/latlong.dart';

class Location {
  final String id;
  final String name;
  final String district;
  final LatLng coordinates;
  final String type;
  final String? fullAddress;
  final String displayName;
  final String address;

  Location({
    String? id,
    String? name,
    String? district,
    required this.coordinates,
    String? type,
    this.fullAddress,
    String? displayName,
    String? address,
  }) : id = id ?? '',
       name = name ?? displayName ?? '',
       district = district ?? '',
       type = type ?? '',
       displayName = displayName ?? name ?? '',
       address = address ?? fullAddress ?? district ?? '';

  factory Location.fromJson(Map<String, dynamic> json) {
    return Location(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      district: json['district'] ?? '',
      coordinates: LatLng(
        json['lat']?.toDouble() ?? 0.0,
        json['lon']?.toDouble() ?? 0.0,
      ),
      type: json['type'] ?? '',
      fullAddress: json['fullAddress'],
      displayName: json['displayName'] ?? json['name'] ?? '',
      address: json['address'] ?? json['fullAddress'] ?? json['district'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'district': district,
      'lat': coordinates.latitude,
      'lon': coordinates.longitude,
      'type': type,
      'fullAddress': fullAddress,
      'displayName': displayName,
      'address': address,
    };
  }

  @override
  String toString() => displayName.isNotEmpty ? displayName : name;
}