import 'dart:convert';                                // gives jsonDecode() to turn text → map. for example, '{"a":1}' → {'a': 1}
import 'package:http/http.dart' as http;              // gives http.get() to ask a server for data. for example, http.get('https://api.aladhan.com/v1/timingsByCity?city=Kuala%20Lumpur&country=Malaysia&method=8') → a response with prayer times
import 'package:campus_buddy_kict/models/prayer_times.dart';  //get the PrayerTimes model class so we can return a PrayerTimes object from fetchKlTimes()

class PrayerService {                                 // this is a "service" class: it fetches data from the internet and returns it in a usable format (PrayerTimes object)
  static const _baseUrl = 'https://api.aladhan.com/v1'; // it gets prayer times from this server. the underscore _ = private, not visible outside this file

  Future<PrayerTimes> fetchKlTimes() async {          // this function fetches prayer times for Kuala Lumpur from the internet and returns a PrayerTimes object. it is async because it waits for the server to respond
    final response = await http                       // 1. REQUEST: ask the server, WAIT
        .get(Uri.parse('$_baseUrl/timingsByCity'
            '?city=Kuala%20Lumpur&country=Malaysia&method=8'))  // this will get prayer times for Kuala Lumpur, Malaysia, using method 8 (Muslim World League), the most common method in Malaysia
        .timeout(const Duration(seconds: 10));        // give up after 10 s of waiting → error, not forever

    if (response.statusCode != 200) {                 // 2. CHECK: 200 = OK
      throw Exception('API error: ${response.statusCode}'); // if the server didn't respond with 200 OK, throw an error. this will be caught in prayer_times_screen.dart and show an error message
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>; // 3. DIG: text → map
    final data = body['data'] as Map<String, dynamic>;              //   open box "data" in the JSON. the JSON looks like this: {"code":200,"status":"OK","data":{"timings":{...},"date":{...}}}
    final timings = data['timings'] as Map<String, dynamic>;        //   open box "timings" in the JSON. it contains the prayer times, e.g. {"Fajr":"05:50 (MYT)","Sunrise":"07:10 (MYT)",...}
    final date = data['date'] as Map<String, dynamic>;              //   open box "date" in the JSON. it contains the date, e.g. {"readable":"28 Nov 2026","timestamp":"1761926400","gregorian":{...},"hijri":{...}}
    final gregorian = date['gregorian'] as Map<String, dynamic>;    //   open box "gregorian" in the JSON. it contains the gregorian date, e.g. {"date":"28-11-2026","format":"DD-MM-YYYY","day":"28","weekday":{"en":"Saturday"},"month":{"number":11,"en":"November"},"year":"2026","designation":{"abbreviated":"AD","expanded":"Anno Domini"}}
    return PrayerTimes.fromJson(
        timings, gregorian['date'] as String? ?? '');  // 4. RETURN: build a PrayerTimes object from the JSON data and return it. if the gregorian date is missing, return an empty string instead of crashing
  }
}