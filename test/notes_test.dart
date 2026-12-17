import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:campus_buddy_kict/models/note.dart';
import 'package:campus_buddy_kict/screens/notes_screen.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';

class FakeNotesStore implements NotesStore {
  FakeNotesStore([List<Note>? initial]) : notes = List.of(initial ?? const []) {
    _nextId =
        notes.fold<int>(0, (current, note) => math.max(current, note.id ?? 0)) +
        1;
  }

  final List<Note> notes;
  late int _nextId;
  bool failLoad = false;

  @override
  Future<List<Note>> listAll() async {
    if (failLoad) {
      throw Exception('storage unavailable');
    }
    return List.of(notes)..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<List<Note>> search(String query) async {
    if (failLoad) {
      throw Exception('storage unavailable');
    }
    final needle = query.trim().toLowerCase();
    return (await listAll())
        .where(
          (note) =>
              note.title.toLowerCase().contains(needle) ||
              note.body.toLowerCase().contains(needle),
        )
        .toList();
  }

  @override
  Future<int> insert(Note note) async {
    final id = note.id ?? _nextId++;
    if (note.id != null) {
      _nextId = math.max(_nextId, id + 1);
    }
    notes.add(note.copyWith(id: id));
    return id;
  }

  @override
  Future<void> update(Note note) async {
    final index = notes.indexWhere((existing) => existing.id == note.id);
    if (index == -1) {
      throw StateError('Note not found');
    }
    notes[index] = note;
  }

  @override
  Future<void> delete(int id) async {
    notes.removeWhere((note) => note.id == id);
  }
}

void main() {
  group('Note model', () {
    test('row round-trip keeps every field', () {
      final original = Note(
        id: 7,
        title: 'Week 10',
        body: 'SQLite notes',
        updatedAt: DateTime(2026, 12, 17, 9, 30),
      );

      final restored = Note.fromRow(original.toRow());

      expect(restored.id, 7);
      expect(restored.title, 'Week 10');
      expect(restored.body, 'SQLite notes');
      expect(restored.updatedAt, DateTime(2026, 12, 17, 9, 30));
    });

    test('toRow omits null ids so SQLite can autoincrement', () {
      final note = Note(
        title: 'Unsaved',
        body: '',
        updatedAt: DateTime(2026, 1, 1),
      );

      expect(note.toRow().containsKey('id'), isFalse);
      expect(Note.fromRow({'title': 'x'}).body, '');
    });
  });

  group('NotesDb', () {
    setUpAll(sqfliteFfiInit);

    late NotesDb db;

    setUp(() {
      db = NotesDb.forTesting(databaseFactoryFfi, inMemoryDatabasePath);
    });

    tearDown(() async {
      await db.close();
    });

    test('inserts, lists newest first, updates and deletes', () async {
      final older = Note(
        title: 'Older',
        body: 'first',
        updatedAt: DateTime(2026, 12, 1, 8),
      );
      final newer = Note(
        title: 'Newer',
        body: 'second',
        updatedAt: DateTime(2026, 12, 2, 8),
      );

      final olderId = await db.insert(older);
      final newerId = await db.insert(newer);

      expect(olderId, isPositive);
      expect(newerId, isNot(olderId));

      var all = await db.listAll();
      expect(all.map((n) => n.title), ['Newer', 'Older']);
      expect(all.first.id, newerId);

      await db.update(
        all.first.copyWith(
          title: 'Newer edited',
          updatedAt: DateTime(2026, 12, 3, 8),
        ),
      );
      all = await db.listAll();
      expect(all.first.title, 'Newer edited');
      expect(all.first.id, newerId);

      await db.delete(olderId);
      all = await db.listAll();
      expect(all.map((n) => n.title), ['Newer edited']);
    });

    test('search matches title and body, case-insensitively', () async {
      await db.insert(
        Note(
          title: 'Flutter revision',
          body: 'Widgets and state',
          updatedAt: DateTime(2026, 12, 1),
        ),
      );
      await db.insert(
        Note(
          title: 'SQLite revision',
          body: 'Practice flutter queries',
          updatedAt: DateTime(2026, 12, 2),
        ),
      );

      final byTitle = await db.search('FLUTTER');
      expect(byTitle.map((n) => n.title), [
        'SQLite revision',
        'Flutter revision',
      ]);

      final byBody = await db.search('queries');
      expect(byBody.map((n) => n.title), ['SQLite revision']);
      expect(await db.search('  '), hasLength(2));
    });

    test('search escapes LIKE wildcard characters', () async {
      await db.insert(
        Note(
          title: '100% complete',
          body: '',
          updatedAt: DateTime(2026, 12, 1),
        ),
      );
      await db.insert(
        Note(title: '1000 points', body: '', updatedAt: DateTime(2026, 12, 2)),
      );

      final results = await db.search('100%');
      expect(results.map((n) => n.title), ['100% complete']);
    });
  });

  group('Notes UI', () {
    testWidgets('empty state, title validation, add and edit a note', (
      tester,
    ) async {
      final store = FakeNotesStore();
      await tester.pumpWidget(MaterialApp(home: NotesScreen(store: store)));
      await tester.pumpAndSettle();

      expect(find.text('My notes'), findsOneWidget);
      expect(
        find.text('No notes yet. Tap + to add your first note.'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Add note'));
      await tester.pumpAndSettle();
      expect(find.text('New note'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Save note'));
      await tester.pumpAndSettle();
      expect(find.text('Title is required'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'CSCI 4311 notes',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Remember the SQLite practical.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save note'));
      await tester.pumpAndSettle();

      expect(find.text('CSCI 4311 notes'), findsOneWidget);
      expect(find.text('Remember the SQLite practical.'), findsOneWidget);
      expect(store.notes, hasLength(1));

      await tester.tap(find.text('CSCI 4311 notes'));
      await tester.pumpAndSettle();
      expect(find.text('Edit note'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'CSCI 4311 updated',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
      await tester.pumpAndSettle();

      expect(find.text('CSCI 4311 updated'), findsOneWidget);
      expect(find.text('CSCI 4311 notes'), findsNothing);
    });

    testWidgets('swipe deletes a note and UNDO restores it with its id', (
      tester,
    ) async {
      final note = Note(
        id: 4,
        title: 'Swipe me',
        body: 'Temporary',
        updatedAt: DateTime(2026, 12, 17, 10),
      );
      final store = FakeNotesStore([note]);
      await tester.pumpWidget(MaterialApp(home: NotesScreen(store: store)));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Swipe me'), const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(find.text('Swipe me'), findsNothing);
      expect(find.text('UNDO'), findsOneWidget);
      expect(store.notes, isEmpty);

      await tester.tap(find.text('UNDO'));
      await tester.pumpAndSettle();

      expect(find.text('Swipe me'), findsOneWidget);
      expect(store.notes.single.id, 4);
    });

    testWidgets('search filters notes and can be cleared', (tester) async {
      final store = FakeNotesStore([
        Note(
          id: 1,
          title: 'Flutter revision',
          body: 'Widgets',
          updatedAt: DateTime(2026, 12, 2),
        ),
        Note(
          id: 2,
          title: 'Prayer times',
          body: 'API response',
          updatedAt: DateTime(2026, 12, 1),
        ),
      ]);
      await tester.pumpWidget(MaterialApp(home: NotesScreen(store: store)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'flutter');
      await tester.pumpAndSettle();
      expect(find.text('Flutter revision'), findsOneWidget);
      expect(find.text('Prayer times'), findsNothing);

      await tester.enterText(find.byType(TextField), 'nothing matches');
      await tester.pumpAndSettle();
      expect(find.text('No notes match your search.'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Flutter revision'), findsOneWidget);
      expect(find.text('Prayer times'), findsOneWidget);
    });

    testWidgets('load error shows Retry and recovers', (tester) async {
      final store = FakeNotesStore([
        Note(
          id: 1,
          title: 'Loaded later',
          body: '',
          updatedAt: DateTime(2026, 12, 17),
        ),
      ])..failLoad = true;
      await tester.pumpWidget(MaterialApp(home: NotesScreen(store: store)));
      await tester.pumpAndSettle();

      expect(find.textContaining('Could not load notes.'), findsOneWidget);

      store.failLoad = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Loaded later'), findsOneWidget);
    });
  });
}
