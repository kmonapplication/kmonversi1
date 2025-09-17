CREATE OR REPLACE FUNCTION insert_user_to_auth(
    email text,
    password text
) RETURNS UUID AS $$
DECLARE
  user_id uuid;
  encrypted_pw text;
BEGIN
  user_id := gen_random_uuid();
  encrypted_pw := crypt(password, gen_salt('bf'));
  
  INSERT INTO auth.users
    (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, recovery_sent_at, last_sign_in_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, email_change, email_change_token_new, recovery_token)
  VALUES
    (gen_random_uuid(), user_id, 'authenticated', 'authenticated', email, encrypted_pw, '2023-05-03 19:41:43.585805+00', '2023-04-22 13:10:03.275387+00', '2023-04-22 13:10:31.458239+00', '{"provider":"email","providers":["email"]}', '{}', '2023-05-03 19:41:43.580424+00', '2023-05-03 19:41:43.585948+00', '', '', '', '');
  
  INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  VALUES
    (gen_random_uuid(), user_id, format('{"sub":"%s","email":"%s"}', user_id::text, email)::jsonb, 'email', '2023-05-03 19:41:43.582456+00', '2023-05-03 19:41:43.582497+00', '2023-05-03 19:41:43.582497+00');
  
  RETURN user_id;
END;
$$ LANGUAGE plpgsql;


-- Sample data for KMON VenturePath Database

-- Insert users into auth.users and then into public.users
INSERT INTO users (id, phone_number, full_name, email, user_type, is_verified, is_active, profile_image_url)
SELECT
    insert_user_to_auth('passenger1@example.com', 'password123') AS id,
    '+6281234567890',
    'Alice Passenger',
    'passenger1@example.com',
    'passenger',
    true,
    true,
    'https://example.com/alice.jpg'
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'passenger1@example.com');

INSERT INTO users (id, phone_number, full_name, email, user_type, is_verified, is_active, profile_image_url)
SELECT
    insert_user_to_auth('driver1@example.com', 'password123') AS id,
    '+6281234567891',
    'Bob Driver',
    'driver1@example.com',
    'driver',
    true,
    true,
    'https://example.com/bob.jpg'
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'driver1@example.com');

INSERT INTO users (id, phone_number, full_name, email, user_type, is_verified, is_active, profile_image_url)
SELECT
    insert_user_to_auth('passenger2@example.com', 'password123') AS id,
    '+6281234567892',
    'Charlie Passenger',
    'passenger2@example.com',
    'passenger',
    true,
    true,
    'https://example.com/charlie.jpg'
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'passenger2@example.com');

INSERT INTO users (id, phone_number, full_name, email, user_type, is_verified, is_active, profile_image_url)
SELECT
    insert_user_to_auth('driver2@example.com', 'password123') AS id,
    '+6281234567893',
    'Diana Driver',
    'driver2@example.com',
    'driver',
    true,
    true,
    'https://example.com/diana.jpg'
WHERE NOT EXISTS (SELECT 1 FROM users WHERE email = 'driver2@example.com');

-- Insert drivers
INSERT INTO drivers (user_id, license_number, vehicle_type, vehicle_plate, vehicle_brand, vehicle_model, vehicle_color, current_latitude, current_longitude, is_available, is_active, is_verified, rating, total_rides)
SELECT
    (SELECT id FROM users WHERE email = 'driver1@example.com'),
    'D1234567890',
    'ojek',
    'B 1234 ABC',
    'Honda',
    'Vario 150',
    'Black',
    -6.2088,
    106.8456,
    true,
    true,
    true,
    4.85,
    150
WHERE NOT EXISTS (SELECT 1 FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com'));

INSERT INTO drivers (user_id, license_number, vehicle_type, vehicle_plate, vehicle_brand, vehicle_model, vehicle_color, current_latitude, current_longitude, is_available, is_active, is_verified, rating, total_rides)
SELECT
    (SELECT id FROM users WHERE email = 'driver2@example.com'),
    'D0987654321',
    'mobil',
    'B 5678 XYZ',
    'Toyota',
    'Avanza',
    'Silver',
    -6.2100,
    106.8500,
    true,
    true,
    true,
    4.70,
    120
WHERE NOT EXISTS (SELECT 1 FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver2@example.com'));

-- Insert locations
INSERT INTO locations (id, name, address, latitude, longitude, category, is_active)
SELECT
    gen_random_uuid(),
    'Monas',
    'Jl. Medan Merdeka Utara, Gambir, Jakarta Pusat',
    -6.1754,
    106.8272,
    'popular',
    true
WHERE NOT EXISTS (SELECT 1 FROM locations WHERE name = 'Monas');

INSERT INTO locations (id, name, address, latitude, longitude, category, is_active)
SELECT
    gen_random_uuid(),
    'Bundaran HI',
    'Jl. M.H. Thamrin, Menteng, Jakarta Pusat',
    -6.1945,
    106.8230,
    'popular',
    true
WHERE NOT EXISTS (SELECT 1 FROM locations WHERE name = 'Bundaran HI');

INSERT INTO locations (id, name, address, latitude, longitude, category, is_active)
SELECT
    gen_random_uuid(),
    'Passenger 1 Home',
    'Jl. Kebon Jeruk Raya No.10, Jakarta Barat',
    -6.1800,
    106.7800,
    'general',
    true
WHERE NOT EXISTS (SELECT 1 FROM locations WHERE name = 'Passenger 1 Home');

INSERT INTO locations (id, name, address, latitude, longitude, category, is_active)
SELECT
    gen_random_uuid(),
    'Driver 1 Home',
    'Jl. Cempaka Putih Raya No.5, Jakarta Pusat',
    -6.1600,
    106.8600,
    'general',
    true
WHERE NOT EXISTS (SELECT 1 FROM locations WHERE name = 'Driver 1 Home');

-- Insert user_locations
INSERT INTO user_locations (user_id, location_id, alias, is_primary)
SELECT
    (SELECT id FROM users WHERE email = 'passenger1@example.com'),
    (SELECT id FROM locations WHERE name = 'Passenger 1 Home'),
    'Home',
    true
WHERE NOT EXISTS (SELECT 1 FROM user_locations WHERE user_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND location_id = (SELECT id FROM locations WHERE name = 'Passenger 1 Home'));

INSERT INTO user_locations (user_id, location_id, alias, is_primary)
SELECT
    (SELECT id FROM users WHERE email = 'passenger1@example.com'),
    (SELECT id FROM locations WHERE name = 'Monas'),
    'Work',
    false
WHERE NOT EXISTS (SELECT 1 FROM user_locations WHERE user_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND location_id = (SELECT id FROM locations WHERE name = 'Monas'));

-- Insert rides
INSERT INTO rides (id, passenger_id, driver_id, pickup_address, pickup_latitude, pickup_longitude, destination_address, destination_latitude, destination_longitude, estimated_distance, estimated_duration, estimated_fare, actual_fare, status, started_at, completed_at)
SELECT
    gen_random_uuid(),
    (SELECT id FROM users WHERE email = 'passenger1@example.com'),
    (SELECT id FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com')),
    'Jl. Kebon Jeruk Raya No.10, Jakarta Barat',
    -6.1800,
    106.7800,
    'Jl. Medan Merdeka Utara, Gambir, Jakarta Pusat (Monas)',
    -6.1754,
    106.8272,
    5.5,
    20,
    25000.00,
    25000.00,
    'completed',
    now() - INTERVAL '30 minutes',
    now() - INTERVAL '10 minutes'
WHERE NOT EXISTS (SELECT 1 FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND destination_address LIKE '%Monas%');

INSERT INTO rides (id, passenger_id, driver_id, pickup_address, pickup_latitude, pickup_longitude, destination_address, destination_latitude, destination_longitude, estimated_distance, estimated_duration, estimated_fare, status)
SELECT
    gen_random_uuid(),
    (SELECT id FROM users WHERE email = 'passenger2@example.com'),
    (SELECT id FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver2@example.com')),
    'Jl. Sudirman No.1, Jakarta Selatan',
    -6.2200,
    106.8100,
    'Jl. M.H. Thamrin, Menteng, Jakarta Pusat (Bundaran HI)',
    -6.1945,
    106.8230,
    3.0,
    15,
    18000.00,
    'driver_assigned'
WHERE NOT EXISTS (SELECT 1 FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger2@example.com') AND destination_address LIKE '%Bundaran HI%');

INSERT INTO rides (id, passenger_id, pickup_address, pickup_latitude, pickup_longitude, destination_address, destination_latitude, destination_longitude, estimated_distance, estimated_duration, estimated_fare, status)
SELECT
    gen_random_uuid(),
    (SELECT id FROM users WHERE email = 'passenger1@example.com'),
    'Jl. Gatot Subroto No.10, Jakarta Selatan',
    -6.2300,
    106.8200,
    'Jl. Kebon Jeruk Raya No.10, Jakarta Barat',
    -6.1800,
    106.7800,
    8.0,
    30,
    40000.00,
    'searching_driver'
WHERE NOT EXISTS (SELECT 1 FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND pickup_address LIKE '%Gatot Subroto%');

-- Insert ride_ratings
INSERT INTO ride_ratings (ride_id, passenger_id, driver_id, passenger_rating, driver_rating, passenger_comment, driver_comment)
SELECT
    (SELECT id FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND destination_address LIKE '%Monas%'),
    (SELECT id FROM users WHERE email = 'passenger1@example.com'),
    (SELECT id FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com')),
    5,
    5,
    'Driver was very friendly and ride was smooth!',
    'Passenger was polite and destination was clear.'
WHERE NOT EXISTS (SELECT 1 FROM ride_ratings WHERE ride_id = (SELECT id FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND destination_address LIKE '%Monas%'));

-- Insert driver_locations
INSERT INTO driver_locations (driver_id, latitude, longitude, recorded_at)
SELECT
    (SELECT id FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com')),
    -6.2088,
    106.8456,
    now() - INTERVAL '5 minutes'
WHERE NOT EXISTS (SELECT 1 FROM driver_locations WHERE driver_id = (SELECT id FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com')) AND recorded_at > now() - INTERVAL '10 minutes');

INSERT INTO driver_locations (driver_id, latitude, longitude, recorded_at)
SELECT
    (SELECT id FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com')),
    -6.2090,
    106.8460,
    now() - INTERVAL '2 minutes'
WHERE NOT EXISTS (SELECT 1 FROM driver_locations WHERE driver_id = (SELECT id FROM drivers WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com')) AND recorded_at > now() - INTERVAL '3 minutes');

-- Insert payments
INSERT INTO payments (ride_id, amount, payment_method, payment_status, paid_at)
SELECT
    (SELECT id FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND destination_address LIKE '%Monas%'),
    25000.00,
    'ewallet',
    'paid',
    now() - INTERVAL '5 minutes'
WHERE NOT EXISTS (SELECT 1 FROM payments WHERE ride_id = (SELECT id FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND destination_address LIKE '%Monas%'));

INSERT INTO payments (ride_id, amount, payment_method, payment_status)
SELECT
    (SELECT id FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger2@example.com') AND destination_address LIKE '%Bundaran HI%'),
    18000.00,
    'cash',
    'pending'
WHERE NOT EXISTS (SELECT 1 FROM payments WHERE ride_id = (SELECT id FROM rides WHERE passenger_id = (SELECT id FROM users WHERE email = 'passenger2@example.com') AND destination_address LIKE '%Bundaran HI%'));

-- Insert notifications
INSERT INTO notifications (user_id, title, message, notification_type, is_read)
SELECT
    (SELECT id FROM users WHERE email = 'passenger1@example.com'),
    'Ride Completed!',
    'Your ride to Monas has been completed. Thank you for using KMON VenturePath.',
    'ride',
    false
WHERE NOT EXISTS (SELECT 1 FROM notifications WHERE user_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND title = 'Ride Completed!');

INSERT INTO notifications (user_id, title, message, notification_type, is_read)
SELECT
    (SELECT id FROM users WHERE email = 'driver1@example.com'),
    'New Ride Request!',
    'You have a new ride request from Alice Passenger.',
    'ride',
    false
WHERE NOT EXISTS (SELECT 1 FROM notifications WHERE user_id = (SELECT id FROM users WHERE email = 'driver1@example.com') AND title = 'New Ride Request!');

INSERT INTO notifications (user_id, title, message, notification_type, is_read)
SELECT
    (SELECT id FROM users WHERE email = 'passenger2@example.com'),
    'Driver Assigned!',
    'Bob Driver has been assigned to your ride. He is on his way!',
    'ride',
    false
WHERE NOT EXISTS (SELECT 1 FROM notifications WHERE user_id = (SELECT id FROM users WHERE email = 'passenger2@example.com') AND title = 'Driver Assigned!');

INSERT INTO notifications (user_id, title, message, notification_type, is_read)
SELECT
    (SELECT id FROM users WHERE email = 'passenger1@example.com'),
    'Payment Successful!',
    'Your payment for the ride to Monas was successful.',
    'payment',
    true
WHERE NOT EXISTS (SELECT 1 FROM notifications WHERE user_id = (SELECT id FROM users WHERE email = 'passenger1@example.com') AND title = 'Payment Successful!');