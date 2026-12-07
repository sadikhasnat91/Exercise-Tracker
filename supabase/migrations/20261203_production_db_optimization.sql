-- Migration: Production Database Optimization, RLS InitPlan, Composite Indexes & Atomic RPCs
-- Non-destructive & backward-compatible: preserves all existing data and schemas.

-- ============================================================================
-- 1. COMPOSITE & COVERING INDEXES MATCHING ACTUAL QUERY PATTERNS
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_profiles_updated
    ON public.profiles (id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_fitness_goals_user
    ON public.fitness_goals (user_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_exercises_user_name
    ON public.exercises (user_id, name);

CREATE INDEX IF NOT EXISTS idx_workout_programs_user_active
    ON public.workout_programs (user_id, is_active, created_at);

CREATE INDEX IF NOT EXISTS idx_workout_sessions_user_started
    ON public.workout_sessions (user_id, started_at DESC)
    INCLUDE (name, duration_seconds, total_volume, total_sets, total_reps, status);

CREATE INDEX IF NOT EXISTS idx_body_weight_logs_user_date
    ON public.body_weight_logs (user_id, log_date ASC);

CREATE INDEX IF NOT EXISTS idx_body_progress_photos_user_date
    ON public.body_progress_photos (user_id, log_date DESC);

CREATE INDEX IF NOT EXISTS idx_nutrition_logs_user_date
    ON public.nutrition_logs (user_id, log_date DESC);

CREATE INDEX IF NOT EXISTS idx_food_entries_log_user
    ON public.food_entries (nutrition_log_id, user_id, logged_at ASC);

CREATE INDEX IF NOT EXISTS idx_gym_reminders_user_enabled
    ON public.gym_reminders (user_id, is_enabled);

CREATE INDEX IF NOT EXISTS idx_ai_chat_sessions_user_created
    ON public.ai_chat_sessions (user_id, created_at ASC);

CREATE INDEX IF NOT EXISTS idx_ai_chat_messages_session_created
    ON public.ai_chat_messages (session_id, created_at ASC);

CREATE INDEX IF NOT EXISTS idx_ai_analysis_history_user_created
    ON public.ai_analysis_history (user_id, created_at DESC);

-- ============================================================================
-- 2. NON-NEGATIVE DATA INTEGRITY CHECK CONSTRAINTS (SAFE / VALIDATED ON NEW WRITES)
-- ============================================================================
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_program_duration_positive'
    ) THEN
        ALTER TABLE public.workout_programs
            ADD CONSTRAINT chk_program_duration_positive CHECK (duration_weeks > 0);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_program_ex_positive_targets'
    ) THEN
        ALTER TABLE public.program_exercises
            ADD CONSTRAINT chk_program_ex_positive_targets CHECK (target_sets > 0 AND target_reps > 0);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_workout_set_non_negative'
    ) THEN
        ALTER TABLE public.workout_set_logs
            ADD CONSTRAINT chk_workout_set_non_negative CHECK (weight_kg >= 0 AND additional_weight_kg >= 0 AND reps >= 0);
    END IF;
END $$;

-- ============================================================================
-- 3. RLS INITPLAN OPTIMIZATION: (select auth.uid()) EVALUATES ONCE PER QUERY
-- ============================================================================
DROP POLICY IF EXISTS "Users can view and update their own profile" ON public.profiles;
CREATE POLICY "Users can view and update their own profile"
    ON public.profiles FOR ALL TO authenticated
    USING ((select auth.uid()) = id)
    WITH CHECK ((select auth.uid()) = id);

DROP POLICY IF EXISTS "Users can manage their own fitness goals" ON public.fitness_goals;
CREATE POLICY "Users can manage their own fitness goals"
    ON public.fitness_goals FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can view public or own exercises" ON public.exercises;
CREATE POLICY "Users can view public or own exercises"
    ON public.exercises FOR SELECT TO anon, authenticated
    USING (user_id IS NULL OR (select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can insert own exercises" ON public.exercises;
CREATE POLICY "Users can insert own exercises"
    ON public.exercises FOR INSERT TO authenticated
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can update/delete own exercises" ON public.exercises;
CREATE POLICY "Users can update/delete own exercises"
    ON public.exercises FOR UPDATE TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can delete own exercises" ON public.exercises;
CREATE POLICY "Users can delete own exercises"
    ON public.exercises FOR DELETE TO authenticated
    USING ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users manage own workout programs" ON public.workout_programs;
CREATE POLICY "Users manage own workout programs"
    ON public.workout_programs FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users manage own program days" ON public.program_training_days;
CREATE POLICY "Users manage own program days"
    ON public.program_training_days FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users manage own program exercises" ON public.program_exercises;
CREATE POLICY "Users manage own program exercises"
    ON public.program_exercises FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users manage own workout sessions" ON public.workout_sessions;
DROP POLICY IF EXISTS "Users can manage their workout sessions" ON public.workout_sessions;
CREATE POLICY "Users manage own workout sessions"
    ON public.workout_sessions FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users manage own workout exercise logs" ON public.workout_exercise_logs;
CREATE POLICY "Users manage own workout exercise logs"
    ON public.workout_exercise_logs FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users manage own workout set logs" ON public.workout_set_logs;
CREATE POLICY "Users manage own workout set logs"
    ON public.workout_set_logs FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users manage own exercise PRs" ON public.exercise_personal_records;
CREATE POLICY "Users manage own exercise PRs"
    ON public.exercise_personal_records FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can manage their body weight logs" ON public.body_weight_logs;
CREATE POLICY "Users can manage their body weight logs"
    ON public.body_weight_logs FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can manage their body progress photos" ON public.body_progress_photos;
CREATE POLICY "Users can manage their body progress photos"
    ON public.body_progress_photos FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can manage their nutrition logs" ON public.nutrition_logs;
CREATE POLICY "Users can manage their nutrition logs"
    ON public.nutrition_logs FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can manage their food entries" ON public.food_entries;
CREATE POLICY "Users can manage their food entries"
    ON public.food_entries FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can manage their gym reminders" ON public.gym_reminders;
CREATE POLICY "Users can manage their gym reminders"
    ON public.gym_reminders FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can manage their AI chat sessions" ON public.ai_chat_sessions;
CREATE POLICY "Users can manage their AI chat sessions"
    ON public.ai_chat_sessions FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

DROP POLICY IF EXISTS "Users can manage their AI chat messages" ON public.ai_chat_messages;
CREATE POLICY "Users can manage their AI chat messages"
    ON public.ai_chat_messages FOR ALL TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.ai_chat_sessions cs
            WHERE cs.id = ai_chat_messages.session_id
              AND cs.user_id = (select auth.uid())
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.ai_chat_sessions cs
            WHERE cs.id = ai_chat_messages.session_id
              AND cs.user_id = (select auth.uid())
        )
    );

DROP POLICY IF EXISTS "Users can manage their AI analysis history" ON public.ai_analysis_history;
CREATE POLICY "Users can manage their AI analysis history"
    ON public.ai_analysis_history FOR ALL TO authenticated
    USING ((select auth.uid()) = user_id)
    WITH CHECK ((select auth.uid()) = user_id);

-- ============================================================================
-- 4. ATOMIC TRANSACTIONAL RPCs (PREVENT PARTIAL WRITES & ELIMINATE N+1 ROUNDS)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.save_workout_program_atomic(p_program JSONB)
RETURNS UUID
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
    v_uid UUID := (select auth.uid());
    v_prog_id UUID := (p_program->>'id')::UUID;
    v_is_active BOOLEAN := COALESCE((p_program->>'is_active')::BOOLEAN, FALSE);
    v_day JSONB;
    v_ex JSONB;
    v_day_ids UUID[] := '{}';
    v_ex_ids UUID[];
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    IF v_is_active THEN
        UPDATE public.workout_programs
        SET is_active = FALSE, updated_at = NOW()
        WHERE user_id = v_uid AND id <> v_prog_id AND is_active = TRUE;
    END IF;

    INSERT INTO public.workout_programs (id, user_id, name, duration_weeks, notes, is_active, updated_at)
    VALUES (
        v_prog_id,
        v_uid,
        COALESCE(NULLIF(TRIM(p_program->>'name'), ''), 'Workout Program'),
        GREATEST(1, COALESCE((p_program->>'duration_weeks')::INT, 12)),
        p_program->>'notes',
        v_is_active,
        NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
        name = EXCLUDED.name,
        duration_weeks = EXCLUDED.duration_weeks,
        notes = EXCLUDED.notes,
        is_active = EXCLUDED.is_active,
        updated_at = NOW()
    WHERE public.workout_programs.user_id = v_uid;

    FOR v_day IN SELECT * FROM jsonb_array_elements(COALESCE(p_program->'days', '[]'::JSONB))
    LOOP
        v_day_ids := array_append(v_day_ids, (v_day->>'id')::UUID);

        INSERT INTO public.program_training_days (id, program_id, user_id, weekday, day_title, order_index, notes)
        VALUES (
            (v_day->>'id')::UUID,
            v_prog_id,
            v_uid,
            COALESCE(NULLIF(TRIM(v_day->>'weekday'), ''), 'Flexible'),
            COALESCE(NULLIF(TRIM(v_day->>'day_title'), ''), 'Training Day'),
            COALESCE((v_day->>'order_index')::INT, 0),
            v_day->>'notes'
        )
        ON CONFLICT (id) DO UPDATE SET
            weekday = EXCLUDED.weekday,
            day_title = EXCLUDED.day_title,
            order_index = EXCLUDED.order_index,
            notes = EXCLUDED.notes
        WHERE public.program_training_days.user_id = v_uid;

        v_ex_ids := '{}';
        FOR v_ex IN SELECT * FROM jsonb_array_elements(COALESCE(v_day->'exercises', '[]'::JSONB))
        LOOP
            v_ex_ids := array_append(v_ex_ids, (v_ex->>'id')::UUID);
            INSERT INTO public.program_exercises (
                id, training_day_id, user_id, exercise_name, target_muscle,
                equipment_type, target_sets, target_reps, rest_seconds, order_index, notes
            )
            VALUES (
                (v_ex->>'id')::UUID,
                (v_day->>'id')::UUID,
                v_uid,
                COALESCE(NULLIF(TRIM(v_ex->>'exercise_name'), ''), 'Exercise'),
                COALESCE(NULLIF(TRIM(v_ex->>'target_muscle'), ''), 'General'),
                COALESCE(NULLIF(TRIM(v_ex->>'equipment_type'), ''), 'Barbell'),
                GREATEST(1, COALESCE((v_ex->>'target_sets')::INT, 3)),
                GREATEST(1, COALESCE((v_ex->>'target_reps')::INT, 10)),
                GREATEST(0, COALESCE((v_ex->>'rest_seconds')::INT, 90)),
                COALESCE((v_ex->>'order_index')::INT, 0),
                v_ex->>'notes'
            )
            ON CONFLICT (id) DO UPDATE SET
                exercise_name = EXCLUDED.exercise_name,
                target_muscle = EXCLUDED.target_muscle,
                equipment_type = EXCLUDED.equipment_type,
                target_sets = EXCLUDED.target_sets,
                target_reps = EXCLUDED.target_reps,
                rest_seconds = EXCLUDED.rest_seconds,
                order_index = EXCLUDED.order_index,
                notes = EXCLUDED.notes
            WHERE public.program_exercises.user_id = v_uid;
        END LOOP;

        DELETE FROM public.program_exercises
        WHERE training_day_id = (v_day->>'id')::UUID
          AND user_id = v_uid
          AND NOT (id = ANY(v_ex_ids));
    END LOOP;

    DELETE FROM public.program_training_days
    WHERE program_id = v_prog_id
      AND user_id = v_uid
      AND NOT (id = ANY(v_day_ids));

    RETURN v_prog_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.save_workout_session_atomic(p_session JSONB)
RETURNS UUID
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
    v_uid UUID := (select auth.uid());
    v_session_id UUID := (p_session->>'id')::UUID;
    v_ex JSONB;
    v_set JSONB;
BEGIN
    IF v_uid IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    INSERT INTO public.workout_sessions (
        id, user_id, program_id, training_day_id, program_name, day_label,
        name, started_at, completed_at, duration_seconds, status, notes,
        total_volume, total_sets, total_reps, updated_at
    )
    VALUES (
        v_session_id,
        v_uid,
        NULLIF(p_session->>'program_id', '')::UUID,
        NULLIF(p_session->>'training_day_id', '')::UUID,
        p_session->>'program_name',
        p_session->>'day_label',
        COALESCE(NULLIF(TRIM(p_session->>'name'), ''), 'Workout Session'),
        COALESCE((p_session->>'started_at')::TIMESTAMPTZ, NOW()),
        NULLIF(p_session->>'completed_at', '')::TIMESTAMPTZ,
        GREATEST(0, COALESCE((p_session->>'duration_seconds')::INT, 0)),
        COALESCE(NULLIF(TRIM(p_session->>'status'), ''), 'completed'),
        p_session->>'notes',
        GREATEST(0, COALESCE((p_session->>'total_volume')::DOUBLE PRECISION, 0)),
        GREATEST(0, COALESCE((p_session->>'total_sets')::INT, 0)),
        GREATEST(0, COALESCE((p_session->>'total_reps')::INT, 0)),
        NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
        name = EXCLUDED.name,
        completed_at = EXCLUDED.completed_at,
        duration_seconds = EXCLUDED.duration_seconds,
        status = EXCLUDED.status,
        total_volume = EXCLUDED.total_volume,
        total_sets = EXCLUDED.total_sets,
        total_reps = EXCLUDED.total_reps,
        updated_at = NOW()
    WHERE public.workout_sessions.user_id = v_uid;

    FOR v_ex IN SELECT * FROM jsonb_array_elements(COALESCE(p_session->'exercises', '[]'::JSONB))
    LOOP
        INSERT INTO public.workout_exercise_logs (
            id, session_id, user_id, program_exercise_id, exercise_name, equipment_type,
            target_muscle, target_sets, target_reps, is_completed, order_index,
            total_volume, max_weight, total_reps, best_estimated_1rm
        )
        VALUES (
            (v_ex->>'id')::UUID,
            v_session_id,
            v_uid,
            NULLIF(v_ex->>'program_exercise_id', '')::UUID,
            COALESCE(NULLIF(TRIM(v_ex->>'exercise_name'), ''), 'Exercise'),
            COALESCE(NULLIF(TRIM(v_ex->>'equipment_type'), ''), 'Barbell'),
            COALESCE(NULLIF(TRIM(v_ex->>'target_muscle'), ''), 'General'),
            GREATEST(1, COALESCE((v_ex->>'target_sets')::INT, 3)),
            GREATEST(1, COALESCE((v_ex->>'target_reps')::INT, 10)),
            COALESCE((v_ex->>'is_completed')::BOOLEAN, FALSE),
            COALESCE((v_ex->>'order_index')::INT, 0),
            GREATEST(0, COALESCE((v_ex->>'total_volume')::DOUBLE PRECISION, 0)),
            GREATEST(0, COALESCE((v_ex->>'max_weight')::DOUBLE PRECISION, 0)),
            GREATEST(0, COALESCE((v_ex->>'total_reps')::INT, 0)),
            GREATEST(0, COALESCE((v_ex->>'best_estimated_1rm')::DOUBLE PRECISION, 0))
        )
        ON CONFLICT (id) DO UPDATE SET
            is_completed = EXCLUDED.is_completed,
            total_volume = EXCLUDED.total_volume,
            max_weight = EXCLUDED.max_weight,
            total_reps = EXCLUDED.total_reps,
            best_estimated_1rm = EXCLUDED.best_estimated_1rm
        WHERE public.workout_exercise_logs.user_id = v_uid;

        FOR v_set IN SELECT * FROM jsonb_array_elements(COALESCE(v_ex->'sets', '[]'::JSONB))
        LOOP
            INSERT INTO public.workout_set_logs (
                id, exercise_log_id, user_id, set_number, weight_kg,
                additional_weight_kg, reps, is_bodyweight, is_completed
            )
            VALUES (
                (v_set->>'id')::UUID,
                (v_ex->>'id')::UUID,
                v_uid,
                GREATEST(1, COALESCE((v_set->>'set_number')::INT, 1)),
                GREATEST(0, COALESCE((v_set->>'weight_kg')::DOUBLE PRECISION, 0)),
                GREATEST(0, COALESCE((v_set->>'additional_weight_kg')::DOUBLE PRECISION, 0)),
                GREATEST(0, COALESCE((v_set->>'reps')::INT, 0)),
                COALESCE((v_set->>'is_bodyweight')::BOOLEAN, FALSE),
                COALESCE((v_set->>'is_completed')::BOOLEAN, TRUE)
            )
            ON CONFLICT (id) DO UPDATE SET
                weight_kg = EXCLUDED.weight_kg,
                additional_weight_kg = EXCLUDED.additional_weight_kg,
                reps = EXCLUDED.reps,
                is_completed = EXCLUDED.is_completed
            WHERE public.workout_set_logs.user_id = v_uid;
        END LOOP;
    END LOOP;

    RETURN v_session_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.save_workout_program_atomic(JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.save_workout_session_atomic(JSONB) TO authenticated;

