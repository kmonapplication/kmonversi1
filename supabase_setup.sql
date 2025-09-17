-- SQL untuk setup database KMON di Supabase

-- 1. Buat tabel users untuk menyimpan data penumpang
CREATE TABLE IF NOT EXISTS users (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    phone_number VARCHAR(20) UNIQUE NOT NULL,
    full_name VARCHAR(100),
    email VARCHAR(100),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. Buat RLS (Row Level Security) policies
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Policy untuk memungkinkan user membaca data mereka sendiri
CREATE POLICY "Users can view their own profile" ON users
    FOR SELECT USING (auth.uid() = id);

-- Policy untuk memungkinkan user update data mereka sendiri
CREATE POLICY "Users can update their own profile" ON users
    FOR UPDATE USING (auth.uid() = id);

-- Policy untuk memungkinkan insert user baru (untuk registrasi)
CREATE POLICY "Anyone can insert users" ON users
    FOR INSERT WITH CHECK (true);

-- 3. Buat function untuk update updated_at secara otomatis
CREATE OR REPLACE FUNCTION handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 4. Buat trigger untuk update updated_at
CREATE TRIGGER users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION handle_updated_at();

-- 5. Insert beberapa data contoh (opsional untuk testing)
-- INSERT INTO users (phone_number, full_name, email) VALUES
-- ('+6281234567890', 'John Doe', 'john@example.com'),
-- ('+6281234567891', 'Jane Smith', 'jane@example.com');

-- Catatan:
-- 1. Ganti URL dan anon key di lib/main.dart dengan kredensial Supabase Anda
-- 2. Pastikan Authentication > Settings > Enable phone confirmations diaktifkan
-- 3. Konfigurasi SMS provider di Authentication > Settings untuk OTP SMS