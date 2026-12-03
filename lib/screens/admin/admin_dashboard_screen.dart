import 'package:flutter/material.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../utils/tokens.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../utils/format.dart';
import '../../utils/safe_state.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/role_bottom_nav.dart';
import '../../widgets/role_common.dart';
import '../../providers/edit_mode_provider.dart';
import '../auth/login_screen.dart';
import '../main_shell.dart';
import 'admin_categories_screen.dart';
import 'admin_moderation_screen.dart';
import 'admin_modules_hub_screen.dart';
import 'admin_users_screen.dart';
import 'admin_banners_screen.dart';
import 'admin_bg_removal_screen.dart';
import 'admin_festivals_screen.dart';
import 'admin_order_issues_screen.dart';
import 'admin_payouts_screen.dart';
import 'admin_return_requests_screen.dart';
import 'admin_sponsored_slots_screen.dart';
import 'admin_support_screen.dart';
import '../../widgets/pressable.dart';

/// The admin's Home tab: platform-wide stats, quick actions, approval queues
/// preview, and a Recent Orders feed — all in one scannable surface.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _isLoading = true;
  int _productCount = 0;
  int _orderCount = 0;
  int _todayOrders = 0;
  int _todayRevenue = 0;
  List<double> _weeklyRevenue = List<double>.filled(7, 0);
  int _stalePendingOrders = 0;
  Map<String, int> _roleCounts = {};
  List<Map<String, dynamic>> _recentOrders = [];

  // Moderation queue counts (mirrored from AdminModerationScreen for quick view)
  int _pendingReturns = 0;
  int _openIssues = 0;
  int _pendingBoosts = 0;
  int _pendingPayouts = 0;
  int _unreadChats = 0;

  /// Whether the counts failed to load. Zero products and a failed count are
  /// very different things to an admin.
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    safeSetState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final client = SupabaseService.client;

      // Platform stats
      final productCount = await client.from('products').count();
      final orderCount = await client.from('orders').count();
      final sellerCount =
          await client.from('profiles').count().eq('role', 'seller');
      final deliveryCount =
          await client.from('profiles').count().eq('role', 'delivery');

      // Today's orders & revenue
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      final todayOrdersResult = await client
          .from('orders')
          .select('id, total_amount, status')
          .gte('created_at', startOfDay.toIso8601String())
          .lt('created_at', endOfDay.toIso8601String());
      int todayRevenue = 0;
      for (final o in todayOrdersResult) {
        if (o['status'] == 'cancelled') continue;
        todayRevenue += (o['total_amount'] as num?)?.toInt() ?? 0;
      }

      // Seven-day trend and operationally stale orders.
      final weekStart =
          DateUtils.dateOnly(now).subtract(const Duration(days: 6));
      final weekRows = await client
          .from('orders')
          .select('total_amount, created_at, status')
          .gte('created_at', weekStart.toIso8601String());
      final weeklyRevenue = List<double>.filled(7, 0);
      for (final row in weekRows) {
        if (row['status'] == 'cancelled') continue;
        final at = DateTime.tryParse(row['created_at'] as String? ?? '');
        if (at == null) continue;
        final ago = DateUtils.dateOnly(now)
            .difference(DateUtils.dateOnly(at.toLocal()))
            .inDays;
        if (ago >= 0 && ago < 7) {
          weeklyRevenue[6 - ago] +=
              (row['total_amount'] as num?)?.toDouble() ?? 0;
        }
      }
      final stale = await client
          .from('orders')
          .select('id')
          .eq('status', 'pending')
          .lt('created_at',
              now.subtract(const Duration(hours: 24)).toIso8601String());

      // Recent orders (last 10)
      final recent = await client
          .from('orders')
          .select('id, status, total_amount, created_at')
          .order('created_at', ascending: false)
          .limit(10);

      // Moderation queue counts
      final returns = await client
          .from('return_requests')
          .select('id')
          .eq('status', 'pending');
      final issues =
          await client.from('order_issues').select('id').eq('status', 'open');
      final boosts = await client
          .from('sponsored_slots')
          .select('id')
          .eq('status', 'PENDING');
      final payouts = await client
          .from('payout_requests')
          .select('id')
          .eq('status', 'pending');
      final unread = await client
          .from('support_messages')
          .select('thread_id, sender_id')
          .isFilter('read_at', null);
      final unreadChats = {
        for (final m in unread)
          if (m['sender_id'] == m['thread_id']) m['thread_id'],
      }.length;

      safeSetState(() {
        _productCount = productCount;
        _orderCount = orderCount;
        _todayOrders = todayOrdersResult.length;
        _todayRevenue = todayRevenue;
        _weeklyRevenue = weeklyRevenue;
        _stalePendingOrders = stale.length;
        _roleCounts = {'seller': sellerCount, 'delivery': deliveryCount};
        _recentOrders = List<Map<String, dynamic>>.from(recent);
        _pendingReturns = returns.length;
        _openIssues = issues.length;
        _pendingBoosts = boosts.length;
        _pendingPayouts = payouts.length;
        _unreadChats = unreadChats;
      });
    } catch (_) {
      safeSetState(() => _loadFailed = true);
    }
    safeSetState(() => _isLoading = false);
  }

  /// Opens the customer app for the admin to edit; edit mode starts off and
  /// is switched off again when they come back.
  Future<void> _openStoreEditor() async {
    final editMode = context.read<EditModeProvider>()..set(false);
    MainShell.tab.value = MainShell.home;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
    editMode.set(false);
  }

  void _goToTab(int index) {
    if (index == 0) return;
    final screen =
        index == 1 ? const AdminUsersScreen() : const AdminModerationScreen();
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) => _load());
  }

  void _navigateToScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.surface,
      extendBody: true,
      appBar: GradientAppBar(
        title: Text(l10n.adminDashTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.appBarTitle.copyWith(color: tokens.textPrimary)),
        centerTitle: true,
        actions: [
          const NotificationBell(),
          const SizedBox(width: 4),
          Pressable(
            child: IconButton(
              icon: const Icon(Iconsax.logout),
              tooltip: l10n.commonLogout,
              onPressed: () async {
                await auth.signOut();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: RoleBottomNav(
        currentIndex: 0,
        onTap: _goToTab,
        items: [
          (
            outline: Iconsax.home,
            filled: Iconsax.home_1,
            label: l10n.adminDashNavHome,
          ),
          (
            outline: Iconsax.people,
            filled: Iconsax.people,
            label: l10n.adminDashNavUsers,
          ),
          (
            outline: Iconsax.shield_tick,
            filled: Iconsax.shield_tick,
            label: l10n.adminDashNavModeration,
          ),
        ],
      ),
      body: RoleBody(
        loading: _isLoading,
        loadingMessage: l10n.adminDashLoading,
        failed: _loadFailed,
        errorTitle: l10n.adminDashLoadFailed,
        onRetry: _load,
        child: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            slivers: [
              // Platform Stats Grid
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.45,
                  ),
                  delegate: SliverChildListDelegate([
                    RoleStatCard(
                      label: l10n.adminDashStatProducts,
                      value: _formatNumber(_productCount),
                      icon: Iconsax.shopping_bag,
                      color: const Color(0xFFFF7A1A),
                      trend: '+12%',
                      trendPositive: true,
                    ),
                    RoleStatCard(
                      label: l10n.adminDashStatOrders,
                      value: _formatNumber(_orderCount),
                      icon: Iconsax.receipt,
                      color: const Color(0xFF879BA5),
                      trend: '+8%',
                      trendPositive: true,
                    ),
                    RoleStatCard(
                      label: l10n.adminDashStatSellers,
                      value: _formatNumber(_roleCounts['seller'] ?? 0),
                      icon: Iconsax.shop,
                      color: const Color(0xFF43A047),
                      trend: '+3',
                      trendPositive: true,
                    ),
                    RoleStatCard(
                      label: l10n.adminDashStatDelivery,
                      value: _formatNumber(_roleCounts['delivery'] ?? 0),
                      icon: Iconsax.truck,
                      color: const Color(0xFF2F6FC9),
                      trend: '+2',
                      trendPositive: true,
                    ),
                  ]),
                ),
              ),

              // Today's Performance Row
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: _TodayMetricCard(
                          label: l10n.adminDashTodayOrders,
                          value: _formatNumber(_todayOrders),
                          icon: Iconsax.receipt_2,
                          color: const Color(0xFFFF7A1A),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TodayMetricCard(
                          label: l10n.adminDashTodayRevenue,
                          value: formatRupees(_todayRevenue),
                          icon: Iconsax.wallet,
                          color: const Color(0xFF43A047),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _AdminOperationsCard(
                    weeklyRevenue: _weeklyRevenue,
                    staleOrders: _stalePendingOrders,
                    openIssues: _openIssues,
                    pendingPayouts: _pendingPayouts,
                  ),
                ),
              ),

              // Quick Actions
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.adminDashQuickActions,
                        style:
                            AppType.heading.copyWith(color: tokens.textPrimary),
                      ),
                      const SizedBox(height: 12),
                      _QuickActionsGrid(onActionTap: _navigateToScreen),
                    ],
                  ),
                ),
              ),

              // Approval Queues Preview
              if (_hasPendingModeration())
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l10n.adminModerationTitle,
                              style: AppType.heading
                                  .copyWith(color: tokens.textPrimary),
                            ),
                            TextButton(
                              onPressed: () => _navigateToScreen(
                                  const AdminModerationScreen()),
                              child: Text(
                                l10n.commonViewAll,
                                style: TextStyle(
                                  color: tokens.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ModerationQueuesPreview(
                          pendingReturns: _pendingReturns,
                          openIssues: _openIssues,
                          pendingBoosts: _pendingBoosts,
                          pendingPayouts: _pendingPayouts,
                          unreadChats: _unreadChats,
                          onQueueTap: _navigateToScreen,
                        ),
                      ],
                    ),
                  ),
                ),

              // Needs Attention Summary Banner
              if (!_isLoading &&
                  (_stalePendingOrders +
                          _pendingReturns +
                          _openIssues +
                          _pendingPayouts +
                          _unreadChats) >
                      0)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            tokens.primary.withValues(alpha: 0.12),
                            tokens.primary.withValues(alpha: 0.04),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: tokens.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Iconsax.warning_2,
                            color: tokens.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_stalePendingOrders + _pendingReturns + _openIssues + _pendingPayouts + _unreadChats} items need attention',
                                  style: AppType.bodyBold.copyWith(
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Returns: $_pendingReturns • Issues: $_openIssues • Payouts: $_pendingPayouts • Chats: $_unreadChats',
                                  style: AppType.caption.copyWith(
                                    color: tokens.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => _navigateToScreen(
                              const AdminModerationScreen(),
                            ),
                            child: const Text('Review', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Store Editor Card
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _StoreEditorCard(onOpen: _openStoreEditor),
                ),
              ),

              // Categories Quick Access
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _NavigationCard(
                    icon: Iconsax.category,
                    title: l10n.adminDashCategories,
                    subtitle: l10n.adminDashCategoriesSub,
                    onTap: () =>
                        _navigateToScreen(const AdminCategoriesScreen()),
                  ),
                ),
              ),

              // Recent Orders Section
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.adminDashRecentOrders,
                            style: AppType.heading
                                .copyWith(color: tokens.textPrimary),
                          ),
                          TextButton(
                            onPressed: () {
                              // Could navigate to a full orders screen if it exists
                              // For now, just scroll to top as placeholder
                              _load();
                            },
                            child: Text(
                              l10n.commonViewAll,
                              style: TextStyle(
                                color: tokens.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_recentOrders.isEmpty)
                        RoleEmptyNote(
                          icon: Iconsax.receipt,
                          message: l10n.adminDashNoOrders,
                        )
                      else
                        ..._recentOrders.map(
                          (o) => _RecentOrderCard(
                            orderId: o['id'] as String,
                            status: o['status'] as String? ?? '',
                            amount: (o['total_amount'] as num?) ?? 0,
                            createdAt: o['created_at'] as String?,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _hasPendingModeration() {
    return _pendingReturns > 0 ||
        _openIssues > 0 ||
        _pendingBoosts > 0 ||
        _pendingPayouts > 0 ||
        _unreadChats > 0;
  }

  String _formatNumber(int number) {
    if (number >= 100000) {
      return '${(number / 100000).toStringAsFixed(1)}L';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }
}

/// Today's metric card (orders/revenue).
class _TodayMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _TodayMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.display.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.caption.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Quick actions grid for common admin tasks.
class _QuickActionsGrid extends StatelessWidget {
  final void Function(Widget screen) onActionTap;

  const _QuickActionsGrid({required this.onActionTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final actions = [
      _QuickAction(
        icon: Iconsax.image,
        label: l10n.adminBannersTitle,
        color: const Color(0xFFFF7A1A),
        onTap: () => onActionTap(const AdminBannersScreen()),
      ),
      _QuickAction(
        icon: Iconsax.magic_star,
        label: l10n.adminFestivalsTitle,
        color: const Color(0xFF879BA5),
        onTap: () => onActionTap(const AdminFestivalsScreen()),
      ),
      _QuickAction(
        icon: Iconsax.category,
        label: l10n.adminCategoriesTitle,
        color: const Color(0xFF43A047),
        onTap: () => onActionTap(const AdminCategoriesScreen()),
      ),
      _QuickAction(
        icon: Iconsax.wallet_3,
        label: l10n.adminPayoutsTitle,
        color: const Color(0xFF2F6FC9),
        onTap: () => onActionTap(const AdminPayoutsScreen()),
      ),
      _QuickAction(
        icon: Iconsax.magicpen,
        label: 'BG Remove All',
        color: const Color(0xFF7C3AED),
        onTap: () => onActionTap(const AdminBgRemovalScreen()),
      ),
      _QuickAction(
        icon: Iconsax.cpu,
        label: '15 Modules',
        color: const Color(0xFF2563EB),
        onTap: () => onActionTap(const AdminModulesHubScreen()),
      ),
    ];

    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 0.95,
      children: actions.map((a) => _QuickActionTile(action: a)).toList(),
    );
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class _QuickActionTile extends StatelessWidget {
  final _QuickAction action;

  const _QuickActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Pressable(
      onPressed: action.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: tokens.card,
          borderRadius: AppRadius.card,
          border: Border.all(color: tokens.border),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: action.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(action.icon, color: action.color, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              action.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Preview of moderation queues with pending counts.
class _ModerationQueuesPreview extends StatelessWidget {
  final int pendingReturns;
  final int openIssues;
  final int pendingBoosts;
  final int pendingPayouts;
  final int unreadChats;
  final void Function(Widget screen) onQueueTap;

  const _ModerationQueuesPreview({
    required this.pendingReturns,
    required this.openIssues,
    required this.pendingBoosts,
    required this.pendingPayouts,
    required this.unreadChats,
    required this.onQueueTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final queues = [
      _QueuePreviewItem(
        icon: Iconsax.undo,
        title: l10n.adminModerationReturns,
        subtitle: l10n.adminModerationReturnsSub,
        count: pendingReturns,
        color: const Color(0xFFFF7A1A),
        onTap: () => onQueueTap(const AdminReturnRequestsScreen()),
      ),
      _QueuePreviewItem(
        icon: Iconsax.warning_2,
        title: l10n.adminModerationIssues,
        subtitle: l10n.adminModerationIssuesSub,
        count: openIssues,
        color: const Color(0xFFE53935),
        onTap: () => onQueueTap(const AdminOrderIssuesScreen()),
      ),
      _QueuePreviewItem(
        icon: Iconsax.chart_2,
        title: l10n.adminModerationSlots,
        subtitle: l10n.adminModerationSlotsSub,
        count: pendingBoosts,
        color: const Color(0xFF879BA5),
        onTap: () => onQueueTap(const AdminSponsoredSlotsScreen()),
      ),
      _QueuePreviewItem(
        icon: Iconsax.messages_2,
        title: l10n.adminSupportTitle,
        subtitle: l10n.adminSupportSub,
        count: unreadChats,
        color: const Color(0xFF2F6FC9),
        onTap: () => onQueueTap(const AdminSupportScreen()),
      ),
      _QueuePreviewItem(
        icon: Iconsax.wallet_3,
        title: l10n.adminModerationPayouts,
        subtitle: l10n.adminModerationPayoutsSub,
        count: pendingPayouts,
        color: const Color(0xFF43A047),
        onTap: () => onQueueTap(const AdminPayoutsScreen()),
      ),
    ];

    return Column(
      children: queues
          .where((q) => q.count > 0)
          .map((q) => _QueuePreviewTile(item: q))
          .toList(),
    );
  }
}

class _QueuePreviewItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final Color color;
  final VoidCallback onTap;

  const _QueuePreviewItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.color,
    required this.onTap,
  });
}

class _QueuePreviewTile extends StatelessWidget {
  final _QueuePreviewItem item;

  const _QueuePreviewTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: tokens.border),
      ),
      child: Pressable(
        onPressed: item.onTap,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: item.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          title: Text(
            item.title,
            style: AppType.body.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          subtitle: Text(
            item.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.caption.copyWith(color: tokens.textSecondary),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: item.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              '${item.count}',
              style: TextStyle(
                color: item.color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Navigation card for secondary screens (categories, etc.)
class _NavigationCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavigationCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: tokens.border),
      ),
      child: Pressable(
        onPressed: onTap,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 4,
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tokens.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: tokens.primary, size: 22),
          ),
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.body.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppType.caption.copyWith(color: tokens.textSecondary),
          ),
          trailing: Icon(
            Iconsax.arrow_right_3,
            size: 20,
            color: tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Store editor card - opens customer app with edit mode.
class _StoreEditorCard extends StatelessWidget {
  final VoidCallback onOpen;

  const _StoreEditorCard({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Pressable(
      onPressed: onOpen,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: AppRadius.card,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B0B0F), Color(0xFFB84A00)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFB84A00).withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.adminDashEditorTitle,
                    style: AppType.heading.copyWith(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.adminDashEditorBody,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Iconsax.edit, color: Colors.white, size: 26),
            ),
          ],
        ),
      ),
    );
  }
}

/// Recent order card with status chip and formatted date.
class _RecentOrderCard extends StatelessWidget {
  final String orderId;
  final String status;
  final num amount;
  final String? createdAt;

  const _RecentOrderCard({
    required this.orderId,
    required this.status,
    required this.amount,
    required this.createdAt,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final statusColor = _getStatusColor(status);

    String formattedDate = '';
    if (createdAt != null) {
      try {
        final date = DateTime.parse(createdAt!);
        final now = DateTime.now();
        final diff = now.difference(date);
        if (diff.inDays == 0) {
          if (diff.inHours == 0) {
            formattedDate = '${diff.inMinutes}m ago';
          } else {
            formattedDate = '${diff.inHours}h ago';
          }
        } else if (diff.inDays == 1) {
          formattedDate = 'Yesterday';
        } else if (diff.inDays < 7) {
          formattedDate = '${diff.inDays}d ago';
        } else {
          formattedDate = '${date.day}/${date.month}/${date.year}';
        }
      } catch (_) {
        formattedDate = '';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: tokens.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 8,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                l10n.adminDashOrderNumber(orderId.substring(0, 8)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.body.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatRupees(amount),
              style: AppType.body.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: tokens.textPrimary,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              RoleStatusChip(
                label: RoleStatusChip.titled(status),
                color: statusColor,
              ),
              if (formattedDate.isNotEmpty) ...[
                const SizedBox(width: 12),
                Text(
                  formattedDate,
                  style: AppType.caption.copyWith(color: tokens.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
      case 'completed':
        return AppConstants.successColor;
      case 'pending':
      case 'confirmed':
        return AppConstants.primaryColor;
      case 'shipped':
      case 'out_for_delivery':
        return const Color(0xFF2F6FC9);
      case 'cancelled':
      case 'rejected':
        return AppConstants.dangerColor;
      default:
        return const Color(0xFF879BA5);
    }
  }
}

class _AdminOperationsCard extends StatelessWidget {
  final List<double> weeklyRevenue;
  final int staleOrders;
  final int openIssues;
  final int pendingPayouts;

  const _AdminOperationsCard(
      {required this.weeklyRevenue,
      required this.staleOrders,
      required this.openIssues,
      required this.pendingPayouts});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final peak = weeklyRevenue.fold<double>(1, (a, b) => a > b ? a : b);
    final labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final today = DateTime.now();
    final start = DateUtils.dateOnly(today).subtract(const Duration(days: 6));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: tokens.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tokens.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Operations · 7-day revenue',
            style: AppType.heading.copyWith(color: tokens.textPrimary)),
        const SizedBox(height: 14),
        SizedBox(
            height: 74,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < weeklyRevenue.length; i++)
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                  child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: FractionallySizedBox(
                                          heightFactor:
                                              (weeklyRevenue[i] / peak)
                                                  .clamp(0.08, 1)
                                                  .toDouble(),
                                          child: Container(
                                              decoration: BoxDecoration(
                                                  color: tokens.primary,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          5)))))),
                              const SizedBox(height: 5),
                              Text(
                                  labels[(start.add(Duration(days: i)).weekday -
                                          1) %
                                      7],
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: tokens.textSecondary)),
                            ]))),
            ])),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _OpsPill(label: '$staleOrders pending >24h', alert: staleOrders > 0),
          _OpsPill(label: '$openIssues open issues', alert: openIssues > 0),
          _OpsPill(
              label: '$pendingPayouts payouts queued',
              alert: pendingPayouts > 0),
        ]),
      ]),
    );
  }
}

class _OpsPill extends StatelessWidget {
  final String label;
  final bool alert;
  const _OpsPill({required this.label, required this.alert});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: alert ? const Color(0xFFFFF1E9) : const Color(0xFFEAF7EF),
            borderRadius: BorderRadius.circular(20)),
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color:
                    alert ? const Color(0xFFB8561D) : const Color(0xFF237A4B))),
      );
}
