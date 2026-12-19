import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:tnt_lh/core/spacing.dart';
import 'package:tnt_lh/models/pickup_point.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where to collect an order: the store, its address, the way there.
class PickupDetails extends StatelessWidget {
  final PickupPoint point;
  const PickupDetails({super.key, required this.point});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget link(IconData icon, String text, Uri uri) => InkWell(
      onTap: () => launchUrl(uri, mode: LaunchMode.externalApplication),
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16.sp, color: primary),
            SizedBox(width: 6.w),
            Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600,
                color: primary,
              ),
            ),
          ],
        ),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          PhosphorIcons.storefront(PhosphorIconsStyle.fill),
          size: 18.sp,
          color: primary,
        ),
        SizedBox(width: Space.sm.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Collect from ${point.store}',
                style: GoogleFonts.poppins(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                point.address,
                style: GoogleFonts.poppins(
                  fontSize: 12.sp,
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),
              Wrap(
                spacing: 18.w,
                children: [
                  link(
                    PhosphorIcons.navigationArrow(),
                    'Directions',
                    point.directions,
                  ),
                  if ((point.phone ?? '').isNotEmpty)
                    link(
                      PhosphorIcons.phone(),
                      'Call the store',
                      Uri(scheme: 'tel', path: point.phone),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The code to show at the counter, large enough to read across it.
class PickupCodeCard extends StatelessWidget {
  final String code;
  const PickupCodeCard({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Pickup code ${code.split('').join(' ')}',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(Space.md.r),
        decoration: BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Column(
          children: [
            Text(
              'Your order is ready',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final digit in code.split(''))
                  Container(
                    width: 48.w,
                    height: 56.h,
                    margin: EdgeInsets.symmetric(horizontal: 4.w),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      digit,
                      style: GoogleFonts.poppins(
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 10.h),
            Text(
              'Show this code at the counter',
              style: GoogleFonts.poppins(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 12.5.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
