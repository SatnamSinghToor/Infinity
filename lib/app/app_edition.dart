import 'package:flutter/widgets.dart';

import '../providers/auth_provider.dart';

typedef HomeBuilder = Widget Function();

class AppEdition {
  AppEdition({
    required this.name,
    required Map<UserRole, HomeBuilder> homes,
    this.onboarding = true,
    this.guestBrowsing = true,
  }) : _homes = Map.unmodifiable(homes);

  final String name;

  final Map<UserRole, HomeBuilder> _homes;

  final bool onboarding;

  final bool guestBrowsing;

  HomeBuilder? homeFor(UserRole role) => _homes[role];

  bool serves(UserRole role) => _homes.containsKey(role);

  Iterable<UserRole> get roles => _homes.keys;

  static AppEdition current = _unset;

  static final AppEdition _unset = AppEdition(
    name: 'unset',
    homes: const <UserRole, HomeBuilder>{},
    onboarding: false,
    guestBrowsing: false,
  );

  bool get isRider => name == 'rider';
}
