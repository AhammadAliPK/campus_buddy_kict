# Week 12 — Exercise in class: Guard the data

**Question.** Our notes are SQLite (device-local), the account is Firebase (cloud). A student signs
in on a second phone — what happens to their notes? Sketch how you would attach notes to accounts
(change the table? move to Firestore? trade-offs?).

**Answer.**

On the second phone the student signs in successfully, but the Notes tab is empty: the account lives
in Firebase, while the notes live only in the SQLite file inside the first phone, so nothing links
the two. Simply adding a `uid` column to the `notes` table (filled from
`FirebaseAuth.instance.currentUser!.uid`) would keep different users' notes apart on one shared
phone, but it still would not move any notes to another device. To make notes follow the account,
I would store them in Firestore under `users/{uid}/notes`, protected by a security rule that lets a
signed-in user read and write only their own `uid` path. The trade-offs: Firestore needs a network
connection for the first sync, adds cost as usage grows, and ties the data to Google's platform
(vendor lock-in), while SQLite is free, fast and works fully offline but stays on one phone. A
practical middle ground is to keep SQLite as the local cache and sync it to Firestore whenever the
user is online.
