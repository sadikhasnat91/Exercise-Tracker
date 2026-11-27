-- Migration: Complete Supabase Auth, Dual-Database Sync & Storage RLS
-- Run this in your Supabase SQL Editor after schema.sql

-- 1. Add missing weight_unit column to profiles
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS weight_unit TEXT NOT NULL DEFAULT 'kg';

-- 2. Add updated_at timestamps for conflict-safe synchronization
ALTER TABLE public.workout_sessions
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

ALTER TABLE public.body_weight_logs
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

ALTER TABLE public.nutrition_logs
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

ALTER TABLE public.gym_reminders
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

-- 3. Ensure unique constraint on exercises per user to prevent duplicates during sync
CREATE UNIQUE INDEX IF NOT EXISTS idx_exercises_user_name_unique
ON public.exercises (COALESCE(user_id, '00000000-0000-0000-0000-000000000000'::uuid), LOWER(name));

-- 4. Create Supabase Storage bucket for physique progress photos
INSERT INTO storage.buckets (id, name, public)
VALUES ('body-photos', 'body-photos', TRUE)
ON CONFLICT (id) DO NOTHING;

-- 5. Storage RLS Policies: users can only manage files in their own <auth.uid()>/ folder
DROP POLICY IF EXISTS "Users can upload own body photos" ON storage.objects;
CREATE POLICY "Users can upload own body photos"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'body-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS "Users can view own body photos" ON storage.objects;
CREATE POLICY "Users can view own body photos"
ON storage.objects FOR SELECT
TO authenticated
USING (
    bucket_id = 'body-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

DROP POLICY IF EXISTS "Users can delete own body photos" ON storage.objects;
CREATE POLICY "Users can delete own body photos"
ON storage.objects FOR DELETE
TO authenticated
USING (
    bucket_id = 'body-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
);

-- 6. Strengthen handle_new_user trigger to avoid duplicate profile errors on re-auth
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, avatar_url, weight_unit)
    VALUES (
        new.id,
        new.email,
        COALESCE(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
        new.raw_user_meta_data->>'avatar_url',
        'kg'
    )
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.fitness_goals (user_id, goal_type)
    SELECT new.id, 'Muscle Gain'
    WHERE NOT EXISTS (
        SELECT 1 FROM public.fitness_goals WHERE user_id = new.id
    );

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

