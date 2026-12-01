# Week 8 exercise — model a second endpoint

Endpoint: `GET /v1/hijriCalendarByCity/{hijriYear}/{hijriMonth}?city=Kuala%20Lumpur&country=Malaysia&method=8`

It gives a whole month, so `data` is a **list** with one item per day. I looked at the JSON first (from `/1448/6`). One day's `gregorian` part looks like this (only the fields I need):

```json
"gregorian": {
  "date": "11-11-2026",
  "weekday": { "en": "Wednesday" },
  "month": { "number": 11, "en": "November" },
  "year": "2026"
}
```

So `date` and `year` are plain strings, but `weekday` and `month` are maps, and the English name is inside `en`.

## My fromJson factory (one day's gregorian part)

```dart
class GregorianDay {
  final String date, weekday, month, year;

  const GregorianDay({
    required this.date,
    required this.weekday,
    required this.month,
    required this.year,
  });

  factory GregorianDay.fromJson(Map<String, dynamic> json) {
    final weekdayJson = json['weekday'] as Map<String, dynamic>?;
    final monthJson = json['month'] as Map<String, dynamic>?;
    return GregorianDay(
      date: json['date'] as String? ?? '—',
      weekday: weekdayJson?['en'] as String? ?? '—',
      month: monthJson?['en'] as String? ?? '—',
      year: json['year'] as String? ?? '—',
    );
  }
}
```

Reading one day from the whole response, one level at a time like the lab:

```dart
final body = jsonDecode(response.body) as Map<String, dynamic>;
final days = body['data'] as List<dynamic>;
final firstDay = days[0] as Map<String, dynamic>;
final date = firstDay['date'] as Map<String, dynamic>;
final day = GregorianDay.fromJson(date['gregorian'] as Map<String, dynamic>);
```

I tested it in Dart with the real JSON:
- real data: `Wednesday, 11-11-2026 (November 2026)`
- `weekday` removed: `—, 11-11-2026 (November 2026)`, so no crash

## Can it survive a missing weekday?

Yes. `as Map<String, dynamic>?` lets `weekdayJson` be null, `?['en']` only looks inside when it is not null, and `?? '—'` puts a dash instead, the same idea as `t()` in the lab. The version without the `?`, `(json['weekday'] as Map<String, dynamic>)['en'] as String`, crashed with `type 'Null' is not a subtype of type 'Map<String, dynamic>' in type cast` when I removed `weekday`, which is the error from the lab's troubleshooting table.
