import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// Supabase configuration for KMON VenturePath application
class SupabaseConfig {
  static const String supabaseUrl = 'https://qjpeficetzrqzrvmczxk.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFqcGVmaWNldHpycXpydm1jenhrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTc5MjgxODIsImV4cCI6MjA3MzUwNDE4Mn0.D9VtMYkIZhW7RD3xvAcq-pXhQBrF5zI-A_0gZmVoGvA';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      debug: kDebugMode,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
  static GoTrueClient get auth => client.auth;
}

/// Authentication service for KMON VenturePath - supports phone auth with OTP
class SupabaseAuth {
  /// Sign in with phone number (sends OTP)
  static Future<void> signInWithPhone(String phoneNumber) async {
    try {
      await SupabaseConfig.auth.signInWithOtp(
        phone: phoneNumber,
      );
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  /// Verify OTP for phone authentication
  static Future<AuthResponse> verifyOTP({
    required String phoneNumber,
    required String token,
  }) async {
    try {
      final response = await SupabaseConfig.auth.verifyOTP(
        phone: phoneNumber,
        token: token,
        type: OtpType.sms,
      );

      // Create user profile after successful verification
      if (response.user != null) {
        await _createUserProfile(response.user!, {
          'phone_number': phoneNumber,
        });
      }

      return response;
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  /// Sign up with email and password (backup method)
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    Map<String, dynamic>? userData,
  }) async {
    try {
      final response = await SupabaseConfig.auth.signUp(
        email: email,
        password: password,
        data: userData,
      );

      // Optional: Create user profile after successful signup
      if (response.user != null) {
        await _createUserProfile(response.user!, userData);
      }

      return response;
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  /// Sign in with email and password (backup method)
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await SupabaseConfig.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  /// Sign out current user
  static Future<void> signOut() async {
    try {
      await SupabaseConfig.auth.signOut();
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  /// Reset password
  static Future<void> resetPassword(String email) async {
    try {
      await SupabaseConfig.auth.resetPasswordForEmail(email);
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  /// Get current user
  static User? get currentUser => SupabaseConfig.auth.currentUser;

  /// Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;

  /// Auth state changes stream
  static Stream<AuthState> get authStateChanges =>
      SupabaseConfig.auth.onAuthStateChange;

  /// Create user profile in database for KMON passengers
  static Future<void> _createUserProfile(
    User user,
    Map<String, dynamic>? userData,
  ) async {
    try {
      // Check if profile already exists
      final existingUser = await SupabaseService.selectSingle(
        'users',
        filters: {'id': user.id},
      );

      if (existingUser == null) {
        await SupabaseService.insert('users', {
          'id': user.id,
          'email': user.email,
          'phone': userData?['phone_number'] ?? userData?['phone'],
          'name': userData?['full_name'] ?? userData?['name'],
          'is_driver': false, // Default to passenger
          'is_active': true,
        });
      }
    } catch (e) {
      debugPrint('Error creating user profile: ${e}');
      // Don't throw here to avoid breaking the signup flow
    }
  }

  /// Get user profile from database
  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      return await SupabaseService.selectSingle(
        'users',
        filters: {'id': userId},
      );
    } catch (e) {
      debugPrint('Error getting user profile: ${e}');
      return null;
    }
  }

  /// Update user profile
  static Future<void> updateUserProfile(
    String userId,
    Map<String, dynamic> data,
  ) async {
    try {
      data['updated_at'] = DateTime.now().toIso8601String();
      await SupabaseService.update(
        'users',
        data,
        filters: {'id': userId},
      );
    } catch (e) {
      throw 'Gagal memperbarui profil: ${e.toString()}';
    }
  }

  /// Handle authentication errors
  static String _handleAuthError(dynamic error) {
    if (error is AuthException) {
      switch (error.message) {
        case 'Invalid login credentials':
          return 'Email atau password salah';
        case 'Email not confirmed':
          return 'Silakan periksa email dan konfirmasi akun Anda';
        case 'User not found':
          return 'Tidak ada akun dengan email ini';
        case 'Signup requires a valid password':
          return 'Password minimal 6 karakter';
        case 'Too many requests':
          return 'Terlalu banyak percobaan. Coba lagi nanti';
        case 'Invalid phone number format':
          return 'Format nomor telepon tidak valid';
        case 'SMS sending failed':
          return 'Gagal mengirim SMS. Periksa nomor telepon Anda';
        case 'Invalid OTP':
          return 'Kode OTP salah. Silakan coba lagi';
        case 'OTP expired':
          return 'Kode OTP telah kedaluwarsa. Minta kode baru';
        default:
          return 'Kesalahan autentikasi: ${error.message}';
      }
    } else if (error is PostgrestException) {
      return 'Kesalahan database: ${error.message}';
    } else {
      return 'Kesalahan jaringan. Periksa koneksi internet Anda';
    }
  }
}

/// Generic database service for CRUD operations
class SupabaseService {
  /// Select multiple records from a table
  static Future<List<Map<String, dynamic>>> select(
    String table, {
    String? select,
    Map<String, dynamic>? filters,
    String? orderBy,
    bool ascending = true,
    int? limit,
  }) async {
    try {
      dynamic query = SupabaseConfig.client.from(table).select(select ?? '*');

      // Apply filters
      if (filters != null) {
        for (final entry in filters.entries) {
          query = query.eq(entry.key, entry.value);
        }
      }

      // Apply ordering
      if (orderBy != null) {
        query = query.order(orderBy, ascending: ascending);
      }

      // Apply limit
      if (limit != null) {
        query = query.limit(limit);
      }

      return await query;
    } catch (e) {
      throw _handleDatabaseError('select', table, e);
    }
  }

  /// Select a single record from a table
  static Future<Map<String, dynamic>?> selectSingle(
    String table, {
    String? select,
    required Map<String, dynamic> filters,
  }) async {
    try {
      dynamic query = SupabaseConfig.client.from(table).select(select ?? '*');

      for (final entry in filters.entries) {
        query = query.eq(entry.key, entry.value);
      }

      return await query.maybeSingle();
    } catch (e) {
      throw _handleDatabaseError('selectSingle', table, e);
    }
  }

  /// Insert a record into a table
  static Future<List<Map<String, dynamic>>> insert(
    String table,
    Map<String, dynamic> data,
  ) async {
    try {
      return await SupabaseConfig.client.from(table).insert(data).select();
    } catch (e) {
      throw _handleDatabaseError('insert', table, e);
    }
  }

  /// Insert multiple records into a table
  static Future<List<Map<String, dynamic>>> insertMultiple(
    String table,
    List<Map<String, dynamic>> data,
  ) async {
    try {
      return await SupabaseConfig.client.from(table).insert(data).select();
    } catch (e) {
      throw _handleDatabaseError('insertMultiple', table, e);
    }
  }

  /// Update records in a table
  static Future<List<Map<String, dynamic>>> update(
    String table,
    Map<String, dynamic> data, {
    required Map<String, dynamic> filters,
  }) async {
    try {
      dynamic query = SupabaseConfig.client.from(table).update(data);

      for (final entry in filters.entries) {
        query = query.eq(entry.key, entry.value);
      }

      return await query.select();
    } catch (e) {
      throw _handleDatabaseError('update', table, e);
    }
  }

  /// Delete records from a table
  static Future<void> delete(
    String table, {
    required Map<String, dynamic> filters,
  }) async {
    try {
      dynamic query = SupabaseConfig.client.from(table).delete();

      for (final entry in filters.entries) {
        query = query.eq(entry.key, entry.value);
      }

      await query;
    } catch (e) {
      throw _handleDatabaseError('delete', table, e);
    }
  }

  /// Get direct table reference for complex queries
  static SupabaseQueryBuilder from(String table) =>
      SupabaseConfig.client.from(table);

  /// Handle database errors
  static String _handleDatabaseError(
    String operation,
    String table,
    dynamic error,
  ) {
    if (error is PostgrestException) {
      return 'Gagal $operation dari $table: ${error.message}';
    } else {
      return 'Gagal $operation dari $table: ${error.toString()}';
    }
  }

  // === KMON Specific Methods ===

  /// Create a new ride request
  static Future<Map<String, dynamic>> createRideRequest({
    required String passengerId,
    required String pickupAddress,
    required double pickupLatitude,
    required double pickupLongitude,
    required String destinationAddress,
    required double destinationLatitude,
    required double destinationLongitude,
    required double estimatedDistance,
    required int estimatedDuration,
    required double estimatedFare,
  }) async {
    try {
      final result = await insert('rides', {
        'passenger_id': passengerId,
        'pickup_address': pickupAddress,
        'pickup_latitude': pickupLatitude,
        'pickup_longitude': pickupLongitude,
        'destination_address': destinationAddress,
        'destination_latitude': destinationLatitude,
        'destination_longitude': destinationLongitude,
        'estimated_distance': estimatedDistance,
        'estimated_duration': estimatedDuration,
        'estimated_fare': estimatedFare,
        'status': 'searching_driver',
        'created_at': DateTime.now().toIso8601String(),
      });
      return result.first;
    } catch (e) {
      throw 'Gagal membuat permintaan perjalanan: ${e.toString()}';
    }
  }

  /// Find available drivers near pickup location
  static Future<List<Map<String, dynamic>>> findAvailableDrivers({
    required double latitude,
    required double longitude,
    double radius = 5.0, // km
  }) async {
    try {
      // This would need a more complex spatial query in real implementation
      // For now, we'll get all available drivers
      return await select(
        'drivers',
        filters: {'is_available': true, 'is_active': true},
        orderBy: 'created_at',
        limit: 10,
      );
    } catch (e) {
      throw 'Gagal mencari driver tersedia: ${e.toString()}';
    }
  }

  /// Update ride status
  static Future<void> updateRideStatus(String rideId, String status) async {
    try {
      await update(
        'rides',
        {
          'status': status,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': rideId},
      );
    } catch (e) {
      throw 'Gagal memperbarui status perjalanan: ${e.toString()}';
    }
  }

  /// Assign driver to ride
  static Future<void> assignDriverToRide(String rideId, String driverId) async {
    try {
      await update(
        'rides',
        {
          'driver_id': driverId,
          'status': 'driver_assigned',
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': rideId},
      );

      // Update driver availability
      await update(
        'drivers',
        {'is_available': false},
        filters: {'id': driverId},
      );
    } catch (e) {
      throw 'Gagal menugaskan driver: ${e.toString()}';
    }
  }

  /// Get user's ride history
  static Future<List<Map<String, dynamic>>> getUserRideHistory(
    String userId, {
    int limit = 20,
  }) async {
    try {
      return await select(
        'rides',
        filters: {'passenger_id': userId},
        orderBy: 'created_at',
        ascending: false,
        limit: limit,
      );
    } catch (e) {
      throw 'Gagal mengambil riwayat perjalanan: ${e.toString()}';
    }
  }
}
