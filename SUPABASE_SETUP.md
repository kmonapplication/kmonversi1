# Setup Supabase untuk Aplikasi KMON

## Langkah-langkah Setup Database:

### 1. Setup Database
1. Buka Supabase dashboard Anda
2. Pilih project yang sudah terkoneksi
3. Masuk ke **SQL Editor**
4. Copy dan jalankan script dari file `supabase_setup.sql`

### 2. Konfigurasi Authentication
1. Masuk ke **Authentication** > **Settings**
2. Aktifkan **Enable phone confirmations**
3. Konfigurasi SMS provider untuk OTP (contoh: Twilio, MessageBird)
4. Set minimum password length jika diperlukan

### 3. Update Kredensial di Aplikasi
1. Buka file `lib/main.dart`
2. Ganti URL dan anon key pada bagian `Supabase.initialize()`:
```dart
await Supabase.initialize(
  url: 'https://your-project-id.supabase.co', // Ganti dengan URL project Anda
  anonKey: 'your-anon-key', // Ganti dengan anon key Anda
);
```

### 4. Konfigurasi SMS Provider (Untuk Production)
Untuk testing, Anda bisa menggunakan fake phone number di Supabase dashboard:
1. Masuk ke **Authentication** > **Settings**
2. Scroll ke **SMS OTP Settings**
3. Tambahkan test phone number dan OTP code

### 5. Testing
- Gunakan nomor HP asli untuk testing OTP di development
- Pastikan format nomor HP Indonesia (+62) berfungsi dengan benar
- Test flow registrasi dan login

## Struktur Tabel Users

| Field | Type | Description |
|-------|------|-------------|
| id | UUID | Primary key, auto-generated |
| phone_number | VARCHAR(20) | Nomor HP dengan format +62 |
| full_name | VARCHAR(100) | Nama lengkap pengguna |
| email | VARCHAR(100) | Email (opsional) |
| created_at | TIMESTAMP | Waktu pembuatan akun |
| updated_at | TIMESTAMP | Waktu update terakhir |

## Fitur Auth yang Sudah Diimplementasi

✅ Login dengan nomor HP  
✅ Registrasi pengguna baru  
✅ Verifikasi OTP via SMS  
✅ Auto login check saat app launch  
✅ Logout functionality  
✅ Data persistence dengan SharedPreferences

## Flow Aplikasi

1. **App Launch** → Cek status login
2. **Belum Login** → Tampil halaman welcome/login
3. **Masuk** → Input nomor HP → Kirim OTP → Verifikasi → Beranda
4. **Daftar** → Input data lengkap → Kirim OTP → Verifikasi → Beranda
5. **Sudah Login** → Langsung ke beranda

## Error Handling

- Validasi format nomor HP
- Handle error pengiriman OTP
- Validasi OTP salah
- Network error handling
- User-friendly error messages