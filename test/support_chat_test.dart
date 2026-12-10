import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickafeature/pickafeature.dart';
import 'package:pickafeature/src/support/support_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A tiny in-memory copy of the support endpoints.
class FakeServer {
  final List<Map<String, dynamic>> messages = [];
  final List<String> taps = [];
  int readThrough = 0;
  bool registered = false;

  void teamSends(Map<String, dynamic> extra) {
    messages.add({
      'id': 'team-${messages.length + 1}',
      'seq': messages.length + 1,
      'sender': 'team',
      'kind': 'text',
      'text': '',
      'attachments': [],
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      ...extra,
    });
  }

  int get unread => messages.where((m) => m['sender'] == 'team' && (m['seq'] as int) > readThrough).length;

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path.split('/support/').last;
    final body = request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;
    Map<String, dynamic> json;
    switch ('${request.method} $path') {
      case 'POST device':
        registered = true;
        json = {'registered': true, 'hasConversation': messages.isNotEmpty, 'unreadCount': unread};
      case 'GET messages':
        final after = int.tryParse(request.url.queryParameters['after'] ?? '') ?? 0;
        json = {
          'conversation': messages.isEmpty ? null : {'id': 'c1', 'status': 'open'},
          'messages': messages.where((m) => (m['seq'] as int) > after).toList(),
          'unreadCount': unread,
          'blocked': false,
        };
      case 'POST messages':
        final existing = messages.where((m) => m['clientId'] == body['clientId']).toList();
        if (existing.isNotEmpty) {
          json = {'message': existing.first};
        } else {
          final message = {
            'id': 'user-${messages.length + 1}',
            'clientId': body['clientId'],
            'seq': messages.length + 1,
            'sender': 'user',
            'kind': 'text',
            'text': body['text'],
            'attachments': [],
            'createdAt': DateTime.now().toUtc().toIso8601String(),
          };
          messages.add(message);
          json = {'message': message};
        }
      case 'POST read':
        readThrough = body['throughSeq'] as int;
        json = {'unreadCount': unread};
      case 'GET unread':
        json = {'hasConversation': messages.isNotEmpty, 'status': 'open', 'unreadCount': unread, 'lastMessageAt': null};
      case 'POST action':
        taps.add(body['messageId'] as String);
        json = {'ok': true};
      default:
        return http.Response('{"error":"not found"}', 404);
    }
    return http.Response(jsonEncode(json), 200, headers: {'content-type': 'application/json'});
  }
}

void main() {
  late FakeServer server;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    server = FakeServer();
    SupportApi.clientOverride = MockClient(server.handle);
    PickAFeatureSupport.onPaywall = null;
    PickAFeatureSupport.onReview = null;
    await PickAFeatureSupport.logout();
    await PickAFeatureSupport.configure(apiKey: 'wk_test', appVersion: '1.0.0');
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(onPressed: () => PickAFeatureSupport.openChat(context), child: const Text('open')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('an unused chat shows the welcome text and sends a message', (tester) async {
    await open(tester);
    expect(find.text('How can we help?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Hello there  ');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(server.messages.single['text'], 'Hello there');
    expect(find.text('Hello there'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('How can we help?'), findsNothing);
    await close(tester);
  });

  testWidgets('a team reply arrives while the chat is open and is marked read', (tester) async {
    await open(tester);
    server.teamSends({'text': 'Hi, how can I help?'});
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hi, how can I help?'), findsOneWidget);
    expect(server.readThrough, 1);
    expect(PickAFeatureSupport.unreadCount.value, 0);
    await close(tester);
  });

  testWidgets('an offer card opens the app paywall and reports the tap', (tester) async {
    final opened = <String>[];
    PickAFeatureSupport.paywalls = const [SupportPaywall(id: 'winback', title: 'Winback')];
    PickAFeatureSupport.onPaywall = (context, id) async => opened.add(id);
    server.teamSends({'kind': 'paywall', 'text': 'A discount for you', 'paywallId': 'winback'});
    server.teamSends({'kind': 'paywall', 'text': 'Old one', 'paywallId': 'gone', 'buttonLabel': 'Get it'});

    await open(tester);
    expect(find.text('A discount for you'), findsOneWidget);
    expect(find.text('View offer'), findsOneWidget);
    // A paywall the app no longer reports is greyed out instead of opening nothing.
    expect(find.text('No longer available'), findsOneWidget);
    expect(find.text('Get it'), findsNothing);

    await tester.tap(find.text('View offer'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(opened, ['winback']);
    expect(server.taps, ['team-1']);
    await close(tester);
  });

  testWidgets('a review card uses the app review handler', (tester) async {
    var asked = 0;
    PickAFeatureSupport.onReview = () async => asked++;
    server.teamSends({'kind': 'review', 'text': 'Enjoying the app?', 'url': 'https://apps.apple.com/app/id1'});
    await open(tester);
    await tester.tap(find.text('Rate the app'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(asked, 1);
    await close(tester);
  });

  test('the unread badge follows the server and push data is recognised', () async {
    server.teamSends({'text': 'Are you still there?'});
    await PickAFeatureSupport.refreshUnread();
    expect(PickAFeatureSupport.unreadCount.value, 1);
    expect(PickAFeatureSupport.handlePush({'pickafeature_conversation': 'c1'}), isTrue);
    expect(PickAFeatureSupport.handlePush({'something': 'else'}), isFalse);
  });

  test('a failed send keeps its clientId, so a retry is not a duplicate', () async {
    final api = PickAFeatureSupport.api!;
    await api.sendMessage(clientId: 'same', text: 'once');
    await api.sendMessage(clientId: 'same', text: 'once');
    expect(server.messages.length, 1);
  });
}
