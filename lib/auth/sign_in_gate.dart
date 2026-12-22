import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:tnt_lh/auth/auth_flow.dart';
import 'package:tnt_lh/auth/phone_sign_in.dart';
import 'package:tnt_lh/core/spacing.dart';
import 'package:tnt_lh/core/navigation.dart';
import 'package:tnt_lh/providers/auth_provider.dart';

/*
 * Anyone can open the app and look around: the menus, prices and photos need
 * no account (App Store guideline 5.1.1(v)). An account is asked for only when
 * it is needed: the bag, saved items, addresses, orders and the profile.
 */

/// True once the customer is signed in. Signed out, it opens sign-in over the
/// current screen and waits; closing it, or an account that still needs its
/// details, gives false. Call it before anything that needs an account.
Future<bool> signInFirst(WidgetRef ref) async {
  final auth = ref.read(authProvider);
  if (auth.isAuthenticated) return true;
  final navigator = rootNavigatorKey.currentState;
  if (navigator == null) return false;
  ref.invalidate(phoneSignInProvider); // start from the welcome step
  final done = await navigator.push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const _SignInRoute(),
    ),
  );
  return done == true && ref.read(authProvider).isAuthenticated;
}

/// Sign-in on top of what the customer was looking at, closing by itself once
/// they are in (or need to finish their details, which the app then shows).
class _SignInRoute extends ConsumerWidget {
  const _SignInRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authProvider, (_, s) {
      if ((s.isAuthenticated || s.requiresRegistration) &&
          Navigator.canPop(context)) {
        Navigator.pop(context, s.isAuthenticated);
      }
    });
    return Stack(
      children: [
        const AuthFlow(),
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: EdgeInsets.all(8.r),
              child: IconButton.filledTonal(
                tooltip: 'Not now',
                onPressed: () => Navigator.pop(context, false),
                icon: Icon(PhosphorIcons.x(), size: 20.sp),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// What a tab that needs an account shows to someone browsing without one.
class SignInPanel extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String message;
  final List<Widget> footer;

  const SignInPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.footer = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).colorScheme.primary;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Space.lg.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48.sp, color: primary),
              Gap(Space.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Gap(Space.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13.sp,
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),
              Gap(Space.lg),
              FilledButton(
                onPressed: () => unawaited(signInFirst(ref)),
                style: FilledButton.styleFrom(
                  minimumSize: Size(220.w, 48.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text(
                  'Sign in',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
              ),
              ...footer,
            ],
          ),
        ),
      ),
    );
  }
}
