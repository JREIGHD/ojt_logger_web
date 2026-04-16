import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // Replace these with your actual keys from Supabase Dashboard -> Settings -> API
  static const String supabaseUrl = 'https://pdniaghlpkmkmovcfybx.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBkbmlhZ2hscGtta21vdmNmeWJ4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQ3MDI5NjIsImV4cCI6MjA5MDI3ODk2Mn0.lNY8nxlUaoObkcNpZt1i63MDuJH_PlzJ6Wq5spZoZJQ';

  static Future<void> initialize() async {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }

  static SupabaseClient get client => Supabase.instance.client;

  /// Fetches the user profile or creates it if it doesn't exist.
  static Future<Map<String, dynamic>?> fetchOrCreateProfile(User user, {bool createIfMissing = false}) async {
    try {
      final response = await client
          .from('profiles')
          .select('id, email, role')
          .eq('id', user.id)
          .maybeSingle();

      if (response != null) {
        return response;
      }

      if (createIfMissing) {
        final newProfile = {
          'id': user.id,
          'email': user.email,
          'role': 'user', // Default role for new signups
        };
        await client.from('profiles').insert(newProfile);
        return newProfile;
      }
    } catch (e) {
      print("Profile Error: $e");
    }
    return null;
  }

  /// Returns 'admin' or 'user' based on the profiles table.
  static Future<String> getUserRole(User user, {bool createIfMissing = false}) async {
    final profile = await fetchOrCreateProfile(user, createIfMissing: createIfMissing);
    if (profile == null) return 'user';
    final role = profile['role']?.toString().trim().toLowerCase();
    return (role == 'admin') ? 'admin' : 'user';
  }

  /// Constructs the full Supabase Storage URL for log proof images
  static String? getLogImageUrl(String? fileName) {
    if (fileName == null || fileName.isEmpty) return null;

    // Ensure there are no double slashes in the middle
    const projectId = 'pdniaghlpkmkmovcfybx';
    const bucket = 'ojt-images';
    const folder = 'log_proofs';

    return 'https://$projectId.supabase.co/storage/v1/object/public/$bucket/$folder/$fileName';
  }
}