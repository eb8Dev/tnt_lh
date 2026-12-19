import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tnt_lh/models/user_model.dart';
import 'package:tnt_lh/providers/auth_provider.dart';
import 'package:tnt_lh/screens/bag_screen.dart';
import 'package:tnt_lh/screens/order_detail_screen.dart';

class _SignedIn extends AuthNotifier {
  @override
  AuthState build() => AuthState(
    isLoading: false,
    isAuthenticated: true,
    user: User(id: 'demo', name: 'Ananya Rao', mobile: '9000000000'),
  );
}

const _point = {
  'store': 'Teas N Trees',
  'address': '1st Line, Lakshmipuram, Guntur',
  'phone': '9000000099',
  'lat': 16.309,
  'lng': 80.43,
};

Map<String, dynamic> _order(String stage) => {
  '_id': 'o1',
  'orderNumber': 'ORD000107',
  'brand': 'teasntrees',
  'orderType': 'pickup',
  'status': stage,
  'stage': stage,
  'subtotal': 320,
  'deliveryCharge': 0,
  'tax': 16,
  'total': 336,
  'paymentMethod': 'Online',
  'paymentStatus': 'paid',
  'deliveryAddress': <String, dynamic>{},
  'items': [
    {'name': 'Cold Coffee', 'quantity': 2, 'price': 160},
  ],
  'timeline': [
    {'status': stage, 'timestamp': '2026-12-19T08:00:00Z'},
  ],
  'journey': {
    'stage': stage,
    'pickup': {..._point, 'code': stage == 'ready' ? '4821' : null},
  },
};

void main() {
  late List<http.Request> sent;
  late Map<String, dynamic> order;

  MockClient api({bool pickup = true}) => MockClient((req) async {
    sent.add(req);
    final path = req.url.pathSegments.skip(3).join('/');
    final body = switch (path) {
      'payments/options' => {
        'data': {'online': true, 'pickup': pickup ? _point : null},
      },
      'settings' => {
        'data': {'deliveryCharge': 50, 'gstRate': 5},
      },
      'cart' => {
        'data': {
          'items': [
            {
              '_id': 'c1',
              'product': {
                '_id': 'p1',
                'name': 'Cold Coffee',
                'price': 160,
                'brand': 'teasntrees',
                'isAvailable': true,
              },
              'quantity': 2,
              'price': 160,
              'brand': 'teasntrees',
            },
          ],
          'subtotal': 320,
          'itemCount': 2,
        },
      },
      'orders' => {
        'success': true,
        'data': {
          'orderId': 'o1',
          'orderIds': ['o1'],
          'awaitingPayment': true,
        },
      },
      'orders/o1' => {'data': order},
      'payments/create-order' => {
        'success': false,
        'message': 'The bank is not answering.',
      },
      _ => {'success': true, 'data': []},
    };
    return http.Response(
      jsonEncode({'success': true, ...body}),
      path == 'orders' && req.method == 'POST' ? 201 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      while (tester.takeException() != null) {} // fonts aren't loaded here
    }
  }

  Future<void> open(
    WidgetTester tester,
    Widget screen,
    Future<void> Function() check, {
    bool pickup = true,
  }) async {
    sent = [];
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'demo'});
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authProvider.overrideWith(_SignedIn.new)],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            child: MaterialApp(home: screen),
          ),
        ),
      );
      await settle(tester);
      await check();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    }, () => api(pickup: pickup));
  }

  testWidgets('pickup: no address or fee, always paid online', (tester) async {
    await open(tester, const BagScreen(store: 'teasntrees'), () async {
      expect(find.text('Add delivery address'), findsOneWidget);
      expect(find.text('Delivery fee'), findsOneWidget);

      await tester.tap(find.text('Pickup'));
      await settle(tester);
      expect(find.text('Collect from Teas N Trees'), findsOneWidget);
      expect(find.text('Delivery fee'), findsNothing);
      expect(find.text('Ring the bell'), findsNothing);
      expect(find.text('₹336'), findsNWidgets(2)); // the bill and the button
      expect(find.text('PAY ONLINE'), findsOneWidget);

      await tester.tap(find.text('Place order'));
      await settle(tester);
      final order = sent.firstWhere(
        (r) => r.method == 'POST' && r.url.path.endsWith('/customer/orders'),
      );
      final body = jsonDecode(order.body) as Map<String, dynamic>;
      expect(body['orderType'], 'pickup');
      expect(body['paymentMethod'], 'Online');
      expect(body.containsKey('deliveryAddress'), isFalse);

      // The payment failed: try again, but never cash.
      expect(find.text('Try paying again'), findsOneWidget);
      expect(find.text('Pay cash on delivery instead'), findsNothing);
      await tester.tap(find.text('Decide later'));
      await settle(tester);
    });
  });

  testWidgets('a store without pickup offers delivery only', (tester) async {
    await open(tester, const BagScreen(store: 'teasntrees'), () async {
      expect(find.text('Pickup'), findsNothing);
      expect(find.text('Delivery fee'), findsOneWidget);
    }, pickup: false);
  });

  testWidgets('a ready pickup order shows its code and no rider', (
    tester,
  ) async {
    order = _order('ready');
    await open(tester, const OrderDetailScreen(orderId: 'o1'), () async {
      expect(find.text('Ready to collect'), findsWidgets);
      for (final d in ['4', '8', '2', '1']) {
        expect(find.text(d), findsOneWidget);
      }
      expect(find.text('Collect from Teas N Trees'), findsOneWidget);
      for (final gone in ['Edit address', 'Delivery fee', 'Delivering to']) {
        expect(find.text(gone), findsNothing);
      }
    });
  });

  testWidgets('a collected order says so', (tester) async {
    order = _order('delivered');
    await open(tester, const OrderDetailScreen(orderId: 'o1'), () async {
      expect(find.text('Collected'), findsWidgets);
      expect(find.text('Show this code at the counter'), findsNothing);
      expect(find.text('Order again'), findsNothing);
    });
  });
}
