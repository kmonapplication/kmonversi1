-- Seed data for VenturePath ride-sharing app

-- Insert test users (assuming auth users already exist)
-- Note: In real deployment, these would be created through authentication flow
INSERT INTO public.users (id, phone, name, email, is_driver, is_active) VALUES
  ('550e8400-e29b-41d4-a716-446655440000', '+6281234567890', 'John Doe', 'john@example.com', false, true),
  ('550e8400-e29b-41d4-a716-446655440001', '+6281234567891', 'Jane Driver', 'jane@example.com', true, true),
  ('550e8400-e29b-41d4-a716-446655440002', '+6281234567892', 'Bob Smith', 'bob@example.com', false, true)
ON CONFLICT (id) DO NOTHING;

-- Update driver data for Jane
UPDATE public.users SET
  driver_license_number = 'B123456789',
  vehicle_type = 'motorcycle',
  vehicle_plate_number = 'B 1234 CD',
  vehicle_color = 'Red',
  vehicle_model = 'Honda Vario 150',
  driver_rating = 4.8,
  total_rides = 150
WHERE id = '550e8400-e29b-41d4-a716-446655440001';

-- Insert some test rides
INSERT INTO public.rides (
  id, passenger_id, driver_id, 
  origin_address, origin_lat, origin_lng,
  destination_address, destination_lat, destination_lng,
  distance_km, duration_minutes, estimated_fare, actual_fare, status
) VALUES
  (
    '660e8400-e29b-41d4-a716-446655440000',
    '550e8400-e29b-41d4-a716-446655440000', -- John as passenger
    '550e8400-e29b-41d4-a716-446655440001', -- Jane as driver
    'Kacapiring, Bandung', -6.8915, 107.6107,
    'Cibangkong, Bandung', -6.9147, 107.6098,
    12.5, 25, 15000, 15000, 'completed'
  ),
  (
    '660e8400-e29b-41d4-a716-446655440001',
    '550e8400-e29b-41d4-a716-446655440002', -- Bob as passenger  
    '550e8400-e29b-41d4-a716-446655440001', -- Jane as driver
    'Binong, Bandung', -6.8456, 107.5789,
    'Kebon Jayanti, Bandung', -6.9234, 107.6234,
    8.2, 18, 12000, 12000, 'completed'
  )
ON CONFLICT (id) DO NOTHING;