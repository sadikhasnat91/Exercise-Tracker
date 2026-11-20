-- Supabase PostgreSQL Schema for AI-Powered Smart Fitness & Personal Trainer Platform
-- Enable UUID extension if not enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Profiles Table
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT,
    full_name TEXT,
    avatar_url TEXT,
    age INT,
    height DOUBLE PRECISION, -- in cm
    current_weight DOUBLE PRECISION, -- in kg
    target_weight DOUBLE PRECISION, -- in kg
    gender TEXT,
    experience_level TEXT DEFAULT 'Intermediate', -- Beginner, Intermediate, Advanced
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Fitness Goals Table
CREATE TABLE IF NOT EXISTS public.fitness_goals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    goal_type TEXT NOT NULL DEFAULT 'Muscle Gain', -- Muscle Gain, Fat Loss, Body Recomposition, Strength Improvement, General Fitness
    target_calories INT DEFAULT 2200,
    target_protein DOUBLE PRECISION DEFAULT 140,
    target_carbs DOUBLE PRECISION DEFAULT 250,
    target_fat DOUBLE PRECISION DEFAULT 65,
    weekly_workout_days INT DEFAULT 4,
    target_date DATE,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Exercises Table
CREATE TABLE IF NOT EXISTS public.exercises (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE, -- NULL if global default exercise
    name TEXT NOT NULL,
    target_muscle TEXT NOT NULL, -- Chest, Back, Shoulders, Biceps, Triceps, Legs, Core, Cardio
    secondary_muscles TEXT[] DEFAULT '{}',
    equipment TEXT DEFAULT 'Barbell',
    is_custom BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Workout Routines Table
CREATE TABLE IF NOT EXISTS public.workout_routines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    split_type TEXT NOT NULL DEFAULT 'Push/Pull/Legs', -- Push/Pull/Legs, Upper/Lower, Full Body, Bro Split, Custom
    description TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Routine Days Table
CREATE TABLE IF NOT EXISTS public.routine_days (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    routine_id UUID NOT NULL REFERENCES public.workout_routines(id) ON DELETE CASCADE,
    day_name TEXT NOT NULL,
    day_of_week INT, -- 1=Mon, 7=Sun, NULL=flexible
    order_index INT DEFAULT 0,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Routine Day Exercises Table
CREATE TABLE IF NOT EXISTS public.routine_day_exercises (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    routine_day_id UUID NOT NULL REFERENCES public.routine_days(id) ON DELETE CASCADE,
    exercise_id UUID NOT NULL REFERENCES public.exercises(id) ON DELETE CASCADE,
    order_index INT DEFAULT 0,
    target_sets INT DEFAULT 3,
    target_reps INT DEFAULT 10,
    target_weight DOUBLE PRECISION DEFAULT 0,
    rest_seconds INT DEFAULT 90,
    notes TEXT
);

-- 7. Workout Sessions Table (Logged workout history)
CREATE TABLE IF NOT EXISTS public.workout_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    routine_id UUID REFERENCES public.workout_routines(id) ON DELETE SET NULL,
    routine_day_id UUID REFERENCES public.routine_days(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    duration_seconds INT DEFAULT 0,
    status TEXT DEFAULT 'completed', -- in_progress, completed, abandoned
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 8. Workout Session Exercises Table
CREATE TABLE IF NOT EXISTS public.workout_session_exercises (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES public.workout_sessions(id) ON DELETE CASCADE,
    exercise_id UUID REFERENCES public.exercises(id) ON DELETE SET NULL,
    exercise_name TEXT NOT NULL,
    target_muscle TEXT,
    order_index INT DEFAULT 0,
    notes TEXT
);

-- 9. Workout Sets Table
CREATE TABLE IF NOT EXISTS public.workout_sets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_exercise_id UUID NOT NULL REFERENCES public.workout_session_exercises(id) ON DELETE CASCADE,
    set_number INT NOT NULL,
    reps INT NOT NULL DEFAULT 0,
    weight DOUBLE PRECISION NOT NULL DEFAULT 0,
    set_type TEXT DEFAULT 'Normal', -- Normal, Superset, Drop Set, Giant Set, Warmup
    is_completed BOOLEAN DEFAULT TRUE,
    rest_seconds INT DEFAULT 60,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 10. Body Weight Logs Table
CREATE TABLE IF NOT EXISTS public.body_weight_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    weight DOUBLE PRECISION NOT NULL,
    log_date DATE NOT NULL DEFAULT CURRENT_DATE,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 11. Body Progress Photos Table
CREATE TABLE IF NOT EXISTS public.body_progress_photos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    photo_url TEXT NOT NULL,
    pose_type TEXT DEFAULT 'Front', -- Front, Side, Back, Flexed, Relaxed
    log_date DATE NOT NULL DEFAULT CURRENT_DATE,
    notes TEXT,
    ai_analysis TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 12. Nutrition Logs Table (Daily aggregated totals)
CREATE TABLE IF NOT EXISTS public.nutrition_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    log_date DATE NOT NULL DEFAULT CURRENT_DATE,
    total_calories DOUBLE PRECISION DEFAULT 0,
    total_protein DOUBLE PRECISION DEFAULT 0,
    total_carbs DOUBLE PRECISION DEFAULT 0,
    total_fat DOUBLE PRECISION DEFAULT 0,
    target_calories DOUBLE PRECISION DEFAULT 2200,
    target_protein DOUBLE PRECISION DEFAULT 140,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, log_date)
);

-- 13. Food Entries Table
CREATE TABLE IF NOT EXISTS public.food_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nutrition_log_id UUID NOT NULL REFERENCES public.nutrition_logs(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    food_name TEXT NOT NULL,
    meal_type TEXT NOT NULL, -- Breakfast, Lunch, Dinner, Snack, Pre-Workout, Post-Workout
    serving_size TEXT DEFAULT '1 serving',
    calories DOUBLE PRECISION NOT NULL DEFAULT 0,
    protein DOUBLE PRECISION NOT NULL DEFAULT 0,
    carbs DOUBLE PRECISION NOT NULL DEFAULT 0,
    fat DOUBLE PRECISION NOT NULL DEFAULT 0,
    logged_at TIMESTAMPTZ DEFAULT NOW()
);

-- 14. Gym Reminders Table
CREATE TABLE IF NOT EXISTS public.gym_reminders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title TEXT NOT NULL DEFAULT 'Gym Time',
    message TEXT NOT NULL DEFAULT 'Time for your workout session!',
    reminder_time TIME NOT NULL DEFAULT '18:00:00',
    days_of_week INT[] NOT NULL DEFAULT '{1,2,3,4,5}', -- 1=Mon, 7=Sun
    is_enabled BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 15. AI Chat Sessions Table
CREATE TABLE IF NOT EXISTS public.ai_chat_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title TEXT DEFAULT 'Fitness Consultation',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 16. AI Chat Messages Table
CREATE TABLE IF NOT EXISTS public.ai_chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES public.ai_chat_sessions(id) ON DELETE CASCADE,
    sender TEXT NOT NULL, -- 'user' or 'ai'
    message TEXT NOT NULL,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 17. AI Analysis History Table
CREATE TABLE IF NOT EXISTS public.ai_analysis_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    analysis_type TEXT NOT NULL, -- 'food', 'photo', 'daily_summary', 'workout_recommendation'
    input_data TEXT,
    result JSONB NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable Row Level Security (RLS) on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fitness_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exercises ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_routines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.routine_days ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.routine_day_exercises ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_session_exercises ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_sets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.body_weight_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.body_progress_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nutrition_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.food_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gym_reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_chat_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_analysis_history ENABLE ROW LEVEL SECURITY;

-- RLS Policies: User ownership enforcement
CREATE POLICY "Users can view and update their own profile" 
    ON public.profiles FOR ALL USING (auth.uid() = id);

CREATE POLICY "Users can manage their own fitness goals" 
    ON public.fitness_goals FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can view public or own exercises" 
    ON public.exercises FOR ALL USING (user_id IS NULL OR auth.uid() = user_id);

CREATE POLICY "Users can manage their own workout routines" 
    ON public.workout_routines FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage routine days through routine ownership" 
    ON public.routine_days FOR ALL USING (
        EXISTS (SELECT 1 FROM public.workout_routines r WHERE r.id = routine_days.routine_id AND r.user_id = auth.uid())
    );

CREATE POLICY "Users can manage routine day exercises through routine ownership" 
    ON public.routine_day_exercises FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.routine_days d
            JOIN public.workout_routines r ON r.id = d.routine_id
            WHERE d.id = routine_day_exercises.routine_day_id AND r.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can manage their workout sessions" 
    ON public.workout_sessions FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage session exercises through session ownership" 
    ON public.workout_session_exercises FOR ALL USING (
        EXISTS (SELECT 1 FROM public.workout_sessions s WHERE s.id = workout_session_exercises.session_id AND s.user_id = auth.uid())
    );

CREATE POLICY "Users can manage workout sets through session exercise ownership" 
    ON public.workout_sets FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.workout_session_exercises se
            JOIN public.workout_sessions s ON s.id = se.session_id
            WHERE se.id = workout_sets.session_exercise_id AND s.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can manage their body weight logs" 
    ON public.body_weight_logs FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their body progress photos" 
    ON public.body_progress_photos FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their nutrition logs" 
    ON public.nutrition_logs FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their food entries" 
    ON public.food_entries FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their gym reminders" 
    ON public.gym_reminders FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their AI chat sessions" 
    ON public.ai_chat_sessions FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their AI chat messages" 
    ON public.ai_chat_messages FOR ALL USING (
        EXISTS (SELECT 1 FROM public.ai_chat_sessions cs WHERE cs.id = ai_chat_messages.session_id AND cs.user_id = auth.uid())
    );

CREATE POLICY "Users can manage their AI analysis history" 
    ON public.ai_analysis_history FOR ALL USING (auth.uid() = user_id);

-- Profile auto-creation on auth signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, avatar_url)
    VALUES (new.id, new.email, new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'avatar_url');
    
    INSERT INTO public.fitness_goals (user_id, goal_type)
    VALUES (new.id, 'Muscle Gain');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Seed Default Exercises
INSERT INTO public.exercises (name, target_muscle, equipment, is_custom) VALUES
('Barbell Bench Press', 'Chest', 'Barbell', FALSE),
('Incline Dumbbell Press', 'Chest', 'Dumbbell', FALSE),
('Chest Fly', 'Chest', 'Cable', FALSE),
('Pull Up', 'Back', 'Bodyweight', FALSE),
('Barbell Deadlift', 'Back', 'Barbell', FALSE),
('Bent Over Row', 'Back', 'Barbell', FALSE),
('Lat Pulldown', 'Back', 'Cable', FALSE),
('Overhead Shoulder Press', 'Shoulders', 'Barbell', FALSE),
('Lateral Raise', 'Shoulders', 'Dumbbell', FALSE),
('Barbell Bicep Curl', 'Biceps', 'Barbell', FALSE),
('Hammer Curl', 'Biceps', 'Dumbbell', FALSE),
('Tricep Rope Pushdown', 'Triceps', 'Cable', FALSE),
('Skull Crusher', 'Triceps', 'Barbell', FALSE),
('Barbell Squat', 'Legs', 'Barbell', FALSE),
('Leg Press', 'Legs', 'Machine', FALSE),
('Romanian Deadlift', 'Legs', 'Barbell', FALSE),
('Standing Calf Raise', 'Legs', 'Machine', FALSE),
('Hanging Leg Raise', 'Core', 'Bodyweight', FALSE),
('Plank', 'Core', 'Bodyweight', FALSE),
('Treadmill Running', 'Cardio', 'Machine', FALSE)
ON CONFLICT DO NOTHING;

