# Week 11 exercise: migrations on paper

The task: add `pinned INTEGER NOT NULL DEFAULT 0` to the notes table.

**(a) Fresh install (onCreate)**

```sql
CREATE TABLE notes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  pinned INTEGER NOT NULL DEFAULT 0
)
```

**(b) Existing install (version: 2)**

```dart
onUpgrade: (db, oldVersion, newVersion) async {
  if (oldVersion < 2) {
    await db.execute(
      'ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0',
    );
  }
},
```

The old notes stay and just get `pinned = 0`. The DEFAULT has to be there, because SQLite won't add a NOT NULL column to rows that already exist without a value to put in it.

**(c) Why not just delete the old data?**

The notes are only saved on that phone, so if an update deletes them the user loses their work and can't get it back.

*Note: my app is already on version 2, because I used that for the profile and courses tables (see `lib/services/notes_db.dart`). If I really added `pinned`, it would be version 3 with `if (oldVersion < 3)`.*
