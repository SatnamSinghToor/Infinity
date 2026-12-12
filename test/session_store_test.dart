import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinity/services/session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The refresh token used to sit in SharedPreferences, a plain file that
/// travels with ADB and cloud backups. It now lives in the platform keystore.
/// These pin that the store reads and writes the secure side, migrates a
/// pre-upgrade copy exactly once, and leaves nothing behind in prefs.
class _FakeSecureStorage implements FlutterSecureStorage {
  final Map<String, String> values = {};
  bool failWrites = false;

  // Only read/write/delete are exercised; everything else is unsupported.
  // Going through noSuchMethod keeps this independent of the exact optional
  // parameter list of the plugin's methods.
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final key = invocation.namedArguments[#key] as String?;
    if (invocation.memberName == #read) {
      return Future<String?>.value(values[key]);
    }
    if (invocation.memberName == #write) {
      if (failWrites) {
        return Future<void>.error(StateError('keystore unavailable'));
      }
      final value = invocation.namedArguments[#value] as String?;
      if (value == null) {
        values.remove(key);
      } else {
        values[key!] = value;
      }
      return Future<void>.value();
    }
    if (invocation.memberName == #delete) {
      values.remove(key);
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSecureStorage secure;
  late SessionStore store;

  setUp(() {
    secure = _FakeSecureStorage();
    SharedPreferences.setMockInitialValues({});
    store = SessionStore(secure: secure);
  });

  test('reads null when nothing is stored anywhere', () async {
    expect(await store.read(), isNull);
  });

  test('round-trips through secure storage and never touches prefs', () async {
    await store.write('{"access_token":"a","refresh_token":"r"}');
    expect(await store.read(), '{"access_token":"a","refresh_token":"r"}');
    expect(secure.values, containsPair(SessionStore.key, contains('"r"')));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SessionStore.key), isFalse);
  });

  test('moves a pre-upgrade session out of prefs on first read', () async {
    SharedPreferences.setMockInitialValues({SessionStore.key: 'legacy'});
    store = SessionStore(secure: secure);

    expect(await store.read(), 'legacy');
    expect(secure.values[SessionStore.key], 'legacy');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SessionStore.key), isFalse);

    // A second read comes from the keystore, not a resurrected copy.
    expect(await store.read(), 'legacy');
  });

  test('a failed keystore write keeps the legacy copy and retries later', () async {
    SharedPreferences.setMockInitialValues({SessionStore.key: 'legacy'});
    secure.failWrites = true;
    store = SessionStore(secure: secure);

    // The session is still usable, and the only surviving copy is NOT deleted.
    expect(await store.read(), 'legacy');
    expect(await store.write('fresh'), isFalse);
    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(SessionStore.key), 'legacy');
    expect(secure.values, isEmpty);

    // Next launch (or retry) with a working keystore finishes the migration.
    secure.failWrites = false;
    expect(await store.read(), 'legacy');
    expect(secure.values[SessionStore.key], 'legacy');
    prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SessionStore.key), isFalse);
  });

  test('clear removes both copies', () async {
    SharedPreferences.setMockInitialValues({SessionStore.key: 'legacy'});
    store = SessionStore(secure: secure);
    await store.write('fresh');

    await store.clear();

    expect(secure.values, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SessionStore.key), isFalse);
    expect(await store.read(), isNull);
  });
}
