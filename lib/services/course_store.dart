import 'package:campus_buddy_kict/models/course.dart';
import 'package:campus_buddy_kict/services/notes_db.dart';
import 'package:sqflite/sqflite.dart';

class CourseStore {
  const CourseStore();

  Future<List<Course>> load(List<Course> initialCourses) async {
    final db = await NotesDb.instance.database;
    return db.transaction((txn) async {
      final setup = await txn.query('course_setup');
      if (setup.isEmpty) {
        final batch = txn.batch();
        _insertCourses(batch, initialCourses);
        batch.insert('course_setup', {'id': 1});
        await batch.commit(noResult: true);
      }
      final rows = await txn.query('courses', orderBy: 'position');
      return rows.map(Course.fromRow).toList();
    });
  }

  Future<void> save(List<Course> courses) async {
    final db = await NotesDb.instance.database;
    final batch = db.batch();
    batch.delete('courses');
    _insertCourses(batch, courses);
    await batch.commit(noResult: true);
  }

  void _insertCourses(Batch batch, List<Course> courses) {
    for (var index = 0; index < courses.length; index++) {
      batch.insert('courses', {...courses[index].toRow(), 'position': index});
    }
  }
}
