import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../app/app_edition.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../utils/tokens.dart';
import '../widgets/pressable.dart';

/// What a signed-in person sees when this app has no home for their role: a
/// shopper who installed the Rider app, say. It names the mismatch and
/// offers the one way out, because a blank screen or a spinner would have
/// them reinstalling and calling support.
class WrongEditionScreen extends StatelessWidget {
  const WrongEditionScreen({super.key, required this.role});

  final UserRole role;

  String _roleName(AppLocalizations l10n, UserRole role) {
    switch (role) {
      case UserRole.customer:
        return l10n.editionRoleCustomer;
      case UserRole.seller:
        return l10n.editionRoleSeller;
      case UserRole.delivery:
        return l10n.editionRoleDelivery;
      case UserRole.admin:
        return l10n.editionRoleAdmin;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final edition = AppEdition.current;
    final rider = l10n.editionRiderApp;
    final full = l10n.editionFullApp;
    final appName = edition.isRider ? rider : full;
    final otherApp = edition.isRider ? full : rider;
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Iconsax.mobile,
                  size: 56,
                  color: AppConstants.primaryColor,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.editionWrongTitle(appName),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.editionWrongBody(_roleName(l10n, role), otherApp),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppConstants.textSecondaryColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Pressable(
                  child: FilledButton.icon(
                    onPressed: () => context.read<AuthProvider>().signOut(),
                    icon: const Icon(Iconsax.logout, size: 18),
                    label: Text(
                      l10n.editionSignOut,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
