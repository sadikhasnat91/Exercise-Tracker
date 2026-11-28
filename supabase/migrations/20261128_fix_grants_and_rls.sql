-- Migration: Fix PostgreSQL table/sequence privileges for authenticated & anon roles
-- Resolves: PostgrestException (code 42501: permission denied for table ...)

GRANT USAGE ON SCHEMA public TO anon, authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- Allow anon role to read public default exercises
GRANT SELECT ON public.exercises TO anon;

-- Ensure future tables/sequences created in public schema also grant privileges
ALTER DEFAULT PRIVILEGES IN SCHEMA public
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO authenticated;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
GRANT USAGE, SELECT ON SEQUENCES TO authenticated;

