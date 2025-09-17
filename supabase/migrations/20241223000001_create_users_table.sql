-- Create users table
CREATE TABLE IF NOT EXISTS public.users (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    phone text NOT NULL UNIQUE,
    name text,
    email text,
    profile_picture_url text,
    date_of_birth date,
    gender text,
    address text,
    city text,
    province text,
    postal_code text,
    is_driver boolean DEFAULT false,
    driver_license_number text,
    vehicle_type text,
    vehicle_plate_number text,
    vehicle_color text,
    vehicle_model text,
    driver_rating decimal(2,1) DEFAULT 0.0,
    total_rides integer DEFAULT 0,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Create index on phone for fast lookups
CREATE INDEX IF NOT EXISTS idx_users_phone ON public.users (phone);

-- Create index on is_driver for driver queries
CREATE INDEX IF NOT EXISTS idx_users_is_driver ON public.users (is_driver) WHERE is_driver = true;

-- Create index on is_active
CREATE INDEX IF NOT EXISTS idx_users_is_active ON public.users (is_active);

-- Enable Row Level Security
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- Create policy for authenticated users to see their own data
CREATE POLICY "Users can view own profile" ON public.users
    FOR SELECT USING (auth.uid()::text = id::text);

-- Create policy for authenticated users to update their own data
CREATE POLICY "Users can update own profile" ON public.users
    FOR UPDATE USING (auth.uid()::text = id::text);

-- Create policy for authenticated users to insert their own data
CREATE POLICY "Users can insert own profile" ON public.users
    FOR INSERT WITH CHECK (auth.uid()::text = id::text);

-- Create function to automatically update updated_at timestamp
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = timezone('utc'::text, now());
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for updated_at
CREATE TRIGGER users_updated_at
    BEFORE UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();