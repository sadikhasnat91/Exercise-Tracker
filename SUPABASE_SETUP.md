# SUPABASE SETUP & CONFIGURATION GUIDE

This document provides step-by-step instructions to configure **Supabase PostgreSQL**, **Storage**, and **AI Endpoints** for **Fit Log AI**.

---

## 1. Database Schema & RLS Setup

1. Open your **Supabase Dashboard**: [https://app.supabase.com](https://app.supabase.com)
2. Select your project and navigate to the **SQL Editor** tab on the left sidebar.
3. Open the file located in this repository:
   ```
   supabase/schema.sql
   ```
4. Copy the entire contents of `supabase/schema.sql` and paste it into the Supabase SQL editor.
5. Click **Run**. This will create:
   - Tables: `profiles`, `fitness_goals`, `exercises`, `workout_routines`, `routine_days`, `routine_day_exercises`, `workout_sessions`, `workout_session_exercises`, `workout_sets`, `body_weight_logs`, `body_progress_photos`, `nutrition_logs`, `food_entries`, `gym_reminders`, `ai_chat_sessions`, `ai_chat_messages`, `ai_analysis_history`
   - Row Level Security (RLS) policies ensuring users only have access to their own private data
   - User creation trigger (`handle_new_user()`)
   - Default exercise library seed data

---

## 2. Supabase Storage Setup (Body Progress Photos)

1. In your Supabase Dashboard, go to **Storage**.
2. Click **New Bucket**.
3. Name the bucket:
   ```
   body-photos
   ```
4. Toggle **Public Bucket** to `ON` (or leave private if accessing strictly via signed URLs).
5. Under **Policies**, ensure users have permission to upload and read their own photos:
   ```sql
   CREATE POLICY "Allow individual uploads" 
   ON storage.objects FOR INSERT 
   WITH CHECK (bucket_id = 'body-photos' AND auth.uid() = (storage.foldername(name))[1]::uuid);

   CREATE POLICY "Allow individual read" 
   ON storage.objects FOR SELECT 
   USING (bucket_id = 'body-photos' AND auth.uid() = (storage.foldername(name))[1]::uuid);
   ```

---

## 3. Configuring App Credentials

You can supply your Supabase project credentials in either of two ways:

### Option A: Via `--dart-define` (Recommended for CI/CD & Production)
Run or build the app with:
```bash
flutter run --dart-define=SUPABASE_URL=https://your-project.supabase.co \
            --dart-define=SUPABASE_ANON_KEY=your-anon-key \
            --dart-define=AI_EDGE_FUNCTION_URL=https://your-project.supabase.co/functions/v1/fitness-ai
```

### Option B: Directly in `lib/core/config/supabase_config.dart`
Edit `lib/core/config/supabase_config.dart` with your project URL and anonymous API key:
```dart
static const String supabaseUrl = 'https://your-project.supabase.co';
static const String supabaseAnonKey = 'your-anon-key';
```

> **Note on Offline Resilience:** If Supabase credentials are not yet entered, the app automatically runs in a local offline mode using device storage (`SharedPreferences`). It will seamlessly switch to cloud persistence once your credentials are provided!

---

## 4. Features Verification Checklist

| Module | Feature | Status |
|---|---|---|
| **Auth & Profile** | Email/Password Registration & Login | Verified |
| **Profile** | Goals (Muscle Gain, Fat Loss, Recomp), Physical Metrics | Verified |
| **Workouts** | Routines & Splits (Push/Pull/Legs, Upper/Lower, Full Body, Custom) | Verified |
| **Tracker** | Live Workout Session with Sets, Reps, Weight, Modalities, Rest Timer | Verified |
| **History** | Historical Workout Sessions & Volume | Verified |
| **Nutrition** | Daily Calories & Macros (Protein, Carbs, Fat) by Meal Category | Verified |
| **AI Assistant** | Context-Aware Chatbot with User History & Goals | Verified |
| **AI Food Analysis** | Macro Estimation & Goal Fit Analysis with 1-Click Save | Verified |
| **AI Body Analysis** | Respectful Physique Photo Evaluation & Timeline | Verified |
| **Progress** | Weight Progression Line Chart (`fl_chart`) & Consistency | Verified |
| **Reminders** | Local Notification Scheduling with Exact Weekdays & Time | Verified |

