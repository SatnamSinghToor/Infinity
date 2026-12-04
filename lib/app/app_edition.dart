import 'package:flutter/widgets.dart';

import '../providers/auth_provider.dart';

/// A root screen for one role, built when that role signs in.
typedef HomeBuilder = Widget Function();

/// Which app this binary is.
///
/// Infinity ships as more than one app from one codebase: the full
/// marketplace (customers, sellers, riders and admins in one install) and
/// the Rider app, which a delivery partner installs on a phone that has no
/// room for a 150 MB store. The difference is decided here, once, at
/// start-up, by the entrypoint (`lib/main.dart` or `lib/main_rider.dart`)
/// — not by a `--dart-define` string that every screen has to remember to
/// check.
///
/// The homes are *builders* rather than widgets on purpose: `RootRouter`
/// reaches a role's screen only through the map, so the Rider entrypoint,
/// which never puts the store in its map, never links the store's code.
/// That is what makes the rider build smaller rather than merely different.
class AppEdition {
  AppEdition({
    required this.name,
    required Map<UserRole, HomeBuilder> homes,
    this.onboarding = true,
    this.guestBrowsing = true,
  }) : _homes = Map.unmodifiable(homes);

  /// A short name for logs and the About screen: `full` or `rider`.
  final String name;

  final Map<UserRole, HomeBuilder> _homes;

  /// Whether the first-run walkthrough is shown. It sells the store to a
  /// shopper; a rider has already been hired.
  final bool onboarding;

  /// Whether "Skip" on the login screen enters the store as a guest. There is
  /// no store to browse in the Rider app.
  final bool guestBrowsing;

  /// The home screen for [role], or null when this app has none for it — a
  /// customer who signs in to the Rider app, for instance.
  HomeBuilder? homeFor(UserRole role) => _homes[role];

  /// Whether [role] has a home in this app.
  bool serves(UserRole role) => _homes.containsKey(role);

  /// The roles this app serves, for the message that names them.
  Iterable<UserRole> get roles => _homes.keys;

  /// The edition this process is running. Each entrypoint sets it before
  /// `runApp`; `MyApp` sets the full edition too, so a widget test that
  /// pumps `MyApp` without `main()` gets the whole store.
  static AppEdition current = _unset;

  /// Before any entrypoint has spoken: serves nobody, so a forgotten
  /// assignment shows the "wrong app" screen instead of a crash.
  static final AppEdition _unset = AppEdition(
    name: 'unset',
    homes: const <UserRole, HomeBuilder>{},
    onboarding: false,
    guestBrowsing: false,
  );

  /// Whether this is the Rider app.
  bool get isRider => name == 'rider';
}
