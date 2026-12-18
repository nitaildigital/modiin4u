import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/widgets/m_account_widgets.dart' show mTr;
import '../../features/community/screens/recommend_screen.dart' show openRecommendForm;
import '../../l10n/app_localizations.dart';

class ShellScaffold extends StatelessWidget {
  final Widget child;

  const ShellScaffold({super.key, required this.child});

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    // Home, News, Community, Businesses, Me: the client's order, read from
    // the right in Hebrew (18 Dec).
    if (location.startsWith('/news') || location.startsWith('/new/')) return 1;
    if (location.startsWith('/community')) return 2;
    if (location.startsWith('/businesses')) return 3;
    if (location == '/me') return 4;
    // Map and Discover have no tab now; they are in the ☰ menu.
    // if (location.startsWith('/map')) return 2;
    // if (location.startsWith('/municipal')) return 4;
    return 0;
  }

  /// The floating + is on the four main screens only. Articles, business
  /// pages and forms open over this shell, so they never have it.
  static bool hasRecommendButton(String path) =>
      path == '/' ||
      path == '/news' ||
      path.startsWith('/news/category/') ||
      path.startsWith('/new/') ||
      path == '/businesses' ||
      path == '/community';

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentIndex(context);
    final isWide = MediaQuery.sizeOf(context).width > 1100;

    // Back from a tab other than Home returns to Home rather than leaving the
    // app; back from Home itself exits, which is what Android expects. Home
    // means the page at `/`: Real estate has no tab of its own and counts as
    // Home for the bar, and Back there closed the app (30 Oct).
    final atHome = GoRouterState.of(context).uri.path == '/';
    return PopScope(
      canPop: atHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        // No floating chat bubble: since 5 Oct the home page's "Ask" button
        // opens the client's PersonaAI chat (his request).
        body: isWide || kIsWeb || !hasRecommendButton(GoRouterState.of(context).uri.path)
            ? child
            : Stack(
                children: [
                  Positioned.fill(child: child),
                  // Bottom left in both languages, as the client asked, so
                  // `left` rather than the reading direction's start.
                  const Positioned(left: 16, bottom: 16, child: _RecommendButton()),
                ],
              ),
        // Padded for the system navigation bar; without it the labels sit
        // under the gesture pill or the three-button bar on some devices.
        bottomNavigationBar: isWide
            ? null
            : Container(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                height: 72 + MediaQuery.paddingOf(context).bottom,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Color(0x1A555555), blurRadius: 6),
                  ],
                ),
                child: Row(
                  children: [
                    _NavItem(
                      icon: IconsaxPlusLinear.home,
                      activeIcon: IconsaxPlusBold.home,
                      label: L.of(context).navHome,
                      isActive: currentIndex == 0,
                      onTap: () => context.go('/'),
                    ),
                    _NavItem(
                      icon: IconsaxPlusLinear.note,
                      activeIcon: IconsaxPlusBold.note,
                      label: L.of(context).navNews,
                      isActive: currentIndex == 1,
                      onTap: () => context.go('/news'),
                    ),
                    _NavItem(
                      icon: IconsaxPlusLinear.people,
                      activeIcon: IconsaxPlusBold.people,
                      label: L.of(context).communityTitle,
                      isActive: currentIndex == 2,
                      onTap: () => context.go('/community'),
                    ),
                    _NavItem(
                      icon: IconsaxPlusLinear.shop,
                      activeIcon: IconsaxPlusBold.shop,
                      label: L.of(context).navBusinesses,
                      isActive: currentIndex == 3,
                      onTap: () => context.go('/businesses'),
                    ),
                    _NavItem(
                      icon: IconsaxPlusLinear.user,
                      activeIcon: IconsaxPlusBold.user,
                      label: mTr(context, 'Me', 'אני'),
                      isActive: currentIndex == 4,
                      onTap: () => context.go('/me'),
                    ),
                    // The tabs before 18 Dec; Map and Discover moved to the ☰.
                    // _NavItem(
                    //   icon: IconsaxPlusLinear.shop,
                    //   activeIcon: IconsaxPlusBold.shop,
                    //   label: L.of(context).navBusinesses,
                    //   isActive: currentIndex == 1,
                    //   onTap: () => context.go('/businesses'),
                    // ),
                    // _NavItem(
                    //   icon: IconsaxPlusLinear.map,
                    //   activeIcon: IconsaxPlusBold.map,
                    //   label: L.of(context).navMap,
                    //   isActive: currentIndex == 2,
                    //   onTap: () => context.go('/map'),
                    // ),
                    // _NavItem(
                    //   icon: IconsaxPlusLinear.note,
                    //   activeIcon: IconsaxPlusBold.note,
                    //   label: L.of(context).navNews,
                    //   isActive: currentIndex == 3,
                    //   onTap: () => context.go('/news'),
                    // ),
                    // The Municipal tab, commented out (App Review, 5.1.1(ix), M4U-113 — back once the account is an organization's):
                    // _NavItem(
                    //   icon: IconsaxPlusLinear.bank,
                    //   activeIcon: IconsaxPlusBold.bank,
                    //   label: L.of(context).municipal,
                    //   isActive: currentIndex == 4,
                    //   onTap: () => context.go('/municipal'),
                    // ),
                    // _NavItem(
                    //   icon: IconsaxPlusLinear.discover,
                    //   activeIcon: IconsaxPlusBold.discover,
                    //   label: Localizations.localeOf(context).languageCode == 'he'
                    //       ? 'גלו'
                    //       : 'Discover',
                    //   isActive: currentIndex == 4,
                    //   onTap: () => context.go('/municipal'),
                    // ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _RecommendButton extends ConsumerWidget {
  const _RecommendButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FloatingActionButton(
      // Each tab's page has its own; no flight between them.
      heroTag: null,
      tooltip: mTr(context, 'Add a recommendation', 'הוספת המלצה'),
      backgroundColor: AppColors.midBlue,
      foregroundColor: Colors.white,
      shape: const CircleBorder(),
      onPressed: () => openRecommendForm(context, ref),
      child: const Icon(Icons.add_rounded, size: 30),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: isActive ? AppColors.midBlue : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive ? AppColors.midBlue : const Color(0xFF6D6D6D),
                size: 24,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(fontFamily: AppFonts.inter, 
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                  color: isActive ? AppColors.midBlue : const Color(0xFF6D6D6D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
