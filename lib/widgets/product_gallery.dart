import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tnt_lh/widgets/product_image.dart';

/// A product's photos, swiped by hand (they never move on their own), with
/// a dash for the photo showing and dots for the rest. One photo (or none) is
/// just the photo. On the item page ([compact] off) it also counts them; on
/// a menu card ([compact]) the marks are smaller and a tap still opens the item.
class ProductGallery extends StatefulWidget {
  final List<String> photos;
  final String? cover;
  final bool isLittleH;
  final bool compact;
  final double iconSize;

  const ProductGallery({
    super.key,
    required this.photos,
    required this.cover,
    required this.isLittleH,
    this.compact = false,
    this.iconSize = 80,
  });

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final _pages = PageController();
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final dot = widget.compact ? 5.w : 6.w;
    if (photos.length < 2) {
      return ProductImage(
        url: photos.firstOrNull ?? widget.cover,
        isLittleH: widget.isLittleH,
        iconSize: widget.iconSize,
      );
    }
    return Semantics(
      label: 'Photo ${_at + 1} of ${photos.length}. Swipe for more.',
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: photos.length,
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _at = i);
            },
            itemBuilder: (_, i) => ProductImage(
              url: photos[i],
              isLittleH: widget.isLittleH,
              iconSize: widget.iconSize,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: widget.compact ? 8.h : 14.h,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < photos.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: EdgeInsets.symmetric(horizontal: dot * 0.5),
                    width: i == _at ? dot * 3 : dot,
                    height: dot,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: i == _at ? 1 : 0.6),
                      borderRadius: BorderRadius.circular(dot / 2),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 4),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (!widget.compact)
            Positioned(
              right: 14.w,
              bottom: 10.h,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  '${_at + 1}/${photos.length}',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
