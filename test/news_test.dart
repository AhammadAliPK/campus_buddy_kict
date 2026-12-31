import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:campus_buddy_kict/models/news_item.dart';
import 'package:campus_buddy_kict/screens/news_screen.dart';

// Week 13: a tiny in-memory stand-in for json-server.
class FakeServer {
  final news = <Map<String, dynamic>>[
    {
      'id': 1,
      'title': 'Career Fair',
      'body': 'Bring your CV',
      'author': 'KICT',
      'createdAt': '2026-10-12T09:00:00Z',
    },
  ];
  bool down = false;

  http.Client client() => MockClient((request) async {
    if (down) throw http.ClientException('Connection refused');
    if (request.method == 'POST') {
      final item = {
        ...jsonDecode(request.body) as Map<String, dynamic>,
        'id': news.length + 1,
      };
      news.add(item);
      return http.Response(jsonEncode(item), 201);
    }
    if (request.method == 'DELETE') {
      final id = int.parse(request.url.pathSegments.last);
      final before = news.length;
      news.removeWhere((n) => n['id'] == id);
      return http.Response('{}', news.length < before ? 200 : 404);
    }
    return http.Response(jsonEncode(news), 200);
  });
}

void main() {
  test('fromJson accepts text ids and missing fields', () {
    final item = NewsItem.fromJson({'id': '7', 'title': 'Hi'});
    expect(item.id, 7);
    expect(item.body, '');
    expect(item.author, 'Admin');
  });

  testWidgets('list, then post a new item', (tester) async {
    final server = FakeServer();
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: NewsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Career Fair'), findsOneWidget);

      await tester.tap(find.text('Post'));
      await tester.pumpAndSettle();
      final send = find.widgetWithText(FilledButton, 'Post');
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsNWidgets(2));
      expect(server.news, hasLength(1));

      await tester.enterText(find.byType(TextFormField).at(0), 'Tech talk');
      await tester.enterText(find.byType(TextFormField).at(1), 'LT2, 3pm');
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.text('Post campus news'), findsNothing);
      expect(find.text('Tech talk'), findsOneWidget);
      expect(server.news.last['author'], 'Anonymous');
    }, server.client);
  });

  testWidgets('long-press deletes after confirming, then the empty state', (
    tester,
  ) async {
    final server = FakeServer();
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: NewsScreen()));
      await tester.pumpAndSettle();

      Future<void> longPressThen(String button) async {
        await tester.longPress(find.text('Career Fair'));
        await tester.pumpAndSettle();
        expect(find.text('Delete this news?'), findsOneWidget);
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
      }

      await longPressThen('Cancel');
      expect(server.news, hasLength(1));

      // server off: a message, and the item stays
      server.down = true;
      await longPressThen('Delete');
      expect(find.text('Could not delete — API on?'), findsOneWidget);
      expect(find.text('Career Fair'), findsOneWidget);

      server.down = false;
      await longPressThen('Delete');
      expect(server.news, isEmpty);
      expect(find.text('No news yet'), findsOneWidget);

      // the empty screen can still be pulled to refresh
      server.news.add({'id': 9, 'title': 'Fresh news'});
      await tester.fling(find.text('No news yet'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Fresh news'), findsOneWidget);
      expect(find.text('No news yet'), findsNothing);
    }, server.client);
  });

  testWidgets('deleting something already deleted just reloads', (
    tester,
  ) async {
    final server = FakeServer();
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: NewsScreen()));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Career Fair'));
      await tester.pumpAndSettle();
      server.news.clear(); // a classmate was faster
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Could not delete — API on?'), findsNothing);
      expect(find.text('No news yet'), findsOneWidget);
    }, server.client);
  });

  testWidgets('server down: readable error, Retry works, form is kept', (
    tester,
  ) async {
    final server = FakeServer()..down = true;
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: NewsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('API unreachable.'), findsOneWidget);

      server.down = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Career Fair'), findsOneWidget);

      await tester.tap(find.text('Post'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Lost?');
      await tester.enterText(find.byType(TextFormField).at(1), 'No');
      server.down = true;
      await tester.tap(find.widgetWithText(FilledButton, 'Post'));
      await tester.pumpAndSettle();
      expect(find.text('Could not post — API on?'), findsOneWidget);
      expect(find.text('Lost?'), findsOneWidget);

      // pull-to-refresh with the server off must not crash
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.fling(find.text('Career Fair'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('API unreachable.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, server.client);
  });
}
