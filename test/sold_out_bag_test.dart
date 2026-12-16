import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tnt_lh/core/theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tnt_lh/models/cart_model.dart';
import 'package:tnt_lh/providers/address_provider.dart';
import 'package:tnt_lh/providers/cart_provider.dart';
import 'package:tnt_lh/screens/bag_screen.dart';
import 'package:tnt_lh/widgets/tactile_button.dart';

class _MixedBag extends CartNotifier {
  @override
  Cart build() => Cart.fromJson({
    'items': [
      {
        '_id': 'coffee-line',
        'product': 'coffee',
        'name': 'Coffee',
        'brand': 'teasntrees',
        'price': 80,
      },
      {
        '_id': 'cake-line',
        'product': 'cake',
        'name': 'Cake',
        'brand': 'littleh',
        'price': 95,
        'inStock': false,
      },
    ],
  });

  @override
  Future<void> removeItem(String itemId, {String? brand}) async {
    final items = state.requireValue.items
        .where((i) => i.id != itemId)
        .toList();
    state = AsyncData(
      Cart(items: items, subtotal: 80, itemCount: items.length),
    );
  }
}

class _AddressBook extends AddressBookNotifier {
  @override
  AddressBook build() => const AddressBook();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    themeFor('teasntrees');
    themeFor('littleh');
    await GoogleFonts.pendingFonts([
      for (final weight in [
        FontWeight.w400,
        FontWeight.w500,
        FontWeight.w600,
        FontWeight.w700,
        FontWeight.w800,
      ])
        GoogleFonts.poppins(fontWeight: weight),
    ]);
  });
  testWidgets('a sold-out bakery item blocks only its store until removed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 930);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              cartProvider.overrideWith(_MixedBag.new),
              addressBookProvider.overrideWith(_AddressBook.new),
            ],
            child: ScreenUtilInit(
              designSize: const Size(430, 930),
              builder: (_, _) =>
                  const MaterialApp(home: BagScreen(store: 'teasntrees')),
            ),
          ),
        );
        await tester.pump();
        TactileButton checkout() => tester.widget<TactileButton>(
          find
              .ancestor(
                of: find.text('Add delivery address'),
                matching: find.byType(TactileButton),
              )
              .first,
        );
        expect(checkout().onTap, isNotNull);
        await tester.tap(find.text('Cream N Crust · 1'));
        await tester.pumpAndSettle();
        expect(find.text('Not available right now'), findsOneWidget);
        expect(checkout().onTap, isNull);
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect(find.text('Cake'), findsNothing);
        expect(find.text('Coffee'), findsOneWidget);
        expect(checkout().onTap, isNotNull);
      },
      () => MockClient(
        (_) async =>
            http.Response(jsonEncode({'success': true, 'data': {}}), 200),
      ),
    );
  });
}
