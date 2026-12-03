import 'package:flutter/material.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../utils/tokens.dart';
import '../root_router.dart';
import 'auth_skip_button.dart';
import 'auth_style.dart';
import 'google_auth_button.dart';
import '../../widgets/pressable.dart';

class RegisterScreen extends StatefulWidget {
  /// Prefilled when the login screen routed a new user here.
  final String? initialEmail;
  final String? initialPhone;

  const RegisterScreen({
    super.key,
    this.initialEmail,
    this.initialPhone,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.initialEmail ?? '';
    _phoneController.text = widget.initialPhone ?? '';
    // The button lights up as soon as the form is complete.
    for (final c in [
      _nameController,
      _phoneController,
      _emailController,
      _passwordController,
    ]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  bool get _complete =>
      _nameController.text.trim().isNotEmpty &&
      _phoneController.text.trim().length >= 10 &&
      _emailController.text.contains('@') &&
      _passwordController.text.length >= 6;

  Future<void> _onNextPressed() async {
    final role = await showModalBottomSheet<UserRole>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Account Type',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Select the role you want to sign up for',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            _roleTile(
              ctx,
              role: UserRole.customer,
              icon: Iconsax.shopping_bag,
              title: 'Customer',
              subtitle: 'Shop groceries, essentials & festival specials',
              color: const Color(0xFF2563EB),
            ),
            const SizedBox(height: 10),
            _roleTile(
              ctx,
              role: UserRole.seller,
              icon: Iconsax.shop,
              title: 'Seller / Store Owner',
              subtitle: 'List products, manage orders & store KYC',
              color: const Color(0xFF059669),
            ),
            const SizedBox(height: 10),
            _roleTile(
              ctx,
              role: UserRole.delivery,
              icon: Iconsax.truck_fast,
              title: 'Delivery Partner (Rider)',
              subtitle: 'Deliver orders & earn per trip with incentives',
              color: const Color(0xFFD97706),
            ),
          ],
        ),
      ),
    );
    if (role == null || !mounted) return;
    if (role == UserRole.customer) {
      await _submit(role: UserRole.customer);
    } else if (role == UserRole.seller) {
      await _showSellerStep();
    } else if (role == UserRole.delivery) {
      await _showDeliveryStep();
    }
  }

  Widget _roleTile(
    BuildContext ctx, {
    required UserRole role,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.pop(ctx, role),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  Text(subtitle,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Future<void> _showSellerStep() async {
    final storeCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final gstCtrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Seller Store & KYC Details',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: storeCtrl,
              decoration: authFieldDecoration(
                hint: 'Store Name *',
                prefix: const Icon(Iconsax.shop),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: addressCtrl,
              decoration: authFieldDecoration(
                hint: 'Store Address *',
                prefix: const Icon(Iconsax.location),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: gstCtrl,
              decoration: authFieldDecoration(
                hint: 'GST / PAN Number (optional)',
                prefix: const Icon(Iconsax.document_text),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                if (storeCtrl.text.trim().isEmpty ||
                    addressCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Complete Seller Sign Up'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      await _submit(
        role: UserRole.seller,
        storeName: storeCtrl.text.trim(),
        storeAddress: addressCtrl.text.trim(),
      );
    }
    storeCtrl.dispose();
    addressCtrl.dispose();
    gstCtrl.dispose();
  }

  Future<void> _showDeliveryStep() async {
    String vehicle = 'Bike';
    final licenseCtrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Delivery Partner Details',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: vehicle,
                decoration: authFieldDecoration(
                  hint: 'Vehicle Type',
                  prefix: const Icon(Iconsax.truck_fast),
                ),
                items: const [
                  DropdownMenuItem(value: 'Bike', child: Text('Bike')),
                  DropdownMenuItem(value: 'Scooter', child: Text('Scooter')),
                  DropdownMenuItem(value: 'Cycle', child: Text('Cycle')),
                ],
                onChanged: (v) {
                  if (v != null) setSheetState(() => vehicle = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: licenseCtrl,
                decoration: authFieldDecoration(
                  hint: 'Driving License / Aadhaar (optional)',
                  prefix: const Icon(Iconsax.card),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Complete Rider Sign Up'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      await _submit(
        role: UserRole.delivery,
        vehicleType: vehicle,
      );
    }
    licenseCtrl.dispose();
  }

  Future<void> _submit({
    UserRole role = UserRole.customer,
    String? storeName,
    String? storeAddress,
    String? vehicleType,
  }) async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.signUp(
      email: _emailController.text,
      password: _passwordController.text,
      fullName: _nameController.text,
      phone: _phoneController.text,
      referralCode: _codeController.text,
    );
    if (!mounted) return;
    if (ok) {
      if (role == UserRole.seller &&
          storeName != null &&
          storeAddress != null) {
        await auth.becomeSeller(
          storeName: storeName,
          storeAddress: storeAddress,
        );
      } else if (role == UserRole.delivery) {
        await auth.becomeDeliveryPartner(
          fullName: _nameController.text.trim(),
          vehicleType: vehicleType ?? 'Bike',
        );
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const RootRouter()),
        (route) => false,
      );
    } else if (auth.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(auth.error!, maxLines: 1, overflow: TextOverflow.ellipsis)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isLoading = context.watch<AuthProvider>().isLoading;
    final ready = _complete && !isLoading;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: whiteStatusBar,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.gutter,
              AppSpacing.xs,
              AppSpacing.gutter,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Pressable(
                        child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded, size: 24),
                    )),
                    const Spacer(),
                    const AuthSkipButton(closeAllScreens: true, pill: true),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.authCreateAccount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: AppConstants.textPrimaryColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.authCreateBody,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppConstants.textSecondaryColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: authFieldDecoration(
                    hint: l10n.authUserName,
                    prefix: const Icon(Iconsax.user),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    const PhoneCodeChip(),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: authFieldDecoration(hint: l10n.authPhone),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: authFieldDecoration(
                    hint: l10n.authEmailAddress,
                    prefix: const Icon(Iconsax.sms),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscure,
                  decoration: authFieldDecoration(
                    hint: l10n.authNewPassword,
                    prefix: const Icon(Iconsax.lock),
                    suffix: Pressable(
                        child: IconButton(
                      icon: Icon(_obscure ? Iconsax.eye_slash : Iconsax.eye),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    )),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: authFieldDecoration(
                    hint: l10n.authFriendsCode,
                    prefix: const Icon(Iconsax.gift),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  height: AppControl.lg,
                  child: Pressable(
                      child: ElevatedButton(
                    onPressed: ready ? _onNextPressed : null,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Next',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  )),
                ),
                const GoogleAuthButton(),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.authRoleNote,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppConstants.textSecondaryColor,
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

