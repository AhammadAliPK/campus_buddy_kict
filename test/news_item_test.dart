import 'package:flutter_test/flutter_test.dart';
import 'package:campus_buddy_kict/models/news_item.dart';

void main() {
  test('NewsItem.fromJson reads every field', () {
    final n = NewsItem.fromJson({
      'id': 1,
      'title': 'Career Fair',
      'body': 'Bring your CV',
      'author': 'KICT Admin',
      'createdAt': '2026-10-12T09:00:00Z',
    });
    expect(n.id, 1);
    expect(n.title, 'Career Fair');
    expect(n.body, 'Bring your CV');
    expect(n.author, 'KICT Admin');
    expect(n.createdAt, DateTime.utc(2026, 10, 12, 9));
  });

  test('NewsItem.fromJson falls back when optional fields are missing', () {
    final n = NewsItem.fromJson({'id': 2, 'title': 'Bare'});
    expect(n.body, '');
    expect(n.author, 'Admin');
  });
}
