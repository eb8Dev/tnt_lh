import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:tnt_lh/auth/phone_sign_in.dart';
import 'package:tnt_lh/core/navigation.dart';
import 'package:tnt_lh/providers/auth_provider.dart';
import 'package:tnt_lh/screens/store_home.dart';

class _SignedOut extends AuthNotifier {
  @override
  AuthState build() => AuthState(isLoading: false);
}

class _Idle extends PhoneSignIn {
  @override
  PhoneSignInState build() => const PhoneSignInState();
}

/// App Review (5.1.1(v)): the menu must be open to everyone; only account
/// features may ask for sign-in.
void main() {
  late List<http.Request> sent;
  final product = {
    '_id': 'p1',
    'name': 'Cold Coffee',
    'price': 160,
    'brand': 'teasntrees',
    'isAvailable': true,
    'category': {'_id': 'c1', 'name': 'Coffee'},
  };
  MockClient api() => MockClient((req) async {
    sent.add(req);
    final path = req.url.pathSegments.skip(3).join('/');
    final body = switch (path) {
      'products' => {
        'data': {
          'products': [product],
          'pagination': {'totalPages': 1},
        },
      },
      'categories' => {
        'data': [
          {'_id': 'c1', 'name': 'Coffee'},
        ],
      },
      _ => {'data': []},
    };
    return http.Response(
      jsonEncode({'success': true, ...body}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 200));
      while (t.takeException() != null) {} // fonts aren't loaded here
    }
  }

  Future<void> open(
    WidgetTester t,
    int tab,
    Future<void> Function() check,
  ) async {
    sent = [];
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    t.view.physicalSize = const Size(1320, 2868);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await http.runWithClient(() async {
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_SignedOut.new),
            phoneSignInProvider.overrideWith(_Idle.new),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            child: MaterialApp(
              navigatorKey: rootNavigatorKey,
              home: StoreHomeScreen(initialIndex: tab),
            ),
          ),
        ),
      );
      await settle(t);
      await check();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    }, api);
  }

  testWidgets('signed out: the menu is open, and the bag asks for sign-in', (
    t,
  ) async {
    await open(t, 0, () async {
      expect(find.text('Cold Coffee'), findsWidgets);
      final add = find.byWidgetPredicate(
        (w) =>
            w is Icon && w.icon == PhosphorIcons.plus(PhosphorIconsStyle.bold),
      );
      await t.tap(add.first, warnIfMissed: false);
      await settle(t);
      expect(find.text('Sign in or create an account'), findsOneWidget);
      expect(
        sent.where((r) => r.url.path.contains('/cart')),
        isEmpty,
        reason: 'nothing reached the bag',
      );

      await t.tap(find.byTooltip('Not now'));
      await settle(t);
      expect(find.text('Sign in or create an account'), findsNothing);
      expect(find.text('Cold Coffee'), findsWidgets);
    });
  });

  testWidgets('signed out: orders and profile invite sign-in', (t) async {
    await open(t, 1, () async {
      expect(find.text('Your orders'), findsOneWidget);
      await t.tap(find.text('Sign in'));
      await settle(t);
      expect(find.text('Sign in or create an account'), findsOneWidget);
    });
    await open(t, 2, () async {
      expect(find.text('Welcome to TAC Eats'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
    });
  });
}
