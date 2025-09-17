class User {
  final String id;
  final String phone;
  final String? name;
  final String? email;
  final String? profilePictureUrl;
  final DateTime? dateOfBirth;
  final String? gender;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;
  final bool isDriver;
  final String? driverLicenseNumber;
  final String? vehicleType;
  final String? vehiclePlateNumber;
  final String? vehicleColor;
  final String? vehicleModel;
  final double driverRating;
  final int totalRides;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  User({
    required this.id,
    required this.phone,
    this.name,
    this.email,
    this.profilePictureUrl,
    this.dateOfBirth,
    this.gender,
    this.address,
    this.city,
    this.province,
    this.postalCode,
    this.isDriver = false,
    this.driverLicenseNumber,
    this.vehicleType,
    this.vehiclePlateNumber,
    this.vehicleColor,
    this.vehicleModel,
    this.driverRating = 0.0,
    this.totalRides = 0,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      phone: json['phone'] ?? '',
      name: json['name'],
      email: json['email'],
      profilePictureUrl: json['profile_picture_url'],
      dateOfBirth: json['date_of_birth'] != null 
          ? DateTime.parse(json['date_of_birth']) : null,
      gender: json['gender'],
      address: json['address'],
      city: json['city'],
      province: json['province'],
      postalCode: json['postal_code'],
      isDriver: json['is_driver'] ?? false,
      driverLicenseNumber: json['driver_license_number'],
      vehicleType: json['vehicle_type'],
      vehiclePlateNumber: json['vehicle_plate_number'],
      vehicleColor: json['vehicle_color'],
      vehicleModel: json['vehicle_model'],
      driverRating: (json['driver_rating'] ?? 0.0).toDouble(),
      totalRides: json['total_rides'] ?? 0,
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'name': name,
      'email': email,
      'profile_picture_url': profilePictureUrl,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'gender': gender,
      'address': address,
      'city': city,
      'province': province,
      'postal_code': postalCode,
      'is_driver': isDriver,
      'driver_license_number': driverLicenseNumber,
      'vehicle_type': vehicleType,
      'vehicle_plate_number': vehiclePlateNumber,
      'vehicle_color': vehicleColor,
      'vehicle_model': vehicleModel,
      'driver_rating': driverRating,
      'total_rides': totalRides,
      'is_active': isActive,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  User copyWith({
    String? id,
    String? phone,
    String? name,
    String? email,
    String? profilePictureUrl,
    DateTime? dateOfBirth,
    String? gender,
    String? address,
    String? city,
    String? province,
    String? postalCode,
    bool? isDriver,
    String? driverLicenseNumber,
    String? vehicleType,
    String? vehiclePlateNumber,
    String? vehicleColor,
    String? vehicleModel,
    double? driverRating,
    int? totalRides,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      name: name ?? this.name,
      email: email ?? this.email,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      postalCode: postalCode ?? this.postalCode,
      isDriver: isDriver ?? this.isDriver,
      driverLicenseNumber: driverLicenseNumber ?? this.driverLicenseNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      vehiclePlateNumber: vehiclePlateNumber ?? this.vehiclePlateNumber,
      vehicleColor: vehicleColor ?? this.vehicleColor,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      driverRating: driverRating ?? this.driverRating,
      totalRides: totalRides ?? this.totalRides,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}