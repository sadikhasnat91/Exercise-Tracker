-- Migration: Refactor Plans, Training & Analysis Schema
-- Core principle:
-- Plans = workout_programs -> program_training_days -> program_exercises
-- Training = workout_sessions -> workout_exercise_logs -> workout_set_logs
-- PRs & Analysis = exercise_personal_records + aggregated workout logs

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. WORKOUT PROGRAMS (Digital Workout Notebook)
CREATE TABLE IF NOT EXISTS public.workout_programs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    duration_weeks INT NOT NULL DEFAULT 12,
    notes TEXT,
    is_active BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. PROGRAM TRAINING DAYS (Organized by Weekday + Focus)
CREATE TABLE IF NOT EXISTS public.program_training_days (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    program_id UUID NOT NULL REFERENCES public.workout_programs(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    weekday TEXT NOT NULL DEFAULT 'Saturday',
    day_title TEXT NOT NULL,
    order_index INT NOT NULL DEFAULT 0,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. PROGRAM EXERCISES
CREATE TABLE IF NOT EXISTS public.program_exercises (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    training_day_id UUID NOT NULL REFERENCES public.program_training_days(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    exercise_name TEXT NOT NULL,
    target_muscle TEXT NOT NULL DEFAULT 'General',
    equipment_type TEXT NOT NULL DEFAULT 'Barbell',
    target_sets INT NOT NULL DEFAULT 3,
    target_reps INT NOT NULL DEFAULT 10,
    rest_seconds INT NOT NULL DEFAULT 90,
    order_index INT NOT NULL DEFAULT 0,
    notes TEXT
);

-- 4. WORKOUT SESSIONS (Preserves history even if program/day is deleted via ON DELETE SET NULL)
ALTER TABLE public.workout_sessions
    ADD COLUMN IF NOT EXISTS program_id UUID REFERENCES public.workout_programs(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS training_day_id UUID REFERENCES public.program_training_days(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS program_name TEXT,
    ADD COLUMN IF NOT EXISTS day_label TEXT,
    ADD COLUMN IF NOT EXISTS total_volume DOUBLE PRECISION NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS total_sets INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS total_reps INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- 5. WORKOUT EXERCISE LOGS
CREATE TABLE IF NOT EXISTS public.workout_exercise_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES public.workout_sessions(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    program_exercise_id UUID,
    exercise_name TEXT NOT NULL,
    equipment_type TEXT NOT NULL DEFAULT 'Barbell',
    target_muscle TEXT DEFAULT 'General',
    target_sets INT NOT NULL DEFAULT 3,
    target_reps INT NOT NULL DEFAULT 10,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    order_index INT NOT NULL DEFAULT 0,
    total_volume DOUBLE PRECISION NOT NULL DEFAULT 0,
    max_weight DOUBLE PRECISION NOT NULL DEFAULT 0,
    total_reps INT NOT NULL DEFAULT 0,
    best_estimated_1rm DOUBLE PRECISION NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. WORKOUT SET LOGS
CREATE TABLE IF NOT EXISTS public.workout_set_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    exercise_log_id UUID NOT NULL REFERENCES public.workout_exercise_logs(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    set_number INT NOT NULL,
    weight_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    additional_weight_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    reps INT NOT NULL DEFAULT 0,
    is_bodyweight BOOLEAN NOT NULL DEFAULT FALSE,
    is_completed BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. EXERCISE PERSONAL RECORDS (Calculated from actual workout history)
CREATE TABLE IF NOT EXISTS public.exercise_personal_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    exercise_key TEXT NOT NULL,
    exercise_name TEXT NOT NULL,
    equipment_type TEXT NOT NULL DEFAULT 'Barbell',
    max_weight_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    best_estimated_1rm_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    best_set_reps INT NOT NULL DEFAULT 0,
    best_set_weight_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    previous_max_weight_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    previous_estimated_1rm_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    previous_best_reps INT NOT NULL DEFAULT 0,
    achieved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, exercise_key)
);

-- Indexes for fast queries
CREATE INDEX IF NOT EXISTS idx_workout_programs_user ON public.workout_programs (user_id, created_at);
CREATE INDEX IF NOT EXISTS idx_program_days_program ON public.program_training_days (program_id, order_index);
CREATE INDEX IF NOT EXISTS idx_program_exercises_day ON public.program_exercises (training_day_id, order_index);
CREATE INDEX IF NOT EXISTS idx_workout_sessions_user_date ON public.workout_sessions (user_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_workout_exercise_logs_session ON public.workout_exercise_logs (session_id, order_index);
CREATE INDEX IF NOT EXISTS idx_workout_set_logs_ex ON public.workout_set_logs (exercise_log_id, set_number);
CREATE INDEX IF NOT EXISTS idx_pr_user_key ON public.exercise_personal_records (user_id, exercise_key);

-- Enable Row Level Security
ALTER TABLE public.workout_programs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.program_training_days ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.program_exercises ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_exercise_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_set_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exercise_personal_records ENABLE ROW LEVEL SECURITY;

-- Strict User Ownership Policies (auth.uid() = user_id)
DROP POLICY IF EXISTS "Users manage own workout programs" ON public.workout_programs;
CREATE POLICY "Users manage own workout programs"
    ON public.workout_programs FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own program days" ON public.program_training_days;
CREATE POLICY "Users manage own program days"
    ON public.program_training_days FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own program exercises" ON public.program_exercises;
CREATE POLICY "Users manage own program exercises"
    ON public.program_exercises FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own workout sessions" ON public.workout_sessions;
CREATE POLICY "Users manage own workout sessions"
    ON public.workout_sessions FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own workout exercise logs" ON public.workout_exercise_logs;
CREATE POLICY "Users manage own workout exercise logs"
    ON public.workout_exercise_logs FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own workout set logs" ON public.workout_set_logs;
CREATE POLICY "Users manage own workout set logs"
    ON public.workout_set_logs FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own exercise PRs" ON public.exercise_personal_records;
CREATE POLICY "Users manage own exercise PRs"
    ON public.exercise_personal_records FOR ALL
    TO authenticated
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Ensure table & sequence grants are enabled for authenticated users
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;

