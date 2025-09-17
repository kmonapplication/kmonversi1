import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart' as AppUser;

class SupabaseService {
  final SupabaseClient client;

  SupabaseService() : client = Supabase.instance.client;

  // Get current user from auth
  AppUser.User? getCurrentUser() {
    final authUser = client.auth.currentUser;
    if (authUser == null) return null;

    return AppUser.User(
      id: authUser.id,
      phone: authUser.phone ?? '',
      email: authUser.email,
    );
  }

  Future<AppUser.User?> getUserByPhone(String phone) async {
    try {
      final response = await client
          .from('users')
          .select()
          .eq('phone', phone)
          .maybeSingle();

      if (response != null) {
        return AppUser.User.fromJson(response);
      }
      return null;
    } catch (e) {
      print('Error getting user by phone: $e');
      return null;
    }
  }

  Future<AppUser.User?> createUser({
    required String phone,
    String? name,
    String? email,
  }) async {
    try {
      final response = await client
          .from('users')
          .insert({
            'phone': phone,
            'name': name,
            'email': email,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return AppUser.User.fromJson(response);
    } catch (e) {
      print('Error creating user: $e');
      return null;
    }
  }

  Future<AppUser.User?> updateUser({
    required String id,
    String? name,
    String? email,
  }) async {
    try {
      final response = await client
          .from('users')
          .update({
            'name': name,
            'email': email,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id)
          .select()
          .single();

      return AppUser.User.fromJson(response);
    } catch (e) {
      print('Error updating user: $e');
      return null;
    }
  }

  // Update user verification status
  Future<bool> verifyUser(String phone) async {
    try {
      await client
          .from('users')
          .update({'is_active': true})
          .eq('phone', phone);
      return true;
    } catch (e) {
      print('Error verifying user: $e');
      return false;
    }
  }

  // Send OTP using Supabase Auth
  Future<bool> sendOTP(String phone) async {
    try {
      // Format phone number properly (+62)
      String formattedPhone = phone;
      if (phone.startsWith('0')) {
        formattedPhone = '+62${phone.substring(1)}';
      } else if (!phone.startsWith('+62')) {
        formattedPhone = '+62$phone';
      }

      // For development, just return true without sending actual SMS
      print('Development mode: OTP would be sent to $formattedPhone');
      print('Use dummy OTP: 123456');
      return true;
      
      // In production, uncomment this:
      // await client.auth.signInWithOtp(phone: formattedPhone);
      // return true;
    } catch (e) {
      print('Error sending OTP: $e');
      // Fallback to dummy for development
      print('Fallback - Using dummy OTP: 123456');
      return true;
    }
  }

  // Verify OTP using Supabase Auth
  Future<bool> verifyOTP(String phone, String otp) async {
    try {
      // For development, accept dummy OTP
      if (otp == '123456') {
        print('Development mode: OTP verified successfully');
        return true;
      }
      
      // Format phone number properly
      String formattedPhone = phone;
      if (phone.startsWith('0')) {
        formattedPhone = '+62${phone.substring(1)}';
      } else if (!formattedPhone.startsWith('+62')) {
        formattedPhone = '+62$phone';
      }

      // In production, uncomment this:
      // final response = await client.auth.verifyOTP(
      //   phone: formattedPhone,
      //   token: otp,
      //   type: OtpType.sms,
      // );
      // return response.user != null;
      
      return false;
    } catch (e) {
      print('Error verifying OTP: $e');
      return false;
    }
  }

  // Login with phone number
  Future<Map<String, dynamic>> loginWithPhone(String phone) async {
    try {
      print('🔍 Checking if user exists for phone: $phone');
      
      // Check if user exists in database
      AppUser.User? existingUser = await getUserByPhone(phone);
      if (existingUser != null) {
        print('✅ User found, proceeding with login');
        
        // Send OTP
        bool otpSent = await sendOTP(phone);
        if (otpSent) {
          return {
            'success': true,
            'message': 'OTP sent successfully',
            'user': existingUser
          };
        } else {
          return {
            'success': false,
            'message': 'Failed to send OTP'
          };
        }
      } else {
        print('❌ User not found');
        return {
          'success': false,
          'message': 'User not found. Please register first.'
        };
      }
    } catch (e) {
      print('❌ Login error: $e');
      return {
        'success': false,
        'message': 'Login failed: $e'
      };
    }
  }

  // Register with phone number
  Future<Map<String, dynamic>> registerWithPhone(String phone, String name) async {
    try {
      print('📝 Registering new user with phone: $phone');
      
      // Check if user already exists
      AppUser.User? existingUser = await getUserByPhone(phone);
      if (existingUser != null) {
        return {
          'success': false,
          'message': 'User already exists. Please login instead.'
        };
      }
      
      // Send OTP first
      bool otpSent = await sendOTP(phone);
      if (!otpSent) {
        return {
          'success': false,
          'message': 'Failed to send OTP'
        };
      }
      
      return {
        'success': true,
        'message': 'Registration successful. Please verify OTP.',
        'phone': phone,
        'name': name
      };
    } catch (e) {
      print('❌ Registration error: $e');
      return {
        'success': false,
        'message': 'Registration failed: $e'
      };
    }
  }

  Future<AppUser.User?> createUserWithAuthId({
    required String id,
    required String phone,
    String? name,
    String? email,
  }) async {
    try {
      final response = await client
          .from('users')
          .insert({
            'id': id,
            'phone': phone,
            'name': name,
            'email': email,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return AppUser.User.fromJson(response);
    } catch (e) {
      print('Error creating user with auth ID: $e');
      return null;
    }
  }
}