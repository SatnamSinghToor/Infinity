/// Author: Satnam Singh Toor
/// File: Seller More Screen - Seller profile, business, performance, help and logout.
/// Created: 03 Dec 2026, 10:15 AM IST

import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/partner_profile.dart';
import '../auth/login_screen.dart';
import '../help_screens.dart';
import '../kyc_documents_screen.dart';
import 'business_details_screen.dart';
import 'my_boost_requests_screen.dart';
import 'seller_earnings_screen.dart';
import 'seller_insights_screen.dart';
import 'seller_promotions_screen.dart';
import 'seller_returns_screen.dart';
import 'seller_reviews_screen.dart';
import 'store_profile_screen.dart';

class SellerMoreScreen extends StatelessWidget {
  const SellerMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: GradientAppBar(
        title: Text(
          l10n.sellerMoreTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          PartnerProfileHeader(auth: auth),
          const SizedBox(height: 20),
          _BusinessGroup(l10n: l10n),
          _PerformanceGroup(l10n: l10n),
          _HelpGroup(l10n: l10n),
          _AccountGroup(l10n: l10n),
        ],
      ),
    );
  }
}

class _BusinessGroup extends StatelessWidget {
  const _BusinessGroup({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return PartnerGroup(
      title: l10n.sellerMoreSectionBusiness,
      rows: [
        PartnerRow(
          icon: Iconsax.chart_success,
          title: l10n.sellerMoreInsights,
          subtitle: l10n.sellerMoreInsightsSub,
          onTap: () => _open(context, const SellerInsightsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.discount_shape,
          title: l10n.sellerMorePromotions,
          subtitle: l10n.sellerMorePromotionsSub,
          onTap: () => _open(context, const SellerPromotionsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.shop,
          title: l10n.sellerMoreStore,
          subtitle: l10n.sellerMoreStoreSub,
          onTap: () => _open(context, const StoreProfileScreen()),
        ),
        PartnerRow(
          icon: Iconsax.briefcase,
          title: l10n.sellerMoreBusiness,
          subtitle: l10n.sellerMoreBusinessSub,
          onTap: () => _open(context, const BusinessDetailsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.document_text,
          title: l10n.sellerMoreKyc,
          subtitle: l10n.sellerMoreKycSub,
          onTap: () => _open(
            context,
            const KycDocumentsScreen(
              table: 'seller_documents',
              ownerColumn: 'seller_id',
              bucket: 'seller-documents',
            ),
          ),
        ),
      ],
    );
  }
}

class _PerformanceGroup extends StatelessWidget {
  const _PerformanceGroup({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return PartnerGroup(
      title: l10n.sellerMoreSectionPerformance,
      rows: [
        PartnerRow(
          icon: Iconsax.wallet_3,
          title: l10n.sellerMoreEarnings,
          subtitle: l10n.sellerMoreEarningsSub,
          onTap: () => _open(context, const SellerEarningsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.rotate_left,
          title: l10n.sellerMoreReturns,
          subtitle: l10n.sellerMoreReturnsSub,
          onTap: () => _open(context, const SellerReturnsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.star,
          title: l10n.sellerMoreReviews,
          subtitle: l10n.sellerMoreReviewsSub,
          onTap: () => _open(context, const SellerReviewsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.chart_2,
          title: l10n.sellerMoreBoosts,
          subtitle: l10n.sellerMoreBoostsSub,
          onTap: () => _open(context, const MyBoostRequestsScreen()),
        ),
      ],
    );
  }
}

class _HelpGroup extends StatelessWidget {
  const _HelpGroup({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return PartnerGroup(
      title: l10n.profileSectionHelp,
      rows: [
        PartnerRow(
          icon: Iconsax.message_question,
          title: l10n.profileContactUs,
          onTap: () => _open(context, const ContactUsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.info_circle,
          title: l10n.profileFaq,
          onTap: () => _open(context, const FaqScreen()),
        ),
        PartnerRow(
          icon: Iconsax.shield_tick,
          title: l10n.profilePolicies,
          onTap: () => _open(context, const PoliciesScreen()),
        ),
        PartnerRow(
          icon: Iconsax.document,
          title: l10n.profileTerms,
          onTap: () => _open(context, const TermsScreen()),
        ),
        PartnerRow(
          icon: Iconsax.mobile,
          title: l10n.profileAbout,
          onTap: () => _open(context, const AboutScreen()),
        ),
      ],
    );
  }
}

class _AccountGroup extends StatelessWidget {
  const _AccountGroup({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return PartnerGroup(
      rows: [
        PartnerRow(
          icon: Iconsax.logout,
          title: l10n.sellerMoreLogout,
          danger: true,
          onTap: () => _handleLogout(context),
        ),
      ],
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.sellerMoreLogoutConfirmTitle),
        content: Text(l10n.sellerMoreLogoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.sellerMoreLogout, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<AuthProvider>().signOut();
      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.sellerMoreLogoutFailed,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
  }
}

void _open(BuildContext context, Widget screen) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => screen),
  );
}
