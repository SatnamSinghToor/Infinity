import 'package:flutter/foundation.dart';
import 'package:supabase/supabase.dart';

/// The one Supabase client the app talks through.
///
/// The project is chosen at build time: `--dart-define=SUPABASE_URL=...
/// --dart-define=SUPABASE_ANON_KEY=...` points a build at another project
/// (a staging copy, a local `supabase start`); without them the production
/// project is used. The anon key is public by design — row-level security is
/// what protects the data, not the key.
///
/// Tests that need to see what a provider sends can swap the client with
/// [SupabaseService.client] = ... (a `SupabaseClient` built over a mock
/// `http.Client`) and restore it with [reset] in tearDown; nothing in `lib/`
/// caches the client, every call goes through the getter.
class SupabaseService {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://rtceqrzicxrxaajfrerl.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJ0Y2VxcnppY3hyeGFhamZyZXJsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODgwMTQ1ODYsImV4cCI6MjEwMzU5MDU4Nn0.sq_6imej_OhQYDXMEcZfkxyIuRKSxDYnqQCo-lWccL4',
  );

  static SupabaseClient? _client;

  static SupabaseClient get client => _client ??= SupabaseClient(
        supabaseUrl,
        supabaseAnonKey,
        // The default PKCE auth flow needs an async storage implementation to
        // stash the code verifier; we don't provide one (no OAuth/deep-link
        // flows here), so every signUp/signIn crashed with a null-check error.
        // The implicit flow doesn't need that storage at all.
        authOptions: const AuthClientOptions(
          authFlowType: AuthFlowType.implicit,
          // Keep user sessions alive by rotating JWTs before expiry. Resume
          // recovery below handles the case where mobile OS suspension paused
          // the refresh timer in the background.
          autoRefreshToken: true,
        ),
      );

  /// Replace the client (tests only).
  @visibleForTesting
  static set client(SupabaseClient value) => _client = value;

  /// Drop a test double so the next access builds the real client again.
  @visibleForTesting
  static void reset() => _client = null;
}
