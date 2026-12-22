import 'dart:math' as math;
import 'package:tnt_lh/core/responsive.dart';
import 'package:tnt_lh/core/brand.dart';
import 'package:flutter/material.dart';
import 'package:tnt_lh/widgets/view_bag_bar.dart';
import 'package:tnt_lh/widgets/active_order_bar.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tnt_lh/providers/brand_provider.dart';
import 'package:tnt_lh/providers/unsaved_changes_provider.dart';
import 'package:tnt_lh/screens/cafe/cafe_home_content.dart';
import 'package:tnt_lh/screens/cafe/cafe_profile_screen.dart';
import 'package:tnt_lh/screens/orders_screen.dart';
import 'package:tnt_lh/services/notification_service.dart';
import 'package:tnt_lh/services/update_service.dart';
import 'package:tnt_lh/widgets/store_transition_overlay.dart';
import 'package:tnt_lh/widgets/tactile_button.dart';
import 'package:tnt_lh/auth/sign_in_gate.dart';
import 'package:tnt_lh/providers/auth_provider.dart';
import 'package:tnt_lh/screens/cafe/guest_profile.dart';

class StoreHomeScreen extends ConsumerStatefulWidget {
  final int initialIndex;
  const StoreHomeScreen({super.key, this.initialIndex = 0});

  static const int homeTab = 0;
  static const int ordersTab = 1;
  static const int profileTab = 2;

  @override
  ConsumerState<StoreHomeScreen> createState() => _StoreHomeScreenState();
}

class _StoreHomeScreenState extends ConsumerState<StoreHomeScreen> {
  int _selectedIndex = 0;

  // Home, Orders, Profile. The bag is no longer a tab: it's the ViewBagBar
  // over the menu, opening the bag page, as food apps do.
  static const int _profileTab = StoreHomeScreen.profileTab;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    // Check for a newer build once the home is on screen (Play on Android,
    // App Store lookup on iOS). Fire-and-forget; it never blocks or throws.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateService.check(context);
      // Signed in and on the home screen: the right moment to ask about
      // notifications and register this device for order pushes.
      NotificationService.enableForSignedInUser();
    });
  }

  Future<void> _onItemTapped(int index) async {
    if (index == _selectedIndex) return;

    // Leaving the profile mid-edit would silently bin the changes, so ask first.
    if (_selectedIndex == _profileTab &&
        ref.read(profileHasUnsavedChangesProvider)) {
      final leave = await _confirmDiscardChanges();
      if (leave != true) return;
      // The dialog was open and awaited; the tab bar could be gone by now.
      if (!mounted) return;
      ref.read(profileHasUnsavedChangesProvider.notifier).set(false);
    }

    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<bool?> _confirmDiscardChanges() {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 32.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Discard your changes?',
              style: GoogleFonts.poppins(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              "You've edited your profile but haven't saved it. Leaving now "
              'will discard those changes.',
              style: GoogleFonts.poppins(
                fontSize: 13.sp,
                color: Colors.black54,
              ),
            ),
            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48.h,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black87,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(
                        'Keep editing',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: SizedBox(
                    height: 48.h,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(sheetContext, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade400,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(
                        'Discard',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Cross into a specific store from the top segmented switcher. No-ops if it's
  /// already the active brand. The full-screen radial wipe (kept from the old
  /// FAB) sells the "you're entering a different store" moment; it now
  /// originates from the top where the switcher lives.
  void _switchToBrand(String targetBrand) {
    final currentBrand = ref.read(brandProvider);
    if (targetBrand == currentBrand) return;

    HapticFeedback.selectionClick();

    final targetColor = targetBrand == 'teasntrees'
        ? const Color(0xFF57733C)
        : Brands.bakeryColor;

    final targetLogo = Brands.logo(targetBrand);

    // Teas N Trees is the left segment, Cream N Crust the right — start the wipe
    // under whichever one was tapped, up near the switcher.
    final originAlignment = targetBrand == 'teasntrees'
        ? const Alignment(-0.6, -0.82)
        : const Alignment(0.6, -0.82);

    StoreTransitionOverlay.show(
      context,
      color: targetColor,
      logoAsset: targetLogo,
      originAlignment: originAlignment,
      onTransitionPoint: () {
        ref.read(brandProvider.notifier).setBrand(targetBrand);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = ref.watch(brandProvider);
    final signedIn = ref.watch(authProvider.select((s) => s.isAuthenticated));

    final List<Widget> pages = [
      BrandHomeContent(brand: brand, onSelectStore: _switchToBrand),
      if (signedIn)
        const OrdersScreen()
      else
        const SignInPanel(
          icon: PhosphorIconsRegular.receipt,
          title: 'Your orders',
          message: 'Sign in to order, follow your orders and order again.',
        ),
      if (signedIn) const CafeProfileScreen() else const GuestProfile(),
    ];

    // Landscape tablets: navigation moves to a rail on the left, so the
    // content gets the full height.
    if (Responsive.isExpanded(context)) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Row(
          children: [
            _buildSideRail(brand),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: IndexedStack(index: _selectedIndex, children: pages),
                  ),
                  SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_selectedIndex == StoreHomeScreen.homeTab)
                          const ViewBagBar(),
                        const ActiveOrderBar(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // IndexedStack keeps every tab's state alive (scroll position, search
      // text). A keyed cross-fade here would remount and lose all of it, so the
      // liveness comes from the haptic on tap instead of a page fade.
      body: IndexedStack(index: _selectedIndex, children: pages),
      // A floating pill nav with the active-order card riding just above it, so
      // an in-flight order is always one tap from tracking no matter the tab.
      // Both reserve real layout space (they're not a pure overlay), so no
      // screen's own bottom content — the cart checkout footer especially — is
      // ever hidden behind them.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // On the menu, the bag rides above everything else.
          if (_selectedIndex == StoreHomeScreen.homeTab) const ViewBagBar(),
          const ActiveOrderBar(),
          _buildFloatingNav(brand),
        ],
      ),
    );
  }

  Widget _buildSideRail(String brand) {
    final primary = Theme.of(context).colorScheme.primary;
    final label = GoogleFonts.poppins(
      fontSize: 11,
      fontWeight: FontWeight.w600,
    );

    NavigationRailDestination dest(
      IconData icon,
      IconData active,
      String text,
    ) => NavigationRailDestination(
      icon: Icon(icon),
      selectedIcon: Icon(active),
      label: Text(text),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: Colors.black.withValues(alpha: 0.05)),
        ),
      ),
      child: SafeArea(
        right: false,
        child: NavigationRail(
          backgroundColor: Colors.white,
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onItemTapped,
          labelType: NavigationRailLabelType.all,
          groupAlignment: -0.85,
          indicatorColor: primary,
          selectedIconTheme: const IconThemeData(color: Colors.white),
          unselectedIconTheme: const IconThemeData(color: Colors.black45),
          selectedLabelTextStyle: label.copyWith(color: primary),
          unselectedLabelTextStyle: label.copyWith(color: Colors.black54),
          leading: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: SizedBox(
              width: 64,
              height: 40,
              child: Image.asset(Brands.logo(brand), fit: BoxFit.contain),
            ),
          ),
          destinations: [
            dest(
              PhosphorIcons.house(),
              PhosphorIcons.house(PhosphorIconsStyle.fill),
              'Home',
            ),
            dest(
              PhosphorIcons.receipt(),
              PhosphorIcons.receipt(PhosphorIconsStyle.fill),
              'Orders',
            ),
            dest(
              PhosphorIcons.user(),
              PhosphorIcons.user(PhosphorIconsStyle.fill),
              'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingNav(String brand) {
    // A pill just wide enough for its three tabs, centred, sitting in the
    // home-indicator area rather than a full inset above it. Full width with
    // the tabs spread out looked like a slab and left odd gaps between them.
    final inset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(
        top: 6.h,
        bottom: inset > 0 ? math.max(8.0, inset - 14) : 10.h,
      ),
      child: Center(
        heightFactor: 1,
        child: Container(
          height: 50.h,
          padding: EdgeInsets.all(5.r),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25.r),
            border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4.w,
            children: [
              _buildNavItem(
                0,
                PhosphorIcons.house(PhosphorIconsStyle.fill),
                PhosphorIcons.house(),
                "Home",
              ),
              _buildNavItem(
                StoreHomeScreen.ordersTab,
                PhosphorIcons.receipt(PhosphorIconsStyle.fill),
                PhosphorIcons.receipt(),
                "Orders",
              ),
              _buildNavItem(
                StoreHomeScreen.profileTab,
                PhosphorIcons.user(PhosphorIconsStyle.fill),
                PhosphorIcons.user(),
                "Profile",
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// An expanding-pill nav item: the selected tab fills with the brand colour
  /// and reveals its label; the rest stay as compact icons. Matches the modern
  /// floating-nav look (Zomato/Swiggy) the client referenced.
  Widget _buildNavItem(
    int index,
    IconData activeIcon,
    IconData inactiveIcon,
    String label,
  ) {
    final isSelected = _selectedIndex == index;
    final primary = Theme.of(context).colorScheme.primary;

    return TactileButton(
      onTap: () => _onItemTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        height: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: isSelected ? 16.w : 14.w),
        decoration: BoxDecoration(
          color: isSelected ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : inactiveIcon,
              color: isSelected ? Colors.white : Colors.black38,
              size: 21.sp,
            ),
            if (isSelected) ...[
              SizedBox(width: 8.w),
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
