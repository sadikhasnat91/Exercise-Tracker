import 'package:flutter_dotenv/flutter_dotenv.dart';

class SupabaseConfig {
  static String get supabaseUrl {
    const fromEnv = String.fromEnvironment('SUPABASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    return dotenv.env['SUPABASE_URL']?.trim() ?? '';
  }

  static String get supabaseAnonKey {
    const fromEnv = String.fromEnvironment('SUPABASE_ANON_KEY');
    if (fromEnv.isNotEmpty) return fromEnv;
    return dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
  }

  static String get aiEdgeFunctionUrl {
    const fromEnv = String.fromEnvironment('AI_EDGE_FUNCTION_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    return dotenv.env['AI_EDGE_FUNCTION_URL']?.trim() ?? '';
  }

  static String get aiApiKey {
    const fromEnv = String.fromEnvironment('AI_API_KEY');
    if (fromEnv.isNotEmpty) return fromEnv;
    return dotenv.env['AI_API_KEY']?.trim() ?? '';
  }

  static String get aiModel {
    const fromEnv = String.fromEnvironment('AI_MODEL');
    if (fromEnv.isNotEmpty) return fromEnv;
    final configured = dotenv.env['AI_MODEL']?.trim() ?? '';
    return configured.isNotEmpty ? configured : 'gemini-3.5-flash-lite';
  }

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      supabaseUrl != 'your_supabase_project_url' &&
      supabaseAnonKey != 'your_supabase_publishable_or_anon_key' &&
      !supabaseUrl.contains('placeholder');
}
