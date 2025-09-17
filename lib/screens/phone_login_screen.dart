import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../services/supabase_service.dart';
import '../services/auth_service.dart';
import 'otp_login_screen.dart';
import 'register_screen.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String _formatPhoneNumber(String phone) {
    // Remove any non-digits
    phone = phone.replaceAll(RegExp(r'[^\d]'), '');
    
    // If starts with 08, replace with +628
    if (phone.startsWith('08')) {
      phone = '+62${phone.substring(1)}';
    }
    // If starts with 62, add +
    else if (phone.startsWith('62')) {
      phone = '+$phone';
    }
    // If doesn't start with +62, assume it's missing
    else if (!phone.startsWith('+62')) {
      phone = '+62$phone';
    }
    
    return phone;
  }

  bool _isValidPhoneNumber(String phone) {
    phone = phone.replaceAll(RegExp(r'[^\d]'), '');
    // Indonesian phone numbers should be 10-13 digits after +62
    return phone.length >= 10 && phone.length <= 13;
  }

  Future<void> _sendOTP() async {
    final phone = _phoneController.text.trim();
    
    if (phone.isEmpty) {
      setState(() {
        _errorMessage = 'Nomor telepon tidak boleh kosong';
      });
      return;
    }

    final formattedPhone = _formatPhoneNumber(phone);
    
    if (!_isValidPhoneNumber(formattedPhone)) {
      setState(() {
        _errorMessage = 'Format nomor telepon tidak valid';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final supabase = SupabaseService().client;
      
      // Untuk LOGIN, cek apakah user sudah terdaftar di database
      try {
        print('🔍 Input phone: $phone');
        print('🔍 Formatted phone: $formattedPhone');
        
        // Ambil semua users untuk debug
        final allUsers = await supabase
            .from('users')
            .select('*')
            .limit(20);
        
        print('🔍 All users in DB: $allUsers');
        print('🔍 Total users count: ${allUsers.length}');
        
        // Test koneksi database
        try {
          final testQuery = await supabase
              .from('users')
              .select('*')
              .limit(1);
          print('🔍 Database connection test: Success, users found: ${testQuery.length}');
        } catch (e) {
          print('❌ Database connection error: $e');
        }
        
        // Coba berbagai format nomor telepon
        final alternativeFormats = [
          formattedPhone, // +6281234567890
          phone.replaceAll(RegExp(r'[^\d]'), ''), // 81234567890
          '08${phone.replaceAll(RegExp(r'[^\d]'), '')}', // 0881234567890
          '0${phone.replaceAll(RegExp(r'[^\d]'), '')}', // 081234567890
        ];
        
        print('🔍 Trying formats: $alternativeFormats');
        
        Map<String, dynamic>? foundUser;
        String? foundFormat;
        
        for (String altPhone in alternativeFormats) {
          final altUser = await supabase
              .from('users')
              .select('phone, name')
              .eq('phone', altPhone)
              .maybeSingle();
          
          print('🔍 Checking format: $altPhone -> Result: $altUser');
          
          if (altUser != null) {
            foundUser = altUser;
            foundFormat = altPhone;
            print('✅ Found user with format: $altPhone');
            break;
          }
        }
        
        if (foundUser == null) {
          // User tidak ditemukan untuk login
          setState(() {
            _errorMessage = 'Nomor telepon belum terdaftar. Silakan daftar terlebih dahulu.';
            _isLoading = false;
          });
          return;
        }
        
        print('✅ Existing user found, proceeding to login');
        
      } catch (e) {
        print('❌ Error checking user: $e');
        setState(() {
          _errorMessage = 'Terjadi kesalahan saat memeriksa nomor telepon. Silakan coba lagi.';
          _isLoading = false;
        });
        return;
      }
      
      setState(() {
        _isLoading = false;
      });
      
      // Navigate to OTP screen - untuk login selalu isNewUser = false
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OtpLoginScreen(
            phoneNumber: formattedPhone,
            isNewUser: false, // Karena ini screen login
          ),
        ),
      );
      
    } catch (e) {
      setState(() {
        _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
        _isLoading = false;
      });
      print('Error in login process: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              
              // Back button
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.arrow_back,
                    color: Colors.grey[700],
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Title
              Text(
                'Masuk dengan\nnomor telepon',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.darkColor,
                  height: 1.2,
                ),
              ),
              
              const SizedBox(height: 8),
              
              Text(
                'Kami akan mengirimkan kode verifikasi ke nomor telepon Anda',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  height: 1.4,
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Phone input
              Text(
                'Nomor telepon',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkColor,
                ),
              ),
              
              const SizedBox(height: 12),
              
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _errorMessage != null ? Colors.red : Colors.grey[300]!,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                      child: Text(
                        '+62',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.darkColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      color: Colors.grey[300],
                    ),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(13),
                        ],
                        decoration: InputDecoration(
                          hintText: '812-3456-7890',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 16,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.darkColor,
                        ),
                        onChanged: (value) {
                          if (_errorMessage != null) {
                            setState(() {
                              _errorMessage = null;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 14,
                  ),
                ),
              ],
              
              const Spacer(),
              
              // Continue button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _sendOTP,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Lanjutkan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Terms
              Center(
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(
                        text: 'Dengan melanjutkan, Anda menyetujui ',
                      ),
                      TextSpan(
                        text: 'Syarat & Ketentuan',
                        style: TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(
                        text: ' dan ',
                      ),
                      TextSpan(
                        text: 'Kebijakan Privasi',
                        style: TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(
                        text: ' KMON',
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}