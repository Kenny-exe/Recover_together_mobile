import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:app/api/api_client.dart';
import 'package:app/api/checkin_api.dart';
import 'package:app/api/partner_api.dart';
import 'package:app/api/support_api.dart';
import 'package:app/auth/auth_controller.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/screens/partner_screen.dart';
import 'package:app/screens/progress_screen.dart';
import 'package:app/screens/support_screen.dart';
import 'package:app/theme/app_theme.dart';

import 'support/mock_adapter.dart';

void main() {
  testWidgets('home shows clean days and allows updating today check-in',
      (tester) async {
    var status = 'STRUGGLING';
    var note = 'rough morning';
    final now = DateTime.now();
    final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    final adapter = MockAdapter((options) async {
      if (options.method == 'GET' && options.path.endsWith('/dashboard')) {
        return jsonBody(const {
          'currentStreak': 5,
          'bestStreak': 12,
          'cleanDays': 18,
          'totalCheckIns': 14,
          'successCount': 12,
          'relapseCount': 0,
          'successRate': 86.0,
          'unreadMessages': 0,
          'achievementCount': 3,
          'unreadNotifications': 2,
        }, 200);
      }
      if (options.method == 'GET' && options.path.endsWith('/checkin/latest')) {
        return jsonBody({
          'id': 1,
          'date': today,
          'status': status,
          'note': note,
          'createdAt': '${today}T08:00:00',
        }, 200);
      }
      if (options.method == 'PUT' && options.path.endsWith('/checkin/today')) {
        final body = options.data as Map<String, dynamic>;
        status = body['status'] as String;
        note = (body['note'] as String?) ?? '';
        return jsonBody({
          'id': 1,
          'date': today,
          'status': status,
          'note': note,
          'createdAt': '${today}T08:00:00',
        }, 200);
      }
      return jsonBody(
          const {'timestamp': '', 'status': 404, 'message': 'nf'}, 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = adapter;
    final auth = AuthController(
      client: ApiClient(storage: InMemoryTokenStorage(), baseUrl: 'http://test'),
      storage: InMemoryTokenStorage(),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          Provider<CheckInApi>.value(value: CheckInApi(dio)),
          Provider<SupportApi>.value(value: SupportApi(dio)),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('18 clean days'), findsOneWidget);
    expect(find.text('Struggling'), findsOneWidget);
    expect(find.text('Support & SOS'), findsOneWidget);

    await tester.tap(find.text('Update today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stayed clean'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save check-in'));
    await tester.pumpAndSettle();

    expect(find.text('Stayed clean'), findsOneWidget);
    expect(
      adapter.requests
          .where((r) => r.method == 'PUT' && r.path.endsWith('/checkin/today')),
      hasLength(1),
    );
  });

  testWidgets('support screen triggers SOS and surfaces personal coping plan',
      (tester) async {
    final adapter = MockAdapter((options) async {
      final path = options.path;
      if (options.method == 'GET' && path.endsWith('/recovery-plan')) {
        return jsonBody(const {
          'goal': 'Stay present for my family',
          'copingStrategies': ['Take a 10-minute walk', 'Cold water splash'],
          'triggers': ['Late nights'],
          'contacts': ['Sponsor'],
        }, 200);
      }
      if (options.method == 'GET' &&
          path.endsWith('/support/requests/partner')) {
        return jsonBody(const [], 200);
      }
      if (options.method == 'GET' && path.endsWith('/resources')) {
        return jsonBody(const [
          {
            'id': 1,
            'name': '988 Suicide & Crisis Lifeline',
            'description': '24/7 free and confidential support',
            'category': 'CRISIS',
            'phone': '988',
          },
        ], 200);
      }
      if (options.method == 'POST' && path.endsWith('/support/sos')) {
        return jsonBody(const {
          'message': 'Support resources are ready for you.',
          'partnerNotified': false,
          'goal': 'Stay present for my family',
          'copingStrategies': ['Take a 10-minute walk'],
          'personalContacts': ['Sponsor'],
          'fallbackResources': ['988 Suicide & Crisis Lifeline — 988'],
        }, 200);
      }
      return jsonBody(
          const {'timestamp': '', 'status': 404, 'message': 'nf'}, 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = adapter;

    await tester.pumpWidget(
      Provider<SupportApi>.value(
        value: SupportApi(dio),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SupportScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stay present for my family'), findsOneWidget);
    await tester.tap(find.text('Trigger SOS & open coping plan'));
    await tester.pumpAndSettle();

    expect(find.text('Support resources are ready for you.'), findsOneWidget);
    expect(find.textContaining('988 Suicide & Crisis Lifeline'), findsWidgets);
  });

  testWidgets('progress screen displays weekly breakdown and achievements',
      (tester) async {
    final adapter = MockAdapter((options) async {
      final path = options.path;
      if (path.endsWith('/checkin/weekly-report')) {
        return jsonBody(const {
          'totalCheckIns': 5,
          'successDays': 4,
          'relapseDays': 0,
          'strugglingDays': 1,
          'strongUrgeDays': 0,
          'needSupportDays': 0,
          'successRate': 80.0,
          'currentStreak': 5,
          'bestStreak': 10,
          'cleanDays': 15,
        }, 200);
      }
      if (path.endsWith('/achievements')) {
        return jsonBody(const [
          {
            'type': 'STREAK_3',
            'title': '3 Day Momentum',
            'description': 'Checked in clean for 3 days straight',
          },
        ], 200);
      }
      if (path.endsWith('/checkin/history')) {
        return jsonBody(const [
          {
            'id': 1,
            'date': '2026-12-06',
            'status': 'SUCCESS',
            'note': 'Solid day',
          },
        ], 200);
      }
      return jsonBody(
          const {'timestamp': '', 'status': 404, 'message': 'nf'}, 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = adapter;

    await tester.pumpWidget(
      Provider<CheckInApi>.value(
        value: CheckInApi(dio),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ProgressScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('15'), findsOneWidget);
    expect(find.text('80% steady'), findsOneWidget);
    expect(find.text('3 Day Momentum'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Solid day'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Solid day'), findsOneWidget);
  });

  testWidgets('partner screen generates a private invite code', (tester) async {
    final adapter = MockAdapter((options) async {
      final path = options.path;
      if (options.method == 'GET' && path.endsWith('/partner/current')) {
        return jsonBody(
            const {'timestamp': '', 'status': 404, 'message': 'none'}, 404);
      }
      if (options.method == 'GET' &&
          (path.endsWith('/partner/requests') ||
              path.endsWith('/partner/sent'))) {
        return jsonBody(const [], 200);
      }
      if (options.method == 'POST' && path.endsWith('/partner/invite')) {
        return jsonBody(const {
          'code': 'ABCD2345',
          'expiresAt': '2026-12-07T09:00:00',
        }, 200);
      }
      return jsonBody(
          const {'timestamp': '', 'status': 404, 'message': 'nf'}, 404);
    });

    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = adapter;

    await tester.pumpWidget(
      Provider<PartnerApi>.value(
        value: PartnerApi(dio),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const PartnerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invite code'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate invite code'));
    await tester.pumpAndSettle();

    expect(find.text('ABCD2345'), findsOneWidget);
  });
}
