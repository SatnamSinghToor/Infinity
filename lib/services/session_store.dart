import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the Supabase session (access + refresh token) lives between
/// launches.
///
/// The plain `supabase` Dart client keeps its session in memory only, so the
/// app mirrors it to disk itself. It used to go into SharedPreferences, which
/// on Android is a world-readable-to-root XML file and was carried into ADB
/// and cloud backups: anyone with the file had a refresh token that mints
/// access tokens forever. It now goes into the platform keystore
/// (Android EncryptedSharedPreferences / iOS Keychain) via
/// flutter_secure_storage.
///
/// The first read after upgrading migrates a session left in SharedPreferences
/// so nobody is signed out by the change, then deletes the old copy.
class SessionStore {
  SessionStore({
    FlutterSecureStorage? secure,
    Future<SharedPreferences> Function()? prefs,
  })  : _secure = secure ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            ),
        _prefs = prefs ?? SharedPreferences.getInstance;

  static const key = 'supabase_session';

  final FlutterSecureStorage _secure;
  final Future<SharedPreferences> Function() _prefs;

  Future<void> write(String json) async {
    try {
      await _secure.write(key: key, value: json);
    } catch (e) {
      debugPrint('Saving session failed: $e');
    }
  }

  Future<void> clear() async {
    try {
      await _secure.delete(key: key);
    } catch (e) {
      debugPrint('Clearing session failed: $e');
    }
    await _removeLegacy();
  }

  /// The stored session JSON, or null when signed out. Returns the
  /// pre-upgrade SharedPreferences copy once, moving it into secure storage.
  Future<String?> read() async {
    String? stored;
    try {
      stored = await _secure.read(key: key);
    } catch (e) {
      debugPrint('Reading session failed: $e');
    }
    if (stored != null) return stored;

    final legacy = await _readLegacy();
    if (legacy == null) return null;
    await write(legacy);
    await _removeLegacy();
    return legacy;
  }

  Future<String?> _readLegacy() async {
    try {
      return (await _prefs()).getString(key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _removeLegacy() async {
    try {
      final prefs = await _prefs();
      if (prefs.containsKey(key)) await prefs.remove(key);
    } catch (_) {
      // Best-effort: a leftover legacy copy is removed on the next read.
    }
  }
}
