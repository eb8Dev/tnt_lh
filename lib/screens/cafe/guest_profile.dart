import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:tnt_lh/auth/sign_in_gate.dart';
import 'package:tnt_lh/core/config.dart';
import 'package:url_launcher/url_launcher.dart';

/// The Profile tab for someone browsing without an account: sign in, and the
/// policies anyone may read first.
class GuestProfile extends ConsumerWidget {
  const GuestProfile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget link(String label, Uri url) => TextButton(
      onPressed: () => launchUrl(url, mode: LaunchMode.externalApplication),
      child: Text(label, style: GoogleFonts.poppins(color: Colors.black54)),
    );
    return SignInPanel(
      icon: PhosphorIconsRegular.userCircle,
      title: 'Welcome to TAC Eats',
      message:
          'Sign in to order, save your favourites and addresses, and see your orders.',
      footer: [
        const SizedBox(height: 12),
        link('Privacy policy', AppConfig.privacyUrl),
      ],
    );
  }
}
