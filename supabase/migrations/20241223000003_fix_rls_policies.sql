-- Fix RLS policies to allow phone checking for login/registration

-- Drop existing policies
DROP POLICY IF EXISTS "Users can view own profile" ON public.users;
DROP POLICY IF EXISTS "Users can update own profile" ON public.users;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;

-- Create new policies that allow phone checking
-- Policy for public to check if phone exists (for login/registration flow)
CREATE POLICY "Public can check phone existence" ON public.users
    FOR SELECT USING (true);

-- Policy for authenticated users to update their own data
CREATE POLICY "Users can update own profile" ON public.users
    FOR UPDATE USING (auth.uid()::text = id::text);

-- Policy for public to insert new users (for registration)
CREATE POLICY "Public can insert new users" ON public.users
    FOR INSERT WITH CHECK (true);

-- Policy for authenticated users to delete their own data
CREATE POLICY "Users can delete own profile" ON public.users
    FOR DELETE USING (auth.uid()::text = id::text);