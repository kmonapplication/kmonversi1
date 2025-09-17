class DriverModel {
  final String id;
  final String userId; // References users table
  final String licenseNumber;
  final String vehicleType; // ojek, mobil, etc.
  final String vehiclePlate;
  final String vehicleBrand;
  final String vehicleModel;
  final String? vehicleColor;
  final double? currentLatitude;
  final double? currentLongitude;
  final bool isAvailable;
  final bool isActive;
  final bool isVerified;
  final double rating;
  final int totalRides;
  final DateTime createdAt;
  final DateTime updatedAt;

  DriverModel({
    required this.id,
    required this.userId,
    required this.licenseNumber,
    required this.vehicleType,
    required this.vehiclePlate,
    required this.vehicleBrand,
    required this.vehicleModel,
    this.vehicleColor,
    this.currentLatitude,
    this.currentLongitude,
    this.isAvailable = true,
    this.isActive = true,
    this.isVerified = false,
    this.rating = 0.0,
    this.totalRides = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: json['id'],
      userId: json['user_id'],
      licenseNumber: json['license_number'],
      vehicleType: json['vehicle_type'],
      vehiclePlate: json['vehicle_plate'],
      vehicleBrand: json['vehicle_brand'],
      vehicleModel: json['vehicle_model'],
      vehicleColor: json['vehicle_color'],
      currentLatitude: json['current_latitude']?.toDouble(),
      currentLongitude: json['current_longitude']?.toDouble(),
      isAvailable: json['is_available'] ?? true,
      isActive: json['is_active'] ?? true,
      isVerified: json['is_verified'] ?? false,
      rating: json['rating']?.toDouble() ?? 0.0,
      totalRides: json['total_rides'] ?? 0,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'license_number': licenseNumber,
      'vehicle_type': vehicleType,
      'vehicle_plate': vehiclePlate,
      'vehicle_brand': vehicleBrand,
      'vehicle_model': vehicleModel,
      'vehicle_color': vehicleColor,
      'current_latitude': currentLatitude,
      'current_longitude': currentLongitude,
      'is_available': isAvailable,
      'is_active': isActive,
      'is_verified': isVerified,
      'rating': rating,
      'total_rides': totalRides,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  DriverModel copyWith({
    String? id,
    String? userId,
    String? licenseNumber,
    String? vehicleType,
    String? vehiclePlate,
    String? vehicleBrand,
    String? vehicleModel,
    String? vehicleColor,
    double? currentLatitude,
    double? currentLongitude,
    bool? isAvailable,
    bool? isActive,
    bool? isVerified,
    double? rating,
    int? totalRides,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DriverModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
      vehicleBrand: vehicleBrand ?? this.vehicleBrand,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleColor: vehicleColor ?? this.vehicleColor,
      currentLatitude: currentLatitude ?? this.currentLatitude,
      currentLongitude: currentLongitude ?? this.currentLongitude,
      isAvailable: isAvailable ?? this.isAvailable,
      isActive: isActive ?? this.isActive,
      isVerified: isVerified ?? this.isVerified,
      rating: rating ?? this.rating,
      totalRides: totalRides ?? this.totalRides,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get canAcceptRides => isActive && isVerified && isAvailable;
  String get ratingText => rating > 0 ? rating.toStringAsFixed(1) : 'Baru';
  String get vehicleInfo => '$vehicleBrand $vehicleModel ($vehiclePlate)';
}