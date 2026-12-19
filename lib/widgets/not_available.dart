import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

/// What a sold-out item says everywhere: menu, saved items, item page, bag.
const notAvailableText = 'Not available right now';

/// Dims a product photo and says it can't be ordered now. Goes in a [Stack]
/// over the photo, under the heart, with the photo's own corners.
class NotAvailableOverlay extends StatelessWidget {
  final BorderRadius borderRadius;

  /// The photo's padding inside the stack, so only the photo is dimmed.
  final double inset;
  const NotAvailableOverlay({
    super.key,
    required this.borderRadius,
    this.inset = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: inset,
      right: inset,
      bottom: inset,
      left: inset,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: borderRadius,
          ),
          child: Center(
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 8.w),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                notAvailableText,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takes the place of an Add button when the item can't be ordered now.
class NotAvailableBar extends StatelessWidget {
  const NotAvailableBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48.h,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Text(
        notAvailableText,
        style: GoogleFonts.poppins(
          color: Colors.black54,
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
