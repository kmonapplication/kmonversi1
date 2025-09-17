-- KMON VenturePath Row Level Security Policies
-- Security policies for all tables

-- Enable RLS on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE drivers ENABLE ROW LEVEL SECURITY;
ALTER TABLE rides ENABLE ROW LEVEL SECURITY;
ALTER TABLE ride_ratings ENABLE ROW LEVEL SECURITY;
ALTER TABLE locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE driver_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Users table policies
CREATE POLICY "Users can view their own profile" ON users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile" ON users
    FOR INSERT WITH CHECK (true);

CREATE POLICY "Users can update their own profile" ON users
    FOR UPDATE USING (auth.uid() = id) WITH CHECK (true);

CREATE POLICY "Users can delete their own profile" ON users
    FOR DELETE USING (auth.uid() = id);

-- Drivers table policies
CREATE POLICY "Drivers can view their own driver profile" ON drivers
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Anyone can view active available drivers" ON drivers
    FOR SELECT USING (is_active = true AND is_verified = true);

CREATE POLICY "Authenticated users can create driver profile" ON drivers
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Drivers can update their own profile" ON drivers
    FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Drivers can delete their own profile" ON drivers
    FOR DELETE USING (user_id = auth.uid());

-- Rides table policies
CREATE POLICY "Users can view their own rides as passenger" ON rides
    FOR SELECT USING (passenger_id = auth.uid());

CREATE POLICY "Drivers can view assigned rides" ON rides
    FOR SELECT USING (driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid()));

CREATE POLICY "Passengers can create ride requests" ON rides
    FOR INSERT WITH CHECK (passenger_id = auth.uid());

CREATE POLICY "Passengers can update their own rides" ON rides
    FOR UPDATE USING (passenger_id = auth.uid()) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Drivers can update assigned rides" ON rides
    FOR UPDATE USING (driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid())) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can delete their own rides" ON rides
    FOR DELETE USING (passenger_id = auth.uid() OR driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid()));

-- Ride ratings table policies
CREATE POLICY "Users can view ratings for their rides" ON ride_ratings
    FOR SELECT USING (passenger_id = auth.uid() OR driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid()));

CREATE POLICY "Authenticated users can create ratings" ON ride_ratings
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can update their own ratings" ON ride_ratings
    FOR UPDATE USING (passenger_id = auth.uid() OR driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid())) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can delete their own ratings" ON ride_ratings
    FOR DELETE USING (passenger_id = auth.uid() OR driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid()));

-- Locations table policies (public locations)
CREATE POLICY "Anyone can view active locations" ON locations
    FOR SELECT USING (is_active = true);

CREATE POLICY "Authenticated users can create locations" ON locations
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Authenticated users can update locations" ON locations
    FOR UPDATE USING (auth.role() = 'authenticated') WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Authenticated users can delete locations" ON locations
    FOR DELETE USING (auth.role() = 'authenticated');

-- User locations table policies (personal saved locations)
CREATE POLICY "Users can view their own saved locations" ON user_locations
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can create their own saved locations" ON user_locations
    FOR INSERT WITH CHECK (user_id = auth.uid());

CREATE POLICY "Users can update their own saved locations" ON user_locations
    FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can delete their own saved locations" ON user_locations
    FOR DELETE USING (user_id = auth.uid());

-- Driver locations table policies
CREATE POLICY "Drivers can view their own location history" ON driver_locations
    FOR SELECT USING (driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid()));

CREATE POLICY "Drivers can create location records" ON driver_locations
    FOR INSERT WITH CHECK (driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid()));

CREATE POLICY "Drivers can update their location records" ON driver_locations
    FOR UPDATE USING (driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid())) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Drivers can delete their location records" ON driver_locations
    FOR DELETE USING (driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid()));

-- Payments table policies
CREATE POLICY "Users can view payments for their rides" ON payments
    FOR SELECT USING (ride_id IN (
        SELECT id FROM rides 
        WHERE passenger_id = auth.uid() 
        OR driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid())
    ));

CREATE POLICY "Authenticated users can create payments" ON payments
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can update payments for their rides" ON payments
    FOR UPDATE USING (ride_id IN (
        SELECT id FROM rides 
        WHERE passenger_id = auth.uid() 
        OR driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid())
    )) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can delete payments for their rides" ON payments
    FOR DELETE USING (ride_id IN (
        SELECT id FROM rides 
        WHERE passenger_id = auth.uid() 
        OR driver_id IN (SELECT id FROM drivers WHERE user_id = auth.uid())
    ));

-- Notifications table policies
CREATE POLICY "Users can view their own notifications" ON notifications
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Authenticated users can create notifications" ON notifications
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can update their own notifications" ON notifications
    FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can delete their own notifications" ON notifications
    FOR DELETE USING (user_id = auth.uid());