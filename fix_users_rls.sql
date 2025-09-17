-- Fix RLS policies untuk tabel users
-- Hapus policy lama yang bermasalah
DROP POLICY IF EXISTS "Users can view own data" ON users;
DROP POLICY IF EXISTS "Users can insert own data" ON users;  
DROP POLICY IF EXISTS "Users can update own data" ON users;

-- Buat policy baru yang benar menggunakan auth_id
CREATE POLICY "Users can view own data" ON users
  FOR SELECT USING (auth_id = auth.uid());

CREATE POLICY "Users can insert own data" ON users  
  FOR INSERT WITH CHECK (auth_id = auth.uid());

CREATE POLICY "Users can update own data" ON users
  FOR UPDATE USING (auth_id = auth.uid());

-- Pastikan RLS sudah diaktifkan
ALTER TABLE users ENABLE ROW LEVEL SECURITY;