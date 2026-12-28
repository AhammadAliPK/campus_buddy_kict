# Week 12 exercise: guard the data

If a student signs in on a second phone, the login works but their notes are not there. Firebase only stores the account, and the notes are in SQLite on the first phone. Sharing one phone is also a problem, because the notes table doesn't save who wrote each note, so two accounts on the same phone would see the same notes.

The easy fix is to add a `user_id` column with the Firebase uid and use `WHERE user_id = ?` in every query. This still works offline, but the notes still don't move to a new phone. For that I would move them to Firestore under `users/{uid}/notes`, with a rule that only the owner can read and write them. The downside is that the app then depends on Google, it can cost money with more users, and editing the same note offline on two phones can clash. I would still pick Firestore for Campus Buddy, since students expect their notes to be there when they change phones.
