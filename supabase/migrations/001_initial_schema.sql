-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Enable PostGIS for location-based queries
CREATE EXTENSION IF NOT EXISTS postgis;

-- Create enum for gender
CREATE TYPE gender_type AS ENUM ('male', 'female', 'other');

-- Create enum for ride status
CREATE TYPE ride_status AS ENUM (
  'searching_driver', 
  'driver_assigned', 
  'driver_arrived', 
  'in_progress', 
  'completed', 
  'cancelled'
);

-- Create enum for vehicle types
CREATE TYPE vehicle_type AS ENUM ('ojek', 'mobil', 'motor', 'becak', 'angkot');

-- ======================================================
-- USERS TABLE
-- ======================================================
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  phone VARCHAR(20) UNIQUE NOT NULL,
  name VARCHAR(100),
  email VARCHAR(255) UNIQUE,
  profile_picture_url TEXT,
  date_of_birth DATE,
  gender gender_type,
  address TEXT,
  city VARCHAR(100),
  province VARCHAR(100),
  postal_code VARCHAR(10),
  is_driver BOOLEAN DEFAULT FALSE,
  driver_license_number VARCHAR(50),
  vehicle_type vehicle_type,
  vehicle_plate_number VARCHAR(20),
  vehicle_color VARCHAR(50),
  vehicle_model VARCHAR(100),
  driver_rating DECIMAL(3,2) DEFAULT 0.00,
  total_rides INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ======================================================
-- DRIVERS TABLE (Extended driver information)
-- ======================================================
CREATE TABLE drivers (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  license_number VARCHAR(50) NOT NULL,
  vehicle_type vehicle_type NOT NULL,
  vehicle_plate VARCHAR(20) NOT NULL,
  vehicle_brand VARCHAR(50) NOT NULL,
  vehicle_model VARCHAR(50) NOT NULL,
  vehicle_color VARCHAR(50),
  current_latitude DECIMAL(10,8),
  current_longitude DECIMAL(11,8),
  is_available BOOLEAN DEFAULT TRUE,
  is_active BOOLEAN DEFAULT TRUE,
  is_verified BOOLEAN DEFAULT FALSE,
  rating DECIMAL(3,2) DEFAULT 0.00,
  total_rides INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id)
);

-- ======================================================
-- RIDES TABLE
-- ======================================================
CREATE TABLE rides (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  passenger_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  driver_id UUID REFERENCES users(id) ON DELETE SET NULL,
  pickup_address TEXT NOT NULL,
  pickup_latitude DECIMAL(10,8) NOT NULL,
  pickup_longitude DECIMAL(11,8) NOT NULL,
  destination_address TEXT NOT NULL,
  destination_latitude DECIMAL(10,8) NOT NULL,
  destination_longitude DECIMAL(11,8) NOT NULL,
  estimated_distance DECIMAL(10,2) NOT NULL, -- in kilometers
  estimated_duration INTEGER NOT NULL, -- in minutes
  estimated_fare DECIMAL(10,2) NOT NULL,
  actual_fare DECIMAL(10,2),
  status ride_status DEFAULT 'searching_driver',
  started_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ======================================================
-- LOCATIONS TABLE (For popular locations/places)
-- ======================================================
CREATE TABLE locations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  address TEXT NOT NULL,
  latitude DECIMAL(10,8) NOT NULL,
  longitude DECIMAL(11,8) NOT NULL,
  city VARCHAR(100),
  province VARCHAR(100),
  category VARCHAR(50), -- mall, hospital, school, etc.
  is_popular BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ======================================================
-- RIDE RATINGS TABLE
-- ======================================================
CREATE TABLE ride_ratings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ride_id UUID NOT NULL REFERENCES rides(id) ON DELETE CASCADE,
  passenger_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  driver_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  passenger_rating INTEGER CHECK (passenger_rating >= 1 AND passenger_rating <= 5),
  driver_rating INTEGER CHECK (driver_rating >= 1 AND driver_rating <= 5),
  passenger_comment TEXT,
  driver_comment TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(ride_id)
);

-- ======================================================
-- DRIVER LOCATIONS TABLE (Track driver real-time location)
-- ======================================================
CREATE TABLE driver_locations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  driver_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  latitude DECIMAL(10,8) NOT NULL,
  longitude DECIMAL(11,8) NOT NULL,
  heading DECIMAL(5,2), -- Direction driver is facing
  speed DECIMAL(5,2), -- Speed in km/h
  is_available BOOLEAN DEFAULT TRUE,
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(driver_id)
);

-- ======================================================
-- INDEXES FOR PERFORMANCE
-- ======================================================
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_is_driver ON users(is_driver);
CREATE INDEX idx_drivers_user_id ON drivers(user_id);
CREATE INDEX idx_drivers_is_available ON drivers(is_available);
CREATE INDEX idx_drivers_location ON drivers(current_latitude, current_longitude);
CREATE INDEX idx_rides_passenger_id ON rides(passenger_id);
CREATE INDEX idx_rides_driver_id ON rides(driver_id);
CREATE INDEX idx_rides_status ON rides(status);
CREATE INDEX idx_rides_created_at ON rides(created_at);
CREATE INDEX idx_locations_name ON locations(name);
CREATE INDEX idx_locations_city ON locations(city);
CREATE INDEX idx_locations_is_popular ON locations(is_popular);
CREATE INDEX idx_driver_locations_driver_id ON driver_locations(driver_id);
CREATE INDEX idx_driver_locations_location ON driver_locations(latitude, longitude);

-- ======================================================
-- FUNCTIONS FOR UPDATED_AT TRIGGERS
-- ======================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

-- ======================================================
-- TRIGGERS FOR UPDATED_AT
-- ======================================================
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_drivers_updated_at BEFORE UPDATE ON drivers
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_rides_updated_at BEFORE UPDATE ON rides
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ======================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ======================================================
-- Enable RLS on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE drivers ENABLE ROW LEVEL SECURITY;
ALTER TABLE rides ENABLE ROW LEVEL SECURITY;
ALTER TABLE locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE ride_ratings ENABLE ROW LEVEL SECURITY;
ALTER TABLE driver_locations ENABLE ROW LEVEL SECURITY;

-- Users table policies
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid()::text = id::text);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid()::text = id::text);

CREATE POLICY "Users can insert own profile" ON users
  FOR INSERT WITH CHECK (auth.uid()::text = id::text);

CREATE POLICY "Public can view driver profiles" ON users
  FOR SELECT USING (is_driver = true AND is_active = true);

-- Drivers table policies
CREATE POLICY "Drivers can manage own profile" ON drivers
  FOR ALL USING (auth.uid()::text = user_id::text);

CREATE POLICY "Public can view active drivers" ON drivers
  FOR SELECT USING (is_active = true AND is_verified = true);

-- Rides table policies
CREATE POLICY "Users can view own rides as passenger" ON rides
  FOR SELECT USING (auth.uid()::text = passenger_id::text);

CREATE POLICY "Drivers can view assigned rides" ON rides
  FOR SELECT USING (auth.uid()::text = driver_id::text);

CREATE POLICY "Users can create rides as passenger" ON rides
  FOR INSERT WITH CHECK (auth.uid()::text = passenger_id::text);

CREATE POLICY "Participants can update rides" ON rides
  FOR UPDATE USING (
    auth.uid()::text = passenger_id::text OR 
    auth.uid()::text = driver_id::text
  );

-- Locations table policies (public read access)
CREATE POLICY "Anyone can view locations" ON locations
  FOR SELECT USING (true);

-- Ride ratings table policies
CREATE POLICY "Participants can manage ratings" ON ride_ratings
  FOR ALL USING (
    auth.uid()::text = passenger_id::text OR 
    auth.uid()::text = driver_id::text
  );

-- Driver locations table policies
CREATE POLICY "Drivers can manage own location" ON driver_locations
  FOR ALL USING (auth.uid()::text = driver_id::text);

CREATE POLICY "Public can view available driver locations" ON driver_locations
  FOR SELECT USING (is_available = true);

-- ======================================================
-- FUNCTIONS FOR BUSINESS LOGIC
-- ======================================================

-- Function to calculate distance between two points (Haversine formula)
CREATE OR REPLACE FUNCTION calculate_distance(
  lat1 DECIMAL, lon1 DECIMAL, lat2 DECIMAL, lon2 DECIMAL
) RETURNS DECIMAL AS $$
DECLARE
  R DECIMAL := 6371; -- Earth's radius in kilometers
  dLat DECIMAL;
  dLon DECIMAL;
  a DECIMAL;
  c DECIMAL;
BEGIN
  dLat := RADIANS(lat2 - lat1);
  dLon := RADIANS(lon2 - lon1);
  a := SIN(dLat/2) * SIN(dLat/2) + COS(RADIANS(lat1)) * COS(RADIANS(lat2)) * SIN(dLon/2) * SIN(dLon/2);
  c := 2 * ATAN2(SQRT(a), SQRT(1-a));
  RETURN R * c;
END;
$$ LANGUAGE plpgsql;

-- Function to find nearby available drivers
CREATE OR REPLACE FUNCTION find_nearby_drivers(
  pickup_lat DECIMAL, pickup_lon DECIMAL, radius_km DECIMAL DEFAULT 5
) RETURNS TABLE(driver_id UUID, distance_km DECIMAL) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    dl.driver_id,
    calculate_distance(pickup_lat, pickup_lon, dl.latitude, dl.longitude) as distance_km
  FROM driver_locations dl
  INNER JOIN drivers d ON dl.driver_id = d.user_id
  WHERE 
    dl.is_available = true 
    AND d.is_active = true 
    AND d.is_verified = true
    AND calculate_distance(pickup_lat, pickup_lon, dl.latitude, dl.longitude) <= radius_km
  ORDER BY distance_km ASC
  LIMIT 10;
END;
$$ LANGUAGE plpgsql;

-- ======================================================
-- SEED DATA - POPULAR LOCATIONS IN BANDUNG
-- ======================================================
INSERT INTO locations (name, address, latitude, longitude, city, province, category, is_popular) VALUES
-- Shopping Malls
('Bandung Indah Plaza', 'Jl. Merdeka No.56, Citarum, Kec. Bandung Wetan, Kota Bandung', -6.9174, 107.6191, 'Bandung', 'Jawa Barat', 'mall', true),
('Trans Studio Mall Bandung', 'Jl. Gatot Subroto No.289, Cibangkong, Kec. Batununggal, Kota Bandung', -6.9473, 107.6363, 'Bandung', 'Jawa Barat', 'mall', true),
('23 Paskal Shopping Center', 'Jl. Pasir Kaliki No.25-27, Arjuna, Kec. Cicendo, Kota Bandung', -6.9147, 107.5985, 'Bandung', 'Jawa Barat', 'mall', true),
('Cihampelas Walk', 'Jl. Cihampelas No.160, Cipaganti, Kec. Coblong, Kota Bandung', -6.8915, 107.6015, 'Bandung', 'Jawa Barat', 'mall', true),

-- Educational Institutions
('Institut Teknologi Bandung (ITB)', 'Jl. Tamansari No.64, Lb. Siliwangi, Kecamatan Coblong, Kota Bandung', -6.8915, 107.6107, 'Bandung', 'Jawa Barat', 'university', true),
('Universitas Padjadjaran', 'Jl. Dipati Ukur No.35, Lebakgede, Kecamatan Coblong, Kota Bandung', -6.8733, 107.5755, 'Bandung', 'Jawa Barat', 'university', true),
('Universitas Parahyangan', 'Jl. Ciumbuleuit No.94, Hegarmanah, Kec. Cidadap, Kota Bandung', -6.8592, 107.5945, 'Bandung', 'Jawa Barat', 'university', true),

-- Hospitals
('RSHS (Rumah Sakit Dr. Hasan Sadikin)', 'Jl. Pasteur No.38, Pasteur, Kec. Sukajadi, Kota Bandung', -6.8862, 107.5904, 'Bandung', 'Jawa Barat', 'hospital', true),
('RS Advent Bandung', 'Jl. Cihampelas No.161, Cipaganti, Kec. Coblong, Kota Bandung', -6.8919, 107.6019, 'Bandung', 'Jawa Barat', 'hospital', true),
('RS Santosa Bandung Central', 'Jl. Kebon Jati No.38, Kebon Jeruk, Kec. Andir, Kota Bandung', -6.9145, 107.5898, 'Bandung', 'Jawa Barat', 'hospital', true),

-- Tourist Attractions
('Gedung Sate', 'Jl. Diponegoro No.22, Citarum, Kec. Bandung Wetan, Kota Bandung', -6.9024, 107.6186, 'Bandung', 'Jawa Barat', 'tourist', true),
('Alun-alun Bandung', 'Alun-alun, Kec. Bandung Wetan, Kota Bandung, Jawa Barat', -6.9214, 107.6040, 'Bandung', 'Jawa Barat', 'tourist', true),
('Factory Outlet Rumah Mode', 'Jl. Setiabudhi No.207, Isola, Kec. Sukasari, Kota Bandung', -6.8662, 107.5926, 'Bandung', 'Jawa Barat', 'shopping', true),
('Tangkuban Perahu', 'Cikole, Lembang, Kabupaten Bandung Barat, Jawa Barat', -6.7597, 107.6098, 'Lembang', 'Jawa Barat', 'tourist', true),

-- Transportation Hubs
('Stasiun Bandung', 'Jl. Stasiun Timur No.1, Kb. Jeruk, Kec. Andir, Kota Bandung', -6.9147, 107.6098, 'Bandung', 'Jawa Barat', 'transportation', true),
('Terminal Leuwi Panjang', 'Jl. A.H. Nasution No.KM.4, Antapani Kidul, Kec. Antapani, Kota Bandung', -6.9292, 107.6531, 'Bandung', 'Jawa Barat', 'transportation', true),
('Husein Sastranegara Airport', 'Jl. Pajajaran No.156, Pamoyanan, Kec. Cicendo, Kota Bandung', -6.9006, 107.5764, 'Bandung', 'Jawa Barat', 'airport', true),

-- Popular Districts/Areas
('Kacapiring', 'Kacapiring, Batununggal, Kota Bandung', -6.9647, 107.6089, 'Bandung', 'Jawa Barat', 'district', true),
('Cibangkong', 'Cibangkong, Batununggal, Kota Bandung', -6.9481, 107.6292, 'Bandung', 'Jawa Barat', 'district', true),
('Kebon Jayanti', 'Kebon Jayanti, Kiara Condong, Kota Bandung', -6.9336, 107.6497, 'Bandung', 'Jawa Barat', 'district', true),
('Binong', 'Binong, Batununggal, Kota Bandung', -6.9556, 107.6231, 'Bandung', 'Jawa Barat', 'district', true),
('Dago', 'Dago, Coblong, Kota Bandung', -6.8789, 107.6147, 'Bandung', 'Jawa Barat', 'district', true);

-- ======================================================
-- CREATE INITIAL ADMIN USER (Optional)
-- ======================================================
-- INSERT INTO auth.users (id, email, phone, created_at, updated_at)
-- VALUES ('00000000-0000-0000-0000-000000000001', 'admin@venturepath.com', '+6281234567890', NOW(), NOW())
-- ON CONFLICT DO NOTHING;

-- INSERT INTO users (id, phone, name, email, is_active)
-- VALUES ('00000000-0000-0000-0000-000000000001', '+6281234567890', 'Admin VenturePath', 'admin@venturepath.com', true)
-- ON CONFLICT DO NOTHING;