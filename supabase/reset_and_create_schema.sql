-- RESET DATABASE SCRIPT
-- Copy-paste script ini ke SQL Editor di Supabase Dashboard

-- 1. Drop semua tabel jika ada (dengan cascade untuk menghapus foreign keys)
DROP TABLE IF EXISTS public.rides CASCADE;
DROP TABLE IF EXISTS public.users CASCADE;
DROP TABLE IF EXISTS public.routes CASCADE;
DROP TABLE IF EXISTS public.drivers CASCADE;
DROP TABLE IF EXISTS public.locations CASCADE;

-- 2. Drop semua functions dan triggers jika ada
DROP FUNCTION IF EXISTS handle_new_user() CASCADE;
DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;

-- 3. Create users table
CREATE TABLE public.users (
    id UUID REFERENCES auth.users ON DELETE CASCADE,
    phone VARCHAR(15) UNIQUE NOT NULL,
    name VARCHAR(100),
    email VARCHAR(255),
    profile_image_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    PRIMARY KEY (id)
);

-- 4. Create drivers table
CREATE TABLE public.drivers (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    vehicle_type VARCHAR(50) NOT NULL DEFAULT 'car',
    license_plate VARCHAR(20) NOT NULL,
    vehicle_model VARCHAR(100),
    vehicle_color VARCHAR(50),
    rating DECIMAL(3,2) DEFAULT 5.00,
    total_rides INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT false,
    current_latitude DECIMAL(10,8),
    current_longitude DECIMAL(11,8),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 5. Create locations table
CREATE TABLE public.locations (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    address TEXT,
    latitude DECIMAL(10,8) NOT NULL,
    longitude DECIMAL(11,8) NOT NULL,
    type VARCHAR(50) DEFAULT 'general', -- 'general', 'landmark', 'station', etc.
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 6. Create routes table
CREATE TABLE public.routes (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    origin_name VARCHAR(255) NOT NULL,
    origin_latitude DECIMAL(10,8) NOT NULL,
    origin_longitude DECIMAL(11,8) NOT NULL,
    destination_name VARCHAR(255) NOT NULL,
    destination_latitude DECIMAL(10,8) NOT NULL,
    destination_longitude DECIMAL(11,8) NOT NULL,
    distance_km DECIMAL(8,2),
    duration_minutes INTEGER,
    route_geometry TEXT, -- GeoJSON or encoded polyline
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 7. Create rides table
CREATE TABLE public.rides (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    driver_id UUID REFERENCES public.drivers(id) ON DELETE SET NULL,
    route_id UUID REFERENCES public.routes(id) ON DELETE CASCADE,
    status VARCHAR(20) DEFAULT 'pending', -- 'pending', 'accepted', 'in_progress', 'completed', 'cancelled'
    fare_amount DECIMAL(10,2),
    payment_method VARCHAR(50) DEFAULT 'cash',
    pickup_time TIMESTAMP WITH TIME ZONE,
    dropoff_time TIMESTAMP WITH TIME ZONE,
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    feedback TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 8. Create function untuk update timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = TIMEZONE('utc'::text, NOW());
    RETURN NEW;
END;
$$ language 'plpgsql';

-- 9. Create triggers untuk auto-update timestamp
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_drivers_updated_at BEFORE UPDATE ON public.drivers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_rides_updated_at BEFORE UPDATE ON public.rides
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- 10. Create function untuk handle new user dari auth.users
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (id, phone, name, email)
    VALUES (
        NEW.id,
        COALESCE(NEW.phone, ''),
        COALESCE(NEW.raw_user_meta_data->>'name', ''),
        COALESCE(NEW.email, '')
    );
    RETURN NEW;
END;
$$ language 'plpgsql' security definer;

-- 11. Create trigger untuk auto-create user profile
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 12. Enable RLS (Row Level Security)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.drivers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.routes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rides ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.locations ENABLE ROW LEVEL SECURITY;

-- 13. Create RLS policies untuk users table
CREATE POLICY "Users can view own profile" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.users
    FOR UPDATE USING (auth.uid() = id);

-- 14. Create RLS policies untuk drivers table
CREATE POLICY "Anyone can view active drivers" ON public.drivers
    FOR SELECT USING (is_active = true);

CREATE POLICY "Drivers can update own profile" ON public.drivers
    FOR UPDATE USING (auth.uid() = user_id);

-- 15. Create RLS policies untuk routes table
CREATE POLICY "Users can view own routes" ON public.routes
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create own routes" ON public.routes
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- 16. Create RLS policies untuk rides table
CREATE POLICY "Users can view own rides" ON public.rides
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create own rides" ON public.rides
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- 17. Create RLS policies untuk locations table (public read)
CREATE POLICY "Anyone can view locations" ON public.locations
    FOR SELECT TO authenticated, anon USING (true);

-- 18. Insert sample locations (Bandung area)
INSERT INTO public.locations (name, address, latitude, longitude, type) VALUES
    ('Kacapiring', 'Kacapiring, Batununggal, Bandung', -6.9389, 107.6361, 'landmark'),
    ('Cibangkong', 'Cibangkong, Batununggal, Bandung', -6.9420, 107.6380, 'landmark'),
    ('Kebon Jayanti', 'Kebon Jayanti, Kiara Condong, Bandung', -6.9340, 107.6510, 'landmark'),
    ('Binong', 'Binong, Batununggal, Bandung', -6.9450, 107.6330, 'landmark'),
    ('Stasiun Bandung', 'Jl. Stasiun Selatan, Kebon Jeruk, Bandung', -6.9147, 107.6098, 'station'),
    ('Terminal Leuwi Panjang', 'Jl. A.H. Nasution, Antapani, Bandung', -6.8800, 107.6500, 'station'),
    ('Bandung Indah Plaza', 'Jl. Merdeka No.56, Sumur Bandung, Bandung', -6.9175, 107.6191, 'mall'),
    ('Trans Studio Mall', 'Jl. Gatot Subroto No.289, Cibangkong, Bandung', -6.9280, 107.6370, 'mall'),
    ('Alun-alun Bandung', 'Alun-alun, Regol, Bandung', -6.9218, 107.6040, 'landmark'),
    ('Gedung Sate', 'Jl. Diponegoro No.22, Citarum, Bandung', -6.9023, 107.6183, 'landmark');

-- Script selesai - Database sudah reset dan siap digunakan
SELECT 'Database reset dan schema berhasil dibuat!' as status;