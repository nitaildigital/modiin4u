import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/month_names.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/m_account_widgets.dart';
import 'web_profile_screen.dart';
import '../../urban_profile/widgets/urban_profile_section.dart';
import '../../steps/steps_in_app.dart';
import '../../../shared/widgets/status_bar_scrim.dart';

/// Profile screen – blurred-photo header with avatar, name & badge, the
/// person's details, the "Edit Profile" CTA and the ACCOUNT menu card.
class ProfileScreen extends ConsumerStatefulWidget {
  /// The bottom bar's "Me" tab: signed out, it offers the way in and stays,
  /// rather than sending the person to sign in for touching a tab.
  final bool inTab;

  const ProfileScreen({super.key, this.inTab = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isDeleting = false;

  // ── Menu items ──
  //
  // Built per call rather than held in a static, because the labels come from
  // the translations and those depend on the locale in effect.
  static List<_MenuItem> _menuItems(L l) => [
    _MenuItem(IconsaxPlusLinear.user, l.personalDetails, l.editProfile, '/edit-profile'),
    _MenuItem(IconsaxPlusLinear.notification, l.manageYourAlerts, l.notifications, '/notifications'),
    _MenuItem(IconsaxPlusLinear.heart, l.savedPlacesListings, l.favorites, '/favorites'),
    _MenuItem(IconsaxPlusLinear.setting_2, l.appPreferences, l.settings, '/settings'),
    // "My activity" is the resident's reviews and comments (25 Nov), as in
    // the side menu; the step counter keeps its own row.
    _MenuItem(IconsaxPlusLinear.message_text_1, l.stepsReviewsRewards, l.myActivity, '/my-activity'),
    if (stepCounterInApp) _MenuItem(IconsaxPlusLinear.activity, l.stepsChallengesRewards, l.stepCounter, '/steps'),
    _MenuItem(IconsaxPlusLinear.building_3, l.propertiesYouPosted, l.myApartments, '/my-apartments'),
    _MenuItem(IconsaxPlusLinear.info_circle, l.faqsContactUs, l.helpSupport, '/help-support'),
  ];

  /// Appended for administrators only. The admin area had no way in from the
  /// app at all; a resident never sees this row, and the gate on the route
  /// turns them away even if they reach it another way.
  static _MenuItem _adminItem(L l) =>
      _MenuItem(IconsaxPlusLinear.setting_4, l.manageContentUsers, l.controlCenter, '/admin');

  Future<void> _confirmDelete() async {
    final l = L.of(context);
    final textDir = Directionality.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: textDir,
        child: AlertDialog(
          title: Text(
            l.deleteAccount,
            style: TextStyle(fontFamily: AppFonts.rubik, fontWeight: FontWeight.w700),
          ),
          content: Text(l.deleteAccountConfirm, style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                l.cancel,
                style: TextStyle(fontFamily: AppFonts.rubik, color: AppColors.grayMeta),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                l.delete,
                style: TextStyle(fontFamily: AppFonts.rubik, color: AppColors.error, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await ref.read(authProvider.notifier).deleteAccount();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // the spinner

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (ctx) => Directionality(
          textDirection: textDir,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              mTr(ctx, 'Account Deleted', 'החשבון נמחק'),
              style: TextStyle(fontFamily: AppFonts.rubik, fontWeight: FontWeight.w700),
            ),
            content: Text(
              mTr(ctx, 'Your account has been deleted.', 'חשבונך נמחק בהצלחה.'),
              style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx, rootNavigator: true).pop(),
                child: Text(
                  mTr(ctx, 'OK', 'אישור'),
                  style: TextStyle(fontFamily: AppFonts.rubik, fontWeight: FontWeight.w600, color: AppColors.midBlue),
                ),
              ),
            ],
          ),
        ),
      );
      if (!mounted) return;
      context.go('/');
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.deleteAccountFailed, style: TextStyle(fontFamily: AppFonts.rubik)),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final user = ref.watch(authProvider);

    // The stored session takes a moment to read back, so a null here does not
    // yet mean signed out.
    if (user == null && ref.watch(authRestoringProvider)) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (user == null && widget.inTab && !_isDeleting) return const _SignedOutMe();

    if (user == null) {
      if (!_isDeleting) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
          if (isCurrent) {
            context.pushReplacement('/login');
          }
        });
      }
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 1100) return const WebProfileContent();
        return _buildMobile(context, l, user);
      },
    );
  }

  /// The phone layout, to the mobile "Profile" frame: the header is the
  /// person's own photo, blurred and darkened, under a wide round bottom; the
  /// avatar, name and role badge; their details from the profile row; the
  /// "Edit Profile" button; and the account menu, which is the phone's only
  /// way to Favorites, Settings, My Apartments and the rest.
  Widget _buildMobile(BuildContext context, L l, UserModel user) {
    final topInset = MediaQuery.paddingOf(context).top;
    // The frame is drawn under a 44px status bar; follow the real one.
    final shift = topInset - 44;
    final hasPhoto = (user.avatarUrl ?? '').isNotEmpty;
    final dob = user.dateOfBirth;
    String orDash(String? v) => (v == null || v.trim().isEmpty) ? '-' : v;

    final details = <Widget>[
      MInfoRow(
        leading: const MIconTile(svg: 'assets/icons/m_account_user.svg'),
        label: l.fullName,
        value: orDash(user.name),
      ),
      MInfoRow(
        leading: const MIconTile(svg: 'assets/icons/m_account_mail.svg'),
        label: l.email,
        value: orDash(user.email),
      ),
      MInfoRow(
        leading: const MIconTile(svg: 'assets/icons/m_account_rings.svg'),
        label: l.familyStatus,
        value: switch (user.familyStatus) {
          'single' => l.single,
          'married' => l.married,
          'divorced' => l.divorced,
          'widowed' => l.widowed,
          _ => '-',
        },
      ),
      MInfoRow(
        leading: const MIconTile(svg: 'assets/icons/m_account_phone.svg'),
        label: l.phone,
        value: orDash(user.phone),
      ),
      MInfoRow(
        leading: const MIconTile(svg: 'assets/icons/m_account_pet.svg'),
        label: l.doYouHaveAPet,
        value: user.hasPet == null ? '-' : (user.hasPet! ? l.yes : l.no),
      ),
      MInfoRow(
        leading: const MIconTile(svg: 'assets/icons/m_account_calendar.svg'),
        label: l.dateOfBirth,
        value: dob == null ? '-' : '${dob.day} ${l.monthShort(dob.month)} ${dob.year}',
      ),
      MInfoRow(
        leading: const MIconTile(svg: 'assets/icons/m_account_location.svg'),
        label: l.neighborhood,
        value: orDash(user.neighborhood),
      ),
    ];

    final menu = [
      ..._menuItems(l),
      if (!kIsWeb)
        _MenuItem(
          IconsaxPlusLinear.save_2,
          mTr(context, 'What you saved', 'מה ששמרתם'),
          mTr(context, 'Saved recommendations', 'המלצות ששמרתי'),
          '/saved-posts',
        ),
      // The people blocked from a comment or a review, and the way to
      // unblock them. App only, where blocking is.
      if (!kIsWeb)
        _MenuItem(
          IconsaxPlusLinear.slash,
          mTr(context, 'People you blocked', 'אנשים שחסמתם'),
          mTr(context, 'Blocked users', 'משתמשים חסומים'),
          '/blocked-users',
        ),
      // Web only: the panel is not in the mobile build at all.
      if (kIsWeb && user.isAdmin) _adminItem(l),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          // The whole page scrolls as one — header, photo and name with the
          // rest. The header stood still while the content slid under it,
          // which the client found clunky (TestFlight, 9 Oct).
          // The white strip behind the status bar once the header has gone
          // up past it: the account rows ran under the clock (found 23 Oct).
          child: StatusBarScrim(
            hero: 128 + topInset,
            shade: false,
            child: SingleChildScrollView(
            child: Stack(
              children: [
                // ── Header: blurred photo under a 50% black veil ──
                Positioned(
                  top: -225 + shift,
                  left: -28,
                  right: -28,
                  height: 397,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(168.5)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasPhoto)
                          ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                            child: CachedNetworkImage(
                              imageUrl: user.avatarUrl!,
                              fit: BoxFit.cover,
                              // Blurred at sigma 25, a small decode looks the
                              // same as the full one and costs far less.
                              memCacheWidth: 200,
                              errorWidget: (_, _, _) => const ColoredBox(color: AppColors.midBlue),
                            ),
                          )
                        else
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [AppColors.midBlue, AppColors.navy],
                              ),
                            ),
                          ),
                        const ColoredBox(color: Color(0x80000000)),
                      ],
                    ),
                  ),
                ),

                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      MAccountTopBar(title: l.profile, color: Colors.white),
                      const SizedBox(height: 28),

                      // ── Avatar ──
                      Container(
                        width: 120,
                        height: 120,
                        clipBehavior: Clip.antiAlias,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0058B5), Color(0xFF010A36)],
                          ),
                        ),
                        child: hasPhoto
                            ? CachedNetworkImage(
                                imageUrl: user.avatarUrl!,
                                fit: BoxFit.cover,
                                errorWidget: (_, _, _) => _Initials(user),
                              )
                            : _Initials(user),
                      ),
                      const SizedBox(height: 16),

                      // ── Name ──
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          user.name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppFonts.inter,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // ── Role badge ──
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD67E00).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            user.isBusinessOwner || user.isBroker
                                ? SvgPicture.asset('assets/icons/m_account_briefcase.svg', width: 14, height: 14)
                                : const Icon(IconsaxPlusLinear.user, size: 14, color: Color(0xFFD47D00)),
                            const SizedBox(width: 6),
                            Text(
                              user.isBusinessOwner
                                  ? mTr(context, 'Business Account', 'חשבון עסקי')
                                  : user.isBroker
                                  ? l.realEstateBroker
                                  : l.resident,
                              style: TextStyle(
                                fontFamily: AppFonts.inter,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFD47D00),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── The rest of the page ──
                      Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // A business account is a business, not a
                            // resident with an Urban Profile.
                            if (!user.isBusinessOwner) ...[const UrbanProfileSection(), const SizedBox(height: 24)],
                            MSection(
                              label: mTr(context, 'Personal Information', 'מידע אישי'),
                              gap: 8,
                              children: details,
                            ),
                            const SizedBox(height: 24),
                            MPrimaryButton(
                              label: l.editProfile,
                              svgIcon: 'assets/icons/m_account_edit.svg',
                              onTap: () => context.push('/edit-profile'),
                            ),
                            const SizedBox(height: 24),
                            MSection(
                              label: l.account,
                              gap: 8,
                              children: [
                                // The side menu's way to the business page,
                                // for an owner who came by the "Me" tab.
                                if (user.isBusinessOwner)
                                  _MenuRow(
                                    item: _MenuItem(
                                      IconsaxPlusLinear.shop,
                                      mTr(context, 'Name, photos and hours', 'שם, תמונות ושעות'),
                                      mTr(context, 'My business', 'העסק שלי'),
                                      '/my-business',
                                    ),
                                  ),
                                for (final item in menu) _MenuRow(item: item),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: TextButton.icon(
                                onPressed: _confirmDelete,
                                icon: const Icon(IconsaxPlusLinear.trash, size: 16, color: AppColors.error),
                                label: Text(
                                  l.deleteAccount,
                                  style: TextStyle(
                                    fontFamily: AppFonts.inter,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }
}

/// "Me" with no account: sign in, and what needs none.
class _SignedOutMe extends StatelessWidget {
  const _SignedOutMe();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                MPrimaryButton(
                  label: l.signIn,
                  svgIcon: 'assets/icons/m_account_user.svg',
                  onTap: () => context.push('/login?next=/me'),
                ),
                const SizedBox(height: 16),
                for (final (label, route) in [
                  (l.helpSupport, '/help-support'),
                  (mTr(context, 'Settings', 'הגדרות'), '/settings'),
                  (mTr(context, 'Terms of use', 'תנאי שימוש'), '/terms'),
                ])
                  TextButton(onPressed: () => context.push(route), child: Text(label)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The initials on the brand gradient, for a profile without a photo.
class _Initials extends StatelessWidget {
  final UserModel user;
  const _Initials(this.user);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        user.initials,
        style: TextStyle(fontFamily: AppFonts.inter, fontSize: 42, fontWeight: FontWeight.w600, color: Colors.white),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Data model
// ═══════════════════════════════════════════════
class _MenuItem {
  final IconData icon;
  final String subtitle;
  final String title;
  final String route;
  const _MenuItem(this.icon, this.subtitle, this.title, this.route);
}

// ═══════════════════════════════════════════════
// Menu row – 36px icon square + subtitle/title
// ═══════════════════════════════════════════════
class _MenuRow extends StatelessWidget {
  final _MenuItem item;
  const _MenuRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(item.route),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            MIconTile(icon: item.icon),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.subtitle,
                    style: TextStyle(
                      fontFamily: AppFonts.inter,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: MAccountColors.label,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    style: TextStyle(
                      fontFamily: AppFonts.inter,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: MAccountColors.value,
                    ),
                  ),
                ],
              ),
            ),
            const MChevron(),
          ],
        ),
      ),
    );
  }
}
