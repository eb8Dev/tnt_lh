import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tnt_lh/core/brand.dart';

/// The two stores as their icons, side by side at the end of the top bar.
/// The open store's icon sits on a white disc; tapping the other one switches,
/// and [onSelect] gets the centre of the tapped icon on screen, so the switch
/// animation can open from it and close back into it.
class StoreSwitcher extends StatelessWidget {
  final String activeBrand;
  final void Function(String brand, Offset origin) onSelect;

  const StoreSwitcher({
    super.key,
    required this.activeBrand,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      height: 46.w,
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(23.w),
        border: Border.all(color: primary.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StoreIcon(
            brand: Brands.cafeKey,
            active: !Brands.isBakery(activeBrand),
            onSelect: onSelect,
          ),
          SizedBox(width: 2.w),
          _StoreIcon(
            brand: Brands.bakeryKey,
            active: Brands.isBakery(activeBrand),
            onSelect: onSelect,
          ),
        ],
      ),
    );
  }
}

class _StoreIcon extends StatelessWidget {
  final String brand;
  final bool active;
  final void Function(String brand, Offset origin) onSelect;

  const _StoreIcon({
    required this.brand,
    required this.active,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final size = 38.w;
    return Semantics(
      button: true,
      selected: active,
      label: active
          ? '${Brands.name(brand)}, open now'
          : 'Switch to ${Brands.name(brand)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (active) return;
          HapticFeedback.selectionClick();
          final box = context.findRenderObject() as RenderBox?;
          final origin = box == null
              ? Offset.zero
              : box.localToGlobal(box.size.center(Offset.zero));
          onSelect(brand, origin);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: size,
          height: size,
          padding: EdgeInsets.all(active ? 5.w : 7.w),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            shape: BoxShape.circle,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : const [],
          ),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 260),
            opacity: active ? 1 : 0.55,
            child: Image.asset(Brands.mark(brand), fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
