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

Old notes stay where they are and get `pinned = 0`. The DEFAULT is required, because SQLite will not add a NOT NULL column to existing rows without one.

**(c) Why not just delete the old data?**

The notes exist only on that phone, so dropping the table during an update would destroy work the user has no other copy of.

*Note: my app is already on version 2, because I used it to add the profile and courses tables (see `lib/services/notes_db.dart`). In the real code this change would be version 3, with `if (oldVersion < 3)`.*
