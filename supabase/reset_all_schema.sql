-- RESET ALL SCHEMA AND TABLES
-- WARNING: This will delete ALL data and schema in your database
-- Run this in Supabase SQL Editor

-- Drop all existing policies first
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Users can insert own profile" ON users;
DROP POLICY IF EXISTS "Drivers can view own profile" ON drivers;
DROP POLICY IF EXISTS "Drivers can update own profile" ON drivers;
DROP POLICY IF EXISTS "Drivers can insert own profile" ON drivers;
DROP POLICY IF EXISTS "Users can view routes" ON routes;
DROP POLICY IF EXISTS "Users can create routes" ON routes;
DROP POLICY IF EXISTS "Users can view rides" ON rides;
DROP POLICY IF EXISTS "Users can create rides" ON rides;
DROP POLICY IF EXISTS "Users can update own rides" ON rides;
DROP POLICY IF EXISTS "Users can view locations" ON locations;

-- Drop all functions and triggers
DROP FUNCTION IF EXISTS handle_new_user() CASCADE;
DROP FUNCTION IF EXISTS handle_new_driver() CASCADE;
DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;

-- Drop all tables (in correct order to handle foreign keys)
DROP TABLE IF EXISTS rides CASCADE;
DROP TABLE IF EXISTS routes CASCADE;
DROP TABLE IF EXISTS drivers CASCADE;
DROP TABLE IF EXISTS locations CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- Drop any custom types
DROP TYPE IF EXISTS ride_status CASCADE;
DROP TYPE IF EXISTS driver_status CASCADE;

-- Clear any remaining schema objects
DO $$ 
DECLARE 
    r RECORD;
BEGIN
    -- Drop all remaining tables in public schema
    FOR r IN (SELECT tablename FROM pg_tables WHERE schemaname = 'public') 
    LOOP
        EXECUTE 'DROP TABLE IF EXISTS ' || quote_ident(r.tablename) || ' CASCADE';
    END LOOP;
    
    -- Drop all remaining functions in public schema
    FOR r IN (SELECT proname, pg_get_function_identity_arguments(oid) as args 
              FROM pg_proc 
              WHERE pronamespace = 'public'::regnamespace) 
    LOOP
        EXECUTE 'DROP FUNCTION IF EXISTS ' || quote_ident(r.proname) || '(' || r.args || ') CASCADE';
    END LOOP;
    
    -- Drop all remaining types in public schema
    FOR r IN (SELECT typname FROM pg_type WHERE typnamespace = 'public'::regnamespace AND typtype = 'e') 
    LOOP
        EXECUTE 'DROP TYPE IF EXISTS ' || quote_ident(r.typname) || ' CASCADE';
    END LOOP;
END $$;

-- Reset sequences if any
DROP SEQUENCE IF EXISTS users_id_seq CASCADE;
DROP SEQUENCE IF EXISTS drivers_id_seq CASCADE;
DROP SEQUENCE IF EXISTS routes_id_seq CASCADE;
DROP SEQUENCE IF EXISTS rides_id_seq CASCADE;
DROP SEQUENCE IF EXISTS locations_id_seq CASCADE;

-- Disable RLS on auth.users if it was enabled
ALTER TABLE auth.users DISABLE ROW LEVEL SECURITY;

-- Success message
SELECT 'All schema and tables have been reset successfully!' as message;