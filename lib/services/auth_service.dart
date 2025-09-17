import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/user.dart' as AppUser;

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Simpan data user lokal untuk backup
  Future<void> saveUserLocally(AppUser.User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', user.id);
    await prefs.setString('user_phone', user.phone);
    await prefs.setString('user_name', user.name ?? '');
    await prefs.setBool('is_logged_in', true);
    print('? User saved locally: ${user.phone}');
  }

  Future<AppUser.User?> getCurrentUserLocally() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('is_logged_in') ?? false;

    if (!isLoggedIn) return null;

    return AppUser.User(
      id: prefs.getString('user_id') ?? '',
      phone: prefs.getString('user_phone') ?? '',
      name: prefs.getString('user_name'),
    );
  }

  Future<void> clearUserLocally() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    print('? Local user data cleared');
  }

  // Method saveUser untuk backward compatibility
  Future<void> saveUser(AppUser.User user) async {
    await saveUserLocally(user);
  }

  Future<bool> isLoggedIn() async {
    try {
      // Cek Supabase auth session
      final session = _supabase.auth.currentSession;
      if (session != null) {
        return true;
      }

      // Fallback ke local storage
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('is_logged_in') ?? false;
    } catch (e) {
      print('? Error checking login status: $e');
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('is_logged_in') ?? false;
    }
  }

  // Cek apakah nomor sudah terdaftar dengan berbagai format
  Future<bool> checkIfPhoneExists(String phoneNumber) async {
    try {
      print('🔍 Checking for user with phone: $phoneNumber');

      // Format nomor telepon ke berbagai kemungkinan format dengan berbagai panjang
      List<String> phoneVariations = _generatePhoneVariations(phoneNumber);

      // Coba semua variasi format
      for (String variation in phoneVariations) {
        try {
          final existingUser = await _supabase
              .from('users')
              .select('id, phone')
              .eq('phone', variation)
              .maybeSingle();

          if (existingUser != null) {
            print(
                '? User found with phone format: $variation (length: ${variation.length})');
            return true;
          }
        } catch (e) {
          print('⚠️ Error checking variation $variation: $e');
        }
      }

      print('🔍 Query result: null');
      print('🔍 Trying alternative formats: $phoneVariations');
      return false;
    } catch (e) {
      print('? Error checking phone exists: $e');
      return false;
    }
  }

  // Helper function untuk generate variasi nomor telepon dengan berbagai panjang
  List<String> _generatePhoneVariations(String phoneNumber) {
    List<String> variations = [];
    String cleanPhone =
        phoneNumber.replaceAll(RegExp(r'[^\d+]'), ''); // Hapus spasi, dash, dll

    // Tambahkan format asli
    variations.add(cleanPhone);

    // Jika dimulai dengan 08 (11 digit)
    if (cleanPhone.startsWith('08') && cleanPhone.length >= 10) {
      variations
          .add('+62' + cleanPhone.substring(1)); // +6281234567890 (14 digit)
      variations
          .add('62' + cleanPhone.substring(1)); // 6281234567890 (13 digit)
    }

    // Jika dimulai dengan 8 (tanpa 0)
    if (cleanPhone.startsWith('8') &&
        !cleanPhone.startsWith('+') &&
        cleanPhone.length >= 9) {
      variations
          .add('+628' + cleanPhone.substring(1)); // +62812345678 (13 digit)
      variations.add('628' + cleanPhone.substring(1)); // 62812345678 (12 digit)
      variations.add('08' + cleanPhone.substring(1)); // 0812345678 (11 digit)
    }

    // Jika dimulai dengan +62 (14 digit)
    if (cleanPhone.startsWith('+62')) {
      variations.add(cleanPhone.substring(1)); // 6281234567890 (13 digit)
      variations.add('0' + cleanPhone.substring(3)); // 081234567890 (12 digit)
    }

    // Jika dimulai dengan 62 (13 digit)
    if (cleanPhone.startsWith('62') && !cleanPhone.startsWith('+')) {
      variations.add('+' + cleanPhone); // +6281234567890 (14 digit)
      variations.add('0' + cleanPhone.substring(2)); // 081234567890 (12 digit)
    }

    // Remove duplicates
    return variations.toSet().toList();
  }

  // Fungsi untuk cek dan kirim OTP (untuk registrasi atau login)
  Future<Map<String, dynamic>> sendOTP(String phoneNumber) async {
    try {
      print('📱 Sending OTP for: $phoneNumber');

      // Format nomor telepon untuk Indonesia
      String formattedPhone = phoneNumber;
      if (phoneNumber.startsWith('08')) {
        formattedPhone = '+62' + phoneNumber.substring(1);
      } else if (phoneNumber.startsWith('62')) {
        formattedPhone = '+' + phoneNumber;
      } else if (!phoneNumber.startsWith('+')) {
        formattedPhone = '+62' + phoneNumber;
      }

      print('📱 Formatted phone: $formattedPhone');

      // Cek apakah nomor sudah terdaftar dengan berbagai format
      bool isExistingUser = await checkIfPhoneExists(formattedPhone);

      if (isExistingUser) {
        print('? Existing user detected, sending login OTP');
      } else {
        print('? New user detected, sending registration OTP');
      }

      // Untuk development: langsung return sukses tanpa mengirim SMS
      // Di production, gunakan: await _supabase.auth.signInWithOtp(phone: formattedPhone)

      print('? OTP sent successfully (development mode)');
      return {
        'success': true,
        'message':
            isExistingUser ? 'OTP sent for login' : 'OTP sent for registration',
        'phone': formattedPhone,
        'isExistingUser': isExistingUser
      };
    } catch (e) {
      print('? Send OTP error: $e');
      return {'success': false, 'message': 'Failed to send OTP: $e'};
    }
  }

  // Backward compatibility
  Future<Map<String, dynamic>> registerWithPhone(String phoneNumber) async {
    return await sendOTP(phoneNumber);
  }

  // Verifikasi OTP dengan Supabase Auth
  Future<Map<String, dynamic>> verifyOTP(String phoneNumber, String otp,
      {bool isNewUser = true}) async {
    try {
      print(
          '🔐 Verifying OTP for: $phoneNumber with code: $otp (isNewUser: $isNewUser)');

      // Format nomor telepon
      String formattedPhone = phoneNumber;
      if (phoneNumber.startsWith('08')) {
        formattedPhone = '+62' + phoneNumber.substring(1);
      } else if (phoneNumber.startsWith('62')) {
        formattedPhone = '+' + phoneNumber;
      } else if (!phoneNumber.startsWith('+')) {
        formattedPhone = '+62' + phoneNumber;
      }

      // Development mode dengan dummy OTP + Supabase Session
      if (otp == '123456') {
        try {
          final sessionReady = await ensureSupabaseSession();
          if (!sessionReady) {
            return {'success': false, 'message': 'Gagal membuat sesi Supabase'};
          }

          final authSession = _supabase.auth.currentSession;
          final authUser = authSession?.user;
          if (authUser == null) {
            return {
              'success': false,
              'message': 'Supabase session tidak tersedia'
            };
          }

          final authUserId = authUser.id;
          Map<String, dynamic>? existingUserData;
          bool createdNewUser = false;

          final phoneVariations = _generatePhoneVariations(formattedPhone);
          if (!phoneVariations.contains(formattedPhone)) {
            phoneVariations.insert(0, formattedPhone);
          }

          for (final variation in phoneVariations) {
            try {
              final userData = await _supabase
                  .from('users')
                  .select()
                  .eq('phone', variation)
                  .maybeSingle();

              if (userData != null) {
                existingUserData = userData;
                print('? Found existing user with phone format: $variation');
                break;
              }
            } catch (e) {
              print('?? Error checking variation $variation: $e');
            }
          }

          final nowIso = DateTime.now().toIso8601String();

          if (existingUserData == null) {
            final userData = {
              'id': authUserId,
              'auth_id': authUserId,
              'phone': formattedPhone,
              'name': null,
              'email': null,
              'is_active': true,
              'is_driver': false,
              'created_at': nowIso,
              'updated_at': nowIso,
            };

            try {
              await _supabase.from('users').insert(userData);
              print(
                  '? New user successfully saved to database: $formattedPhone');
              existingUserData = userData;
              createdNewUser = true;
            } catch (dbError) {
              print('? Database insert failed: $dbError');
              return {
                'success': false,
                'message': 'Gagal menyimpan user baru: ${dbError.toString()}'
              };
            }
          } else {
            final currentDbId = existingUserData['id'];
            if (currentDbId != authUserId) {
              try {
                await _supabase
                    .from('users')
                    .update({'id': authUserId}).eq('id', currentDbId);
                print('?? Updated user id to match auth user: $authUserId');
              } catch (e) {
                print('?? Failed to align user id: $e');
              }
            }

            try {
              await _supabase.from('users').update({
                'auth_id': authUserId,
                'phone': formattedPhone,
                'updated_at': nowIso,
              }).eq('id', authUserId);
            } catch (e) {
              print('?? Failed to update user metadata: $e');
            }

            try {
              existingUserData = await _supabase
                  .from('users')
                  .select()
                  .eq('id', authUserId)
                  .maybeSingle();
            } catch (e) {
              print('?? Failed to refresh user data after update: $e');
            }
          }

          final user = AppUser.User(
            id: authUserId,
            phone: formattedPhone,
            name: existingUserData?['name'],
            email: existingUserData?['email'],
          );

          await saveUserLocally(user);

          isNewUser = createdNewUser;

          return {
            'success': true,
            'message': createdNewUser
                ? 'Verification successful - Account created'
                : 'Login successful',
            'user': user,
            'isNewUser': createdNewUser,
          };
        } catch (supabaseError) {
          print(
              '? ${isNewUser ? "Registration" : "Login"} failed: $supabaseError');
          return {
            'success': false,
            'message':
                '${isNewUser ? "Registration" : "Login"} failed: $supabaseError'
          };
        }
      } else {
        print('? Invalid OTP code');
        return {'success': false, 'message': 'Invalid OTP code'};
      }
    } catch (e) {
      print('? OTP verification error: $e');
      return {'success': false, 'message': 'Verification failed: $e'};
    }
  }

  // Update profil user
  Future<Map<String, dynamic>> updateUserProfile(AppUser.User user) async {
    try {
      print('👤 Updating profile for: ${user.phone}');

      try {
        // Coba update di Supabase
        await _supabase.from('users').update({
          'name': user.name,
          'email': user.email,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', user.id);

        print('? Profile updated in database');
      } catch (dbError) {
        print('⚠️ Database update failed, using local storage: $dbError');
      }

      // Simpan/update user secara lokal sebagai backup
      await saveUserLocally(user);

      print('? Profile updated successfully');
      return {
        'success': true,
        'message': 'Profile updated successfully',
        'user': user
      };
    } catch (e) {
      print('? Profile update error: $e');
      return {'success': false, 'message': 'Profile update failed: $e'};
    }
  }

  // Get current user
  Future<AppUser.User?> getCurrentUser() async {
    try {
      print('🔍 Getting current user...');

      // Cek Supabase session
      final session = _supabase.auth.currentSession;
      print('📱 Supabase session: ${session != null ? "Active" : "Not found"}');

      if (session != null) {
        print('🎫 Session user ID: ${session.user.id}');
        print('📞 Session user phone: ${session.user.phone}');

        try {
          final response = await _supabase
              .from('users')
              .select()
              .eq('id', session.user.id)
              .single();

          print(
              '? User found in database: ${response['id']} (${response['phone']})');
          return AppUser.User(
            id: response['id'],
            phone: response['phone'],
            name: response['name'],
            email: response['email'],
          );
        } catch (e) {
          print('⚠️ Failed to fetch user from database: $e');
        }
      }

      // Fallback ke local storage
      print('📱 Falling back to local storage...');
      final localUser = await getCurrentUserLocally();
      if (localUser != null) {
        print('📱 Local user found: ${localUser.id} (${localUser.phone})');

        // Also verify this user exists in database
        try {
          final dbCheck = await _supabase
              .from('users')
              .select('id, phone')
              .eq('id', localUser.id)
              .maybeSingle();

          if (dbCheck != null) {
            print('? Local user verified in database: ${dbCheck['id']}');
          } else {
            print(
                '⚠️ Local user NOT found in database - this might be the issue!');
            print(
                '🔍 Checking database for user with phone: ${localUser.phone}');

            final phoneCheck = await _supabase
                .from('users')
                .select('id, phone')
                .eq('phone', localUser.phone)
                .maybeSingle();

            if (phoneCheck != null) {
              print(
                  '? Found user by phone: ${phoneCheck['id']} - updating local storage');
              // Update local storage with correct ID
              final correctedUser = AppUser.User(
                id: phoneCheck['id'],
                phone: phoneCheck['phone'],
                name: localUser.name,
              );
              await saveUserLocally(correctedUser);
              return correctedUser;
            } else {
              print('? User not found in database at all - major issue!');
            }
          }
        } catch (e) {
          print('? Error checking user in database: $e');
        }
      } else {
        print('? No local user found either');
      }

      return localUser;
    } catch (e) {
      print('? Error getting current user: $e');
      return await getCurrentUserLocally();
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      // Logout dari Supabase
      try {
        await _supabase.auth.signOut();
        print('? Supabase logout successful');
      } catch (e) {
        print('⚠️ Supabase logout failed: $e');
      }

      // Clear local data
      await clearUserLocally();
      print('? Logout successful');
    } catch (e) {
      print('? Logout error: $e');
    }
  }

  // Helper function to generate UUID
  String _generateUUID() {
    const uuid = Uuid();
    return uuid.v4();
  }

  // Public method to generate UUID
  String generateUUID() {
    return _generateUUID();
  }

  // Create Supabase session for authenticated user
  Future<bool> _createSupabaseSession() async {
    try {
      final existing = _supabase.auth.currentSession;
      if (existing != null) {
        print('? Supabase session already active: ${existing.user.id}');
        return true;
      }

      print('?? Creating anonymous Supabase session via auth service...');
      final response = await _supabase.auth.signInAnonymously();
      final session = response.session ?? _supabase.auth.currentSession;

      if (session != null) {
        print(
            '? Anonymous session established via auth service: ${session.user.id}');
        return true;
      }

      print('?? Anonymous sign-in did not return a session');
      return false;
    } catch (e) {
      print('? Error creating Supabase session: $e');
      return false;
    }
  }

  Future<bool> ensureSupabaseSession() async {
    var existingSession = _supabase.auth.currentSession;
    if (existingSession != null) {
      print('? Supabase session already active: ${existingSession.user.id}');
      return true;
    }

    final created = await _createSupabaseSession();
    if (!created) {
      print(
          '?? Failed to create Supabase session through ensureSupabaseSession');
      return false;
    }

    existingSession = _supabase.auth.currentSession;
    if (existingSession != null) {
      print('? Supabase session ensured: ${existingSession.user.id}');
      return true;
    }

    print('?? Supabase session still unavailable after creation attempt');
    return false;
  }
}

