import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:campus_buddy_kict/screens/news_screen.dart';

void main() {
  late List<Map<String, dynamic>> news;
  late List<String> calls;
  late int deleteStatus;

  setUp(() {
    news = [
      {'id': 7, 'title': 'Career Fair', 'body': 'Bring your CV'},
    ];
    calls = [];
    deleteStatus = 200;
  });

  // Runs [body] with every http call answered by a fake server.
  Future<void> withServer(Future<void> Function() body) => http.runWithClient(
    body,
    () => MockClient((request) async {
      calls.add('${request.method} ${request.url.path}');
      if (request.method == 'DELETE') {
        if (deleteStatus == 200) news.clear();
        return http.Response('{}', deleteStatus);
      }
      return http.Response(jsonEncode(news), 200);
    }),
  );

  Future<void> openDeleteDialog(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: NewsScreen()));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Career Fair'));
    await tester.pumpAndSettle();
  }

  testWidgets('confirmed delete calls the API and reloads to empty state', (
    tester,
  ) async {
    await withServer(() async {
      await openDeleteDialog(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
    });
    expect(calls, ['GET /news', 'DELETE /news/7', 'GET /news']);
    expect(find.text('Career Fair'), findsNothing);
    expect(find.text('No campus news yet'), findsOneWidget);
  });

  testWidgets('cancel deletes nothing', (tester) async {
    await withServer(() async {
      await openDeleteDialog(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });
    expect(calls, ['GET /news']);
    expect(find.text('Career Fair'), findsOneWidget);
  });

  testWidgets('failed delete keeps the item and shows a message', (
    tester,
  ) async {
    deleteStatus = 500;
    await withServer(() async {
      await openDeleteDialog(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
    });
    expect(find.text('Could not delete — API on?'), findsOneWidget);
    expect(find.text('Career Fair'), findsOneWidget);
  });

  testWidgets('empty list can be pulled to refresh', (tester) async {
    news.clear();
    await withServer(() async {
      await tester.pumpWidget(const MaterialApp(home: NewsScreen()));
      await tester.pumpAndSettle();
      await tester.fling(
        find.text('No campus news yet'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
    });
    expect(calls, ['GET /news', 'GET /news']);
  });
}
