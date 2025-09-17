-- FINAL FIX untuk RLS Policy Users Table
-- Hapus semua policy lama dulu
DROP POLICY IF EXISTS "Users can view own data" ON users;
DROP POLICY IF EXISTS "Users can update own data" ON users;
DROP POLICY IF EXISTS "Users can insert own data" ON users;
DROP POLICY IF EXISTS "Allow user registration" ON users;
DROP POLICY IF EXISTS "Enable insert for authenticated users only" ON users;
DROP POLICY IF EXISTS "Enable read access for authenticated users" ON users;
DROP POLICY IF EXISTS "Enable update for users based on auth_id" ON users;

-- Buat policy baru yang simpel dan pasti berhasil
-- 1. Policy untuk INSERT (registrasi baru)
CREATE POLICY "Enable insert during registration" ON users
FOR INSERT 
TO authenticated, anon
WITH CHECK (true);

-- 2. Policy untuk SELECT (baca data sendiri)
CREATE POLICY "Enable select for own data" ON users
FOR SELECT 
TO authenticated
USING (auth_id = auth.uid());

-- 3. Policy untuk UPDATE (update data sendiri)
CREATE POLICY "Enable update for own data" ON users
FOR UPDATE 
TO authenticated
USING (auth_id = auth.uid())
WITH CHECK (auth_id = auth.uid());

-- Pastikan RLS aktif
ALTER TABLE users ENABLE ROW LEVEL SECURITY;