import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:latlong2/latlong.dart';
import '../models/route.dart';
import '../models/location.dart';
import '../models/user.dart' as AppUser;
import 'auth_service.dart';
import '../supabase/supabase_config.dart';

class RouteService {
  // Client utama untuk operasi biasa
  SupabaseClient get _supabase => SupabaseConfig.client;

  final AuthService _authService = AuthService();

  // Method untuk mendapatkan client yang sudah authenticated
  Future<SupabaseClient> _getAuthenticatedClient() async {
    final client = SupabaseConfig.client;
    var session = client.auth.currentSession;

    if (session != null) {
      print('?? Using existing authenticated session: ${session.user.id}');
      return client;
    }

    print('?? No active Supabase session detected - attempting to restore...');

    final localUser = await _authService.getCurrentUserLocally();
    if (localUser != null) {
      final ensured = await _authService.ensureSupabaseSession();
      session = client.auth.currentSession;

      if (ensured && session != null) {
        print('? Restored Supabase session for user: ${session.user.id}');
        return client;
      }

      print('?? Failed to restore Supabase session for user ${localUser.id}');
    } else {
      print('?? No local user data available to restore Supabase session');
    }

    try {
      print('?? Attempting anonymous sign-in as fallback...');
      final response = await client.auth.signInAnonymously();
      session = response.session ?? client.auth.currentSession;
      if (session != null) {
        print('? Anonymous session established: ${session.user.id}');
        return client;
      }
      print('?? Anonymous sign-in did not return a session');
    } catch (e) {
      print('?? Anonymous sign-in failed: $e');
    }

    print(
        '?? Using unauthenticated client - database operations may fail due to RLS');
    return client;
  }

  String? _lastError;
  String? get lastError => _lastError;

  // Save route to database (new signature with named parameters)
  Future<bool> saveRoute({
    required String userId,
    required String originName,
    required double originLat,
    required double originLng,
    required String destinationName,
    required double destinationLat,
    required double destinationLng,
    required double distanceKm,
    required double durationMinutes,
    required String routePolyline,
  }) async {
    _lastError = null;

    try {
      print('========== ROUTE SAVE ATTEMPT START ==========');
      print('🚀 Attempting to save route to database...');
      print('🗺️ Route details: $originName → $destinationName');
      print('📊 Distance: ${distanceKm}km, Duration: ${durationMinutes}min');
      print('👤 User ID: $userId');
      print('📍 Polyline length: ${routePolyline.length} chars');

      // Step 1: Debug koneksi Supabase
      print('🔧 Step 1: Debugging Supabase connection...');
      print('🌐 Supabase URL: ${SupabaseConfig.supabaseUrl}');
      print(
          '🔑 Using anon key: ${SupabaseConfig.supabaseAnonKey.substring(0, 20)}...');
      print('👤 Auth user: ${_supabase.auth.currentUser?.id}');
      print('🔐 Session valid: ${_supabase.auth.currentSession != null}');

      try {
        print('🔧 Testing basic database connection...');
        final mainTest = await _supabase.from('users').select('*').limit(1);
        print('? Main database connection successful: $mainTest');
      } catch (e) {
        print('? Main database connection failed: $e');
        print('🔧 Full error object: $e');
        if (e is PostgrestException) {
          print('🔧 PostgrestException details:');
          print('   Code: ${e.code}');
          print('   Message: ${e.message}');
          print('   Details: ${e.details}');
          print('   Hint: ${e.hint}');
        }
        _lastError = 'Tidak dapat terhubung ke database utama: ${e.toString()}';
        return false;
      }

      // Step 2: Test tabel routes dengan anon key
      print('🔧 Step 2: Testing routes table access...');

      try {
        print('🔧 Testing routes table access with authenticated client...');
        final authClient = await _getAuthenticatedClient();
        final routesTest = await authClient.from('routes').select('*').limit(1);
        print(
            '? Routes table accessible with authenticated client: $routesTest');
        print('📊 Found ${routesTest.length} routes');
      } catch (e) {
        print('? Routes table access failed with anon key: $e');
        if (e is PostgrestException) {
          print('🔧 PostgrestException details:');
          print('   Code: ${e.code}');
          print('   Message: ${e.message}');
          print('   Details: ${e.details}');
          print('   Hint: ${e.hint}');

          if (e.code == 'PGRST116' || e.message.contains('does not exist')) {
            _lastError =
                'Tabel routes tidak ditemukan di database. Pastikan tabel sudah dibuat dengan benar.';
            return false;
          }
        }
        _lastError = 'Tidak dapat mengakses tabel routes: ${e.toString()}';
        return false;
      }

      // Step 3: Check if userId is in old format and fix it
      print('🔧 Step 3: Checking and fixing user ID format...');
      if (userId.startsWith('local_')) {
        print('?️ User ID in old format detected: $userId');
        print('🔄 Attempting to find user by phone number instead...');

        final currentUser = await _authService.getCurrentUserLocally();
        if (currentUser != null) {
          print('📱 Local user phone: ${currentUser.phone}');

          final userByPhone = await _supabase
              .from('users')
              .select('id, name, phone')
              .eq('phone', currentUser.phone)
              .maybeSingle();

          if (userByPhone != null) {
            print(
                '? Found user by phone with valid UUID: ${userByPhone['id']}');
            userId = userByPhone['id'];

            final updatedUser = AppUser.User(
              id: userByPhone['id'],
              phone: userByPhone['phone'],
              name: userByPhone['name'],
            );
            await _authService.saveUserLocally(updatedUser);
            print('? Updated local storage with correct UUID');
          } else {
            print('? User not found by phone: ${currentUser.phone}');
            _lastError =
                'User tidak ditemukan di database. Silakan daftar ulang.';
            return false;
          }
        } else {
          _lastError = 'User tidak valid. Silakan login ulang.';
          return false;
        }
      }

      // Step 4: Verify user exists in database with correct UUID using anon key
      print(
          '🔧 Step 4: Verify user exists in database with correct UUID using anon key');
      try {
        final userCheck = await _supabase
            .from('users')
            .select('id, name, phone')
            .eq('id', userId)
            .maybeSingle();

        if (userCheck == null) {
          print(
              '?️ User not found by ID, attempting to find by phone number...');

          final currentUser = await _authService.getCurrentUserLocally();
          if (currentUser != null) {
            print('📱 Local user: ${currentUser.phone}');
            final userByPhone = await _supabase
                .from('users')
                .select('id, name, phone')
                .eq('phone', currentUser.phone)
                .maybeSingle();

            if (userByPhone != null) {
              print(
                  '? User found by phone: ${userByPhone['id']} (${userByPhone['phone']})');
              userId = userByPhone['id'];
            } else {
              print('? User not found by phone either');

              final allUsers = await _supabase
                  .from('users')
                  .select('id, name, phone')
                  .limit(10);
              print('📋 Available users in database: $allUsers');

              _lastError =
                  'User tidak ditemukan di database. Silakan daftar ulang.';
              return false;
            }
          } else {
            _lastError = 'User tidak valid. Silakan login ulang.';
            return false;
          }
        } else {
          print(
              '? User found in database: ${userCheck['name']} (${userCheck['phone']})');
        }
      } catch (e) {
        print('? Error verifying user: $e');
        _lastError = 'Error saat memverifikasi user: ${e.toString()}';
        return false;
      }

      // Step 5: Prepare route data
      print('🔧 Step 5: Preparing route data...');
      final routeData = {
        'user_id': userId,
        'origin_name': originName,
        'origin_lat': originLat,
        'origin_lng': originLng,
        'destination_name': destinationName,
        'destination_lat': destinationLat,
        'destination_lng': destinationLng,
        'distance_km': double.parse(distanceKm.toStringAsFixed(2)),
        'duration_minutes': durationMinutes.round(),
        'route_polyline': routePolyline,
      };

      print('💾 Route data prepared:');
      print('   user_id: ${routeData['user_id']}');
      print('   origin_name: ${routeData['origin_name']}');
      print('   origin_lat: ${routeData['origin_lat']}');
      print('   origin_lng: ${routeData['origin_lng']}');
      print('   destination_name: ${routeData['destination_name']}');
      print('   destination_lat: ${routeData['destination_lat']}');
      print('   destination_lng: ${routeData['destination_lng']}');
      print('   distance_km: ${routeData['distance_km']}');
      print('   duration_minutes: ${routeData['duration_minutes']}');
      print(
          '   route_polyline: ${(routeData['route_polyline'] as String).substring(0, 50)}... (${(routeData['route_polyline'] as String).length} chars)');

      // Step 6A: Test insert dengan authenticated client
      print('🔧 Step 6A: Testing simple insert with authenticated client...');

      // Dapatkan client yang sudah authenticated
      final authClient = await _getAuthenticatedClient();
      final session = authClient.auth.currentSession;

      if (session == null) {
        print(
            '? No active session found even after attempting authentication!');
        _lastError = 'Gagal membuat session untuk database access.';
        return false;
      }

      print('🔐 Active session found for user: ${session.user.id}');
      print('🔐 Session token valid until: ${session.expiresAt}');

      try {
        final testInsert = await authClient
            .from('routes')
            .insert({
              'user_id': userId,
              'origin_name': 'Test Origin',
              'destination_name': 'Test Destination',
              'origin_lat': -6.9175,
              'origin_lng': 107.6191,
              'destination_lat': -6.9175,
              'destination_lng': 107.6191,
              'distance_km': 1.0,
              'duration_minutes': 5,
              'route_polyline': 'test_polyline',
            })
            .select()
            .maybeSingle();
        print(
            '? Test insert with authenticated client successful: $testInsert');

        // Hapus test data
        if (testInsert != null && testInsert['id'] != null) {
          await authClient.from('routes').delete().eq('id', testInsert['id']);
          print('🗑️ Test data cleaned up');
        }
      } catch (e) {
        print('? Authenticated client test insert failed: $e');
        if (e is PostgrestException) {
          print('🔧 PostgrestException details:');
          print('   Code: ${e.code}');
          print('   Message: ${e.message}');
          print('   Details: ${e.details}');
          print('   Hint: ${e.hint}');
        }
        _lastError =
            'Gagal melakukan test insert dengan authenticated client: ${e.toString()}';
        return false;
      }

      // Step 6B: Insert the actual route using authenticated client
      print('🔧 Step 6B: Inserting actual route using authenticated client...');
      print('💾 Executing INSERT query...');

      final result =
          await authClient.from('routes').insert(routeData).select().single();

      print('? INSERT successful!');
      print('📝 Result: $result');
      print('📝 Saved route ID: ${result['id']}');
      print('⏰ Created at: ${result['created_at']}');

      // Step 7: Verify the insert worked using authenticated client
      print('🔧 Step 7: Verifying route was saved...');
      final verifyResult = await authClient
          .from('routes')
          .select('*')
          .eq('id', result['id'])
          .single();
      print('🔍 Verification result: $verifyResult');
      print('? Verification successful - Route found in DB');

      // Step 8: Double check by counting total routes
      print('🔧 Step 8: Final verification - counting total routes...');
      final totalRoutesResponse = await authClient.from('routes').select('*');
      final totalRoutes = totalRoutesResponse.length;
      print('📊 Total routes in database: $totalRoutes');

      print('========== ROUTE SAVE SUCCESS ==========');
      return true;
    } catch (e) {
      print('========== ROUTE SAVE ERROR ==========');
      print('? Error saving route: $e');
      print('🔍 Error type: ${e.runtimeType}');
      print('🔍 Full error details: ${e.toString()}');

      if (e is PostgrestException) {
        print('🔍 PostgrestException details:');
        print('   Code: ${e.code}');
        print('   Message: ${e.message}');
        print('   Details: ${e.details}');
        print('   Hint: ${e.hint}');

        _lastError =
            'Database Error (${e.code}): ${e.message}${e.details != null ? '\nDetails: ${e.details}' : ''}';
      } else {
        _lastError = e.toString();
      }

      if (e.toString().contains('duplicate key') ||
          e.toString().contains('23505')) {
        print('?️ Duplicate route - this is actually OK, route already exists');
        _lastError = null;
        return true;
      }
      if (e.toString().contains('foreign key') ||
          e.toString().contains('23503')) {
        print('?️ User ID foreign key constraint failed');
        print('🔍 This means the user_id does not exist in the users table');
        _lastError =
            'User ID tidak ditemukan di database. User belum terdaftar dengan benar.';

        final currentUser = await _authService.getCurrentUserLocally();
        if (currentUser != null) {
          print(
              '📱 Local user data: ${currentUser.id} - ${currentUser.phone} - ${currentUser.name}');
        }
      }
      if (e.toString().contains('JWT') ||
          e.toString().contains('authorization')) {
        print('🔐 Authorization error - checking authentication credentials');
        _lastError = 'Masalah otorisasi. Silakan login ulang.';
      }
      if (e.toString().contains('column') || e.toString().contains('field')) {
        print('📋 Database schema error - checking routes table structure');
        _lastError = 'Struktur database tidak sesuai. Hubungi admin.';
      }
      if (e.toString().contains('network') ||
          e.toString().contains('connection')) {
        print('🌐 Network connection error');
        _lastError = 'Masalah koneksi internet. Periksa koneksi Anda.';
      }
      if (e.toString().contains('timeout')) {
        print('⏰ Request timeout');
        _lastError = 'Timeout. Server tidak merespons dalam waktu yang wajar.';
      }

      print('========== ROUTE SAVE ERROR END ==========');
      return false;
    }
  }

  List<Location> _getDefaultPopularDestinations() {
    return [
      Location(
        name: 'Bandara Husein Sastranegara',
        coordinates: LatLng(-6.9005, 107.5756),
        address: 'Jl. Raya Bandara Husein No. 89, Bandung',
      ),
      Location(
        name: 'Trans Studio Mall Bandung',
        coordinates: LatLng(-6.9195, 107.6378),
        address: 'Jl. Gatot Subroto No.289, Bandung',
      ),
      Location(
        name: 'Stasiun Bandung',
        coordinates: LatLng(-6.9147, 107.6098),
        address: 'Jl. Stasiun Timur No.1, Bandung',
      ),
      Location(
        name: 'Cihampelas Walk',
        coordinates: LatLng(-6.8971, 107.6039),
        address: 'Jl. Cihampelas No.160, Bandung',
      ),
      Location(
        name: 'Jalan Braga',
        coordinates: LatLng(-6.9175, 107.6092),
        address: 'Jl. Braga, Sumur Bandung, Bandung',
      ),
      Location(
        name: 'Paris Van Java Mall',
        coordinates: LatLng(-6.8941, 107.5794),
        address: 'Jl. Sukajadi No.131-139, Bandung',
      ),
    ];
  }

  // Get popular destinations from saved routes
  Future<List<Location>> getPopularDestinations() async {
    try {
      print('🔍 Fetching popular destinations from database...');

      final authClient = await _getAuthenticatedClient();
      final routes = await authClient
          .from('routes')
          .select('destination_name, destination_lat, destination_lng')
          .limit(100);

      if (routes != null && routes is List && routes.isNotEmpty) {
        print('? Found ${routes.length} routes from database');

        Map<String, Map<String, dynamic>> destinationCounts = {};
        for (final route in routes) {
          final name = route['destination_name'] ?? 'Unknown';
          if (destinationCounts.containsKey(name)) {
            destinationCounts[name]!['count']++;
          } else {
            destinationCounts[name] = {
              'count': 1,
              'lat': route['destination_lat'],
              'lng': route['destination_lng'],
              'name': name,
            };
          }
        }

        final sortedDestinations = destinationCounts.values.toList()
          ..sort((a, b) => b['count'].compareTo(a['count']));

        final popularDestinations = sortedDestinations
            .take(6)
            .map((dest) => Location(
                  name: dest['name'] ?? 'Unknown',
                  coordinates: LatLng(
                    dest['lat']?.toDouble() ?? -6.9175,
                    dest['lng']?.toDouble() ?? 107.6191,
                  ),
                  address: dest['name'] ?? 'Lokasi di Bandung',
                ))
            .toList();

        if (popularDestinations.isNotEmpty) {
          return popularDestinations;
        }
      }

      print(
          '📍 No routes in database yet, returning default popular destinations');
      return _getDefaultPopularDestinations();
    } catch (e) {
      print('? Error fetching popular destinations: $e');
      return _getDefaultPopularDestinations();
    }
  }

  // Get user route statistics
  Future<Map<String, dynamic>> getUserRouteStats(String userId) async {
    try {
      final authClient = await _getAuthenticatedClient();
      final routes = await authClient
          .from('routes')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      if (routes.isEmpty) {
        return {
          'totalRoutes': 0,
          'totalDistance': 0.0,
          'totalDuration': 0.0,
          'mostUsedOrigin': 'N/A',
          'mostUsedDestination': 'N/A',
        };
      }

      double totalDistance = 0;
      double totalDuration = 0;
      Map<String, int> originCounts = {};
      Map<String, int> destinationCounts = {};

      for (final route in routes) {
        totalDistance += route['distance_km']?.toDouble() ?? 0;
        totalDuration += route['duration_minutes']?.toDouble() ?? 0;

        final origin = route['origin_name'] ?? 'Unknown';
        final destination = route['destination_name'] ?? 'Unknown';

        originCounts[origin] = (originCounts[origin] ?? 0) + 1;
        destinationCounts[destination] =
            (destinationCounts[destination] ?? 0) + 1;
      }

      final mostUsedOrigin = originCounts.entries.isNotEmpty
          ? originCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key
          : 'N/A';

      final mostUsedDestination = destinationCounts.entries.isNotEmpty
          ? destinationCounts.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key
          : 'N/A';

      return {
        'totalRoutes': routes.length,
        'totalDistance': totalDistance,
        'totalDuration': totalDuration,
        'mostUsedOrigin': mostUsedOrigin,
        'mostUsedDestination': mostUsedDestination,
      };
    } catch (e) {
      print('? Error getting user route stats: $e');
      return {
        'totalRoutes': 0,
        'totalDistance': 0.0,
        'totalDuration': 0.0,
        'mostUsedOrigin': 'N/A',
        'mostUsedDestination': 'N/A',
      };
    }
  }
}

