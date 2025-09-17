# Flow Login User yang Sudah Terdaftar vs User Baru

## Skenario yang Ditangani:

### 1. **User Baru (Pertama kali mendaftar)**
- Input nomor telepon → sistem cek database → nomor tidak ada
- `isNewUser = true` → kirim OTP
- Verifikasi OTP → buat akun baru di database
- Navigate ke ProfileSetupScreen untuk input nama/email

### 2. **User Lama (Logout dan masuk lagi)**
- Input nomor telepon → sistem cek database → nomor sudah ada
- `isNewUser = false` → kirim OTP  
- Verifikasi OTP → ambil data dari database (tidak buat akun baru)
- Cek profile:
  - Jika nama kosong → ProfileSetupScreen
  - Jika nama sudah ada → langsung ke BerandaScreen

## Implementasi Technical:

### PhoneLoginScreen
```dart
// Cek existing user
final existingUser = await supabase
    .from('users')
    .select('phone')
    .eq('phone', formattedPhone)
    .maybeSingle();

isNewUser = existingUser == null;

// Navigate dengan flag isNewUser
Navigator.push(context, MaterialPageRoute(
  builder: (context) => OtpLoginScreen(
    phoneNumber: formattedPhone,
    isNewUser: isNewUser,
  ),
));
```

### AuthService.verifyOTP()
```dart
if (isNewUser) {
  // Insert user baru ke database
  await _supabase.from('users').insert(userData);
} else {
  // Ambil data existing user dari database  
  final existingUser = await _supabase
      .from('users')
      .select()
      .eq('phone', formattedPhone)
      .single();
}
```

### OtpLoginScreen Navigation
```dart
if (isNewUser || user.name == null || user.name.isEmpty) {
  // Profile belum lengkap → ProfileSetupScreen
  Navigator.pushReplacement(context, MaterialPageRoute(
    builder: (context) => ProfileSetupScreen(phoneNumber: phoneNumber),
  ));
} else {
  // Profile sudah lengkap → langsung ke home
  Navigator.pushAndRemoveUntil(context, 
    MaterialPageRoute(builder: (context) => BerandaScreen()),
    (route) => false,
  );
}
```

## Keuntungan Flow Ini:

1. **User Experience Smooth**: User lama langsung masuk tanpa setup ulang
2. **Data Consistency**: Tidak duplikasi data di database
3. **Flexible**: Support partial profile (user yang belum lengkap input nama)
4. **Secure**: Tetap validasi OTP untuk semua user