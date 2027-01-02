# Week 11 in-class exercise — Migrations on paper

Task: add `pinned INTEGER NOT NULL DEFAULT 0` to the `notes` table.

## (a) New `CREATE TABLE` for fresh installs

```sql
CREATE TABLE notes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  pinned INTEGER NOT NULL DEFAULT 0
)
```

## (b) `onUpgrade` for `version: 2` — adds the column, keeps every note

```dart
return openDatabase(
  p.join(dbFolder, 'campus_buddy_kict.db'),
  version: 2,                        // was 1
  onCreate: (db, version) async {
    // Fresh install: create the NEW schema directly (the CREATE TABLE in (a)).
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        pinned INTEGER NOT NULL DEFAULT 0
      )
    ''');
    // ... profile table as before ...
  },
  onUpgrade: (db, oldVersion, newVersion) async {
    // Existing install on version 1: change the table in place.
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0');
    }
  },
);
```

`onCreate` runs only when there is no database file; `onUpgrade` runs only when
an existing file has a lower version. So a fresh install gets (a), and an
upgrading user keeps all their notes, each with `pinned = 0`. The `NOT NULL`
column can be added because it has a `DEFAULT` — SQLite fills it in for the
rows that already exist. Checking `oldVersion < 2` (not `== 1`) means later
upgrades (3, 4, ...) can each add their own `if` block and still run in order.

Verified with SQLite: a row inserted before the `ALTER TABLE` is still there
afterwards, as `(1, 'Books', 'Buy 2', '2027-01-02T10:00:00', 0)`.

## (c) Why deleting users' data during an upgrade is unacceptable

The notes belong to the user and often exist nowhere else, so wiping them on an
app update destroys work they trusted the app to keep, without warning or
consent, for an update they never asked for.
