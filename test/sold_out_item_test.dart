import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tnt_lh/models/cart_model.dart';
import 'package:tnt_lh/models/product_model.dart';
import 'package:tnt_lh/providers/cart_provider.dart';
import 'package:tnt_lh/providers/product_provider.dart';
import 'package:tnt_lh/providers/wishlist_provider.dart';
import 'package:tnt_lh/screens/cafe/cafe_item_details_screen.dart';
import 'package:tnt_lh/widgets/not_available.dart';

class _EmptyBag extends CartNotifier {
  @override
  Cart build() => Cart(items: [], subtotal: 0, itemCount: 0);
}

class _NoWishlist extends WishlistNotifier {
  @override
  Future<List<Product>> build() async => [];
}

/// The sold-out notice once filled the whole page and hid the item.
void main() {
  testWidgets('a sold-out item keeps its page, with a notice where Add was', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cake = Product.fromJson({
      '_id': 'cake',
      'name': 'Rasmalai Cake',
      'price': 95,
      'brand': 'littleh',
      'inStock': false,
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cartProvider.overrideWith(_EmptyBag.new),
          wishlistProvider.overrideWith(_NoWishlist.new),
          storeMenuProvider.overrideWith(
            (ref, brand) async => {
              '': [cake],
            },
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          child: MaterialApp(home: ItemDetailsScreen(product: cake)),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    while (tester.takeException() != null) {} // bundled fonts aren't loaded here

    expect(find.text(notAvailableText), findsOneWidget);
    expect(find.text('Rasmalai Cake'), findsOneWidget);
    final bar = tester.getRect(find.byType(NotAvailableBar));
    expect(bar.height, lessThan(80));
    expect(bar.top, greaterThan(tester.getRect(find.text('Rasmalai Cake')).bottom));
  });
}
