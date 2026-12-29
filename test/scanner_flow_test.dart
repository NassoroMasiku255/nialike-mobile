import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nialike/screens/scanner_screens.dart';
import 'package:nialike/widgets/guest_sheet.dart';

void main() {
  final event = {
    'id': 2,
    'name': 'Harusi ya Asha & Juma',
    'event_date': '2026-12-31',
    'location': 'Mlimani City',
    'total_count': 120,
    'checked_in_count': 45,
  };
  Map<String, dynamic> guest(bool qualifies) => {
        'invitation_id': 7,
        'name': 'Grace Mushi',
        'unique_id': 'G2-ABCD1234',
        'card_type': 'double',
        'people': 2,
        'table_number': 4,
        'category': 'Family',
        'paid_amount': 150000,
        'pledged_amount': 200000,
        'balance': 50000,
        'qualifies': qualifies,
        'checked_in_at': '2026-12-31T18:20:00+03:00',
      };

  late List<String> calls;

  http.Client server() => MockClient((req) async {
        final path = req.url.path;
        calls.add('${req.method} $path ${req.body}');
        http.Response json(Object body, [int code = 200]) =>
            http.Response(jsonEncode(body), code);
        if (path.endsWith('/verify')) {
          final code = (jsonDecode(req.body) as Map)['code'];
          if (code == 'USED') {
            return json({
              'status': 'already_checked_in',
              'message': '',
              'guest': guest(true)
            });
          }
          if (code == 'LOW') {
            return json(
                {'status': 'valid', 'message': '', 'guest': guest(false)});
          }
          if (code == 'NONE') {
            return json({'status': 'not_found', 'message': 'x'}, 404);
          }
          return json({'status': 'valid', 'message': '', 'guest': guest(true)});
        }
        if (path.endsWith('/check-in')) {
          return json({
            'status': 'checked_in',
            'message': '',
            'guest': guest(true),
            'stats': {'total': 120, 'checked_in': 46},
          });
        }
        if (path == '/api/v1/events')
          return json({
            'events': [
              event,
              {
                ...event,
                'id': 3,
                'name': 'Send-off ya Neema',
                'checked_in_count': 0
              }
            ]
          });
        return json({
          'event': event,
          'recent_check_ins': [
            {
              'name': 'Salim Mwinyi',
              'unique_id': 'G2-WXYZ9876',
              'card_type': 'single',
              'checked_in_at': '2026-12-31T18:05:00+03:00'
            },
          ],
        });
      });

  setUp(() => calls = []);

  Future<void> show(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFE11D48),
              primary: const Color(0xFFE11D48))),
      home: home,
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('scan tab loads only once it is opened', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(
          const MaterialApp(home: ScannerHomeScreen(active: false)));
      await tester.pump();
      expect(calls, isEmpty);
      await tester
          .pumpWidget(const MaterialApp(home: ScannerHomeScreen(active: true)));
      await tester.pumpAndSettle();
    }, server);
    expect(calls, ['GET /api/v1/events ']);
  });

  testWidgets('guest ID is verified and marked attended', (tester) async {
    await http.runWithClient(() async {
      await show(tester, const ScannerHomeScreen(active: true));
      expect(find.text('45 of 120 guests checked in'), findsOneWidget);

      await tester.tap(find.text('Harusi ya Asha & Juma'));
      await tester.pumpAndSettle();
      expect(find.text('Salim Mwinyi'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'ABCD1234');
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      expect(find.text('Valid invitation'), findsOneWidget);

      await tester.tap(find.text('Mark attended'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Checked in'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Checked in'), findsNothing);
    }, server);
    expect(calls, contains('POST /api/v1/events/2/verify {"code":"ABCD1234"}'));
    expect(
        calls, contains('POST /api/v1/events/2/check-in {"invitation_id":7}'));
  });

  for (final (code, title, canCheckIn) in [
    ('USED', 'Already checked in', false),
    ('NONE', 'Guest not found', false),
    ('LOW', 'Valid, but payment is low', true),
  ]) {
    testWidgets('$code shows "$title"', (tester) async {
      await http.runWithClient(() async {
        await show(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  verifyAndShowGuest(context, eventId: 2, code: code),
              child: const Text('go'),
            ),
          ),
        );
        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        expect(find.text('Mark attended'),
            canCheckIn ? findsOneWidget : findsNothing);
        await tester.pump(const Duration(seconds: 1));
      }, server);
    });
  }

  testWidgets('scan frame paints', (tester) async {
    await show(
      tester,
      Scaffold(
        backgroundColor: const Color(0xFF52525B),
        body: SizedBox.expand(
            child: CustomPaint(
                painter: ScanFramePainter(const AlwaysStoppedAnimation(0.4)))),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
