import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:infinity/app/app_edition.dart';
import 'package:infinity/providers/auth_provider.dart';

/// Infinity is two Android apps from one tree: the store (`customer`) and
/// Infinity Rider (`rider`, from `lib/main_rider.dart`). The split is held
/// together by a few agreements - the role map in [AppEdition], the Gradle
/// flavours, the entrypoints the workflows build - and a slip in any one of
/// them ships a rider app with the whole store in it, or a store that will
/// not build. These tests are those agreements, written down.
void main() {
  String read(String path) => File(path).readAsStringSync();

  group('the edition decides who has a home', () {
    test('a role outside the map has no home and is said so', () {
      final rider = AppEdition(
        name: 'rider',
        homes: {UserRole.delivery: () => const SizedBox()},
        onboarding: false,
        guestBrowsing: false,
      );
      expect(rider.isRider, isTrue);
      expect(rider.serves(UserRole.delivery), isTrue);
      expect(rider.serves(UserRole.customer), isFalse);
      expect(rider.homeFor(UserRole.customer), isNull);
      expect(rider.homeFor(UserRole.delivery), isNotNull);
      expect(rider.roles, [UserRole.delivery]);
    });

    test('before an entrypoint speaks, nobody is served — no crash', () {
      // A forgotten assignment shows the wrong-app screen, not a null home.
      final fresh = AppEdition.current;
      expect(fresh.name, 'unset');
      expect(fresh.serves(UserRole.customer), isFalse);
      expect(fresh.onboarding, isFalse);
      expect(fresh.guestBrowsing, isFalse);
    });
  });

  group('the Rider entrypoint carries no store', () {
    // Doc comments describe what is left out ("No festival art..."); check
    // the code, not the prose explaining the exclusion.
    String withoutDocComments(String source) => source.replaceAll(
          RegExp(r'^\s*///.*$', multiLine: true),
          '',
        );
    final rider = withoutDocComments(read('lib/main_rider.dart'));
    final router = withoutDocComments(read('lib/screens/root_router.dart'));

    test('main_rider maps delivery only and skips the walkthrough', () {
      expect(rider, contains("name: 'rider'"));
      expect(rider, contains('UserRole.delivery: () => const'));
      expect(rider, isNot(contains('UserRole.customer')));
      expect(rider, isNot(contains('UserRole.seller')));
      expect(rider, isNot(contains('UserRole.admin')));
      expect(rider, contains('onboarding: false'));
      expect(rider, contains('guestBrowsing: false'));
      // Only sign-in and the inbox: no cart to leak the last person's data.
      expect(rider, contains('AuthProvider()'));
      expect(rider, contains('NotificationProvider()'));
      for (final gone in const [
        'CartProvider',
        'ProductProvider',
        'WishlistProvider',
        'WalletProvider',
        'OrderProvider',
        'EditModeProvider',
        'DeliveryEtaProvider',
        'main_shell.dart',
        'diwali',
        'festival',
        'onboarding_screen',
        'NightSky',
        'DeepLinkService',
      ]) {
        expect(rider, isNot(contains(gone)), reason: '$gone is store-only');
      }
    });

    test('the router reaches a home only through the edition', () {
      expect(router, contains('AppEdition.current'));
      expect(router, contains('edition.homeFor(auth.role)'));
      expect(router, contains('WrongEditionScreen(role: auth.role)'));
      for (final gone in const [
        'main_shell.dart',
        'seller_dashboard_screen.dart',
        'delivery_dashboard_screen.dart',
        'admin_dashboard_screen.dart',
      ]) {
        expect(router, isNot(contains(gone)), reason: '$gone imported here');
      }
      // The customer-side state is optional, because the Rider app has none.
      expect(router, contains('context.read<CartProvider?>()?.resetLocal()'));
      expect(router, contains('read<WalletProvider?>()?.loadTransactions()'));
    });

    test('the full app maps every role', () {
      final main = read('lib/main.dart');
      for (final role in UserRole.values) {
        expect(main, contains('UserRole.${role.name}: () => const'));
      }
      expect(main, contains('AppEdition.current = fullEdition()'));
    });

    test('a resume does not go looking for a cart the Rider app never had', () {
      final recovery = read('lib/widgets/app_lifecycle_recovery.dart');
      expect(recovery, contains('context.read<ProductProvider?>()'));
      expect(recovery, contains('context.read<CartProvider?>()'));
      expect(recovery, isNot(contains('context.read<CartProvider>()')));
    });
  });

  group('the Android flavours', () {
    final gradle = read('android/app/build.gradle');

    test('customer and rider, with the rider under its own package', () {
      expect(gradle, contains('flavorDimensions "edition"'));
      expect(gradle, contains('customer {'));
      expect(gradle, contains('rider {'));
      expect(gradle, contains('applicationIdSuffix ".rider"'));
      expect(gradle, contains('"app_name", "Infinity Rider"'));
      expect(
        read('android/app/src/main/AndroidManifest.xml'),
        contains('android:label="@string/app_name"'),
      );
    });

    test('the rider package drops the store-only artwork', () {
      for (final folder in const ['diwali', 'onboarding', 'festival']) {
        expect(gradle, contains("'$folder'"));
      }
      expect(gradle, contains("variant.flavorName != 'rider'"));
      // What every screen uses stays.
      expect(gradle, isNot(contains("'fonts'")));
      expect(gradle, isNot(contains("'logo'")));
      expect(gradle, isNot(contains("'sounds'")));
    });

    test('a rider build without a Firebase client still builds', () {
      expect(gradle, contains("googleServicesKnows('com.infinitystore.app.rider"));
    });

    test('every Android build in CI names its flavour and entrypoint', () {
      final ci = read('.github/workflows/flutter-ci.yml');
      final release = read('.github/workflows/release.yml');
      for (final text in [ci, release]) {
        final builds =
            RegExp(r'flutter build (apk|appbundle)[^\n]*(\\\n[^\n]*)*')
                .allMatches(text)
                .map((m) => m.group(0)!);
        expect(builds, isNotEmpty);
        for (final build in builds) {
          expect(build, contains('--flavor'), reason: build);
          if (build.contains('--flavor rider')) {
            expect(build, contains('-t lib/main_rider.dart'), reason: build);
          }
        }
      }
      expect(ci, contains('--split-per-abi'));
      expect(release, contains('infinity-rider-\$v-android-\$abi.apk'));
    });
  });
}
