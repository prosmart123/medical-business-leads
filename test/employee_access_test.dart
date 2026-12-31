import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medical_business_leads/features/authentication/employee_app.dart';
import 'package:medical_business_leads/features/visitors/data/supabase_visitor_repository.dart';
import 'package:medical_business_leads/features/visitors/domain/entities/visitor.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';

void main() {
  test('Manual visitor round trips without accessing card storage', () async {
    const employeeId = '11111111-1111-4111-8111-111111111111';
    const visitorId = '22222222-2222-4222-8222-222222222222';
    final visitor = Visitor(
      id: visitorId,
      name: 'Manual Visitor',
      organization: 'Example Hospital',
      designation: 'Manager',
      mobile: '+919876543210',
      email: 'visitor@example.test',
      countryCode: 'IN',
      createdAt: DateTime.utc(2026, 12, 28),
      card: null,
    );
    Map<String, dynamic>? saved;
    final client = SupabaseClient(
      'https://example.test',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      isolate: _InlineJson(),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/rest/v1/visitors');
        if (request.method == 'POST') {
          saved = jsonDecode(request.body) as Map<String, dynamic>;
          expect(saved!.containsKey('visiting_card_path'), isTrue);
          expect(saved!['visiting_card_path'], isNull);
          return http.Response('', 201, request: request);
        }
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              ...saved!,
              'created_at': visitor.createdAt.toIso8601String(),
              'updated_at': visitor.createdAt.toIso8601String(),
              'created_by': employeeId,
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        throw StateError('Unexpected request');
      }),
    );
    addTearDown(client.dispose);
    final repository = SupabaseVisitorRepository(client, employeeId);
    await repository.save(visitor);
    final retrieved = await repository.find(visitorId);
    expect(retrieved?.card, isNull);
    expect(retrieved?.email, visitor.email);
    expect(retrieved?.mobile, visitor.mobile);
  });

  for (final directStatus in [200, 404]) {
    test(
      'Private visiting card download (direct status $directStatus)',
      () async {
        const userId = '11111111-1111-4111-8111-111111111111';
        const path = '$userId/visitor/card';
        final token = _testToken(userId);
        final calls = <String>[];
        final mock = MockClient((request) async {
          calls.add(request.url.path);
          http.Response json(Object data) => http.Response(
            jsonEncode(data),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
          if (request.url.path == '/auth/v1/token') {
            return json({
              'access_token': token,
              'token_type': 'bearer',
              'expires_in': 3600,
              'refresh_token': 'mock-refresh',
              'user': {
                'id': userId,
                'aud': 'authenticated',
                'app_metadata': <String, dynamic>{},
                'user_metadata': <String, dynamic>{},
                'created_at': '2026-12-15T00:00:00Z',
              },
            });
          }
          if (request.url.path ==
              '/storage/v1/object/authenticated/visiting-cards/$path') {
            expect(request.headers['authorization'], 'Bearer $token');
            return http.Response.bytes(
              [1, 2, 3],
              directStatus,
              request: request,
            );
          }
          if (request.url.path ==
                  '/storage/v1/object/sign/visiting-cards/$path' &&
              request.method == 'POST') {
            expect(jsonDecode(request.body)['expiresIn'], 60);
            return json({
              'signedURL': '/object/sign/visiting-cards/$path?token=temporary',
            });
          }
          if (request.url.path ==
                  '/storage/v1/object/sign/visiting-cards/$path' &&
              request.method == 'GET') {
            return http.Response.bytes([1, 2, 3], 200, request: request);
          }
          throw StateError('Unexpected request');
        });
        final client = SupabaseClient(
          'https://example.test',
          'sb_publishable_test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          isolate: _InlineJson(),
          httpClient: mock,
        );
        addTearDown(client.dispose);
        await client.auth.signInWithPassword(
          email: 'employee@example.test',
          password: 'mock-password',
        );
        final bytes = await http.runWithClient(
          () => SupabaseVisitorRepository(client, userId).downloadCard(path),
          () => mock,
        );
        expect(bytes, [1, 2, 3]);
        expect(
          calls,
          contains('/storage/v1/object/authenticated/visiting-cards/$path'),
        );
      },
    );
  }
  for (final authorized in [false, true]) {
    testWidgets('Employee access allowed = $authorized', (tester) async {
      const userId = '11111111-1111-4111-8111-111111111111';
      final calls = <String>[];
      final client = SupabaseClient(
        'https://example.test',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        isolate: _InlineJson(),
        httpClient: MockClient((request) async {
          calls.add(request.url.path);
          final data = switch (request.url.path) {
            '/auth/v1/token' => {
              'access_token': _testToken(userId),
              'token_type': 'bearer',
              'expires_in': 3600,
              'refresh_token': 'mock-refresh',
              'user': {
                'id': userId,
                'aud': 'authenticated',
                'email': 'employee@example.test',
                'app_metadata': <String, dynamic>{},
                'user_metadata': <String, dynamic>{},
                'created_at': '2026-12-15T00:00:00Z',
              },
            },
            '/rest/v1/rpc/is_employee' => authorized,
            '/rest/v1/rpc/is_visitor_admin' => false,
            '/rest/v1/visitors' => <Object>[],
            '/rest/v1/exhibition_settings' => {'name': 'WHX Dubai 2027'},
            '/auth/v1/logout' => null,
            _ => throw StateError('Unexpected request to ${request.url.path}'),
          };
          return data == null
              ? http.Response('', 204, request: request)
              : http.Response(
                  jsonEncode(data),
                  200,
                  headers: {'content-type': 'application/json'},
                  request: request,
                );
        }),
      );
      addTearDown(client.dispose);
      await tester.pumpWidget(EmployeeApp(client: client));
      await tester.pumpAndSettle();
      expect(find.text('Employee Sign In'), findsOneWidget);
      expect(find.text('Leads'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address'),
        'employee@example.test',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'mock-password',
      );
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(
        calls,
        contains('/rest/v1/rpc/is_employee'),
        reason:
            'Visible text: ${tester.widgetList<Text>(find.byType(Text)).map((text) => text.data).toList()}',
      );
      if (authorized) {
        await tester.tap(find.text('Leads'));
        await tester.pumpAndSettle();
        expect(find.text('No visitors registered yet.'), findsOneWidget);
        final reads = calls.where((path) => path == '/rest/v1/visitors').length;
        await tester.tap(find.byTooltip('Refresh history'));
        await tester.pumpAndSettle();
        expect(
          calls.where((path) => path == '/rest/v1/visitors'),
          hasLength(reads + 1),
        );
        await tester.tap(find.byTooltip('Sign out'));
      } else {
        expect(
          find.text('This account does not have employee access.'),
          findsOneWidget,
        );
        expect(calls, isNot(contains('/rest/v1/visitors')));
        await tester.tap(find.text('Sign out'));
      }
      await tester.pumpAndSettle();
      expect(find.text('Employee Sign In'), findsOneWidget);
      expect(find.text('Leads'), findsNothing);
      expect(
        calls,
        containsAllInOrder([
          '/auth/v1/token',
          '/rest/v1/rpc/is_employee',
          '/auth/v1/logout',
        ]),
      );
    });
  }
}

class _InlineJson implements YAJsonIsolate {
  @override
  String? get debugName => null;

  @override
  Future<dynamic> decode(String json) async => jsonDecode(json);

  @override
  Future<String> encode(Object? json) async => jsonEncode(json);

  @override
  Future<void> dispose() async {}

  @override
  Future<void> initialize() async {}
}

String _testToken(String userId) {
  String part(Map<String, Object> data) =>
      base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');
  final header = part({'alg': 'HS256', 'typ': 'JWT'});
  final payload = part({
    'sub': userId,
    'exp':
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
        1000,
  });
  return '$header.$payload.mock';
}
