import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'logic.dart';

class Data {
  static late List<dynamic> pages, juz, surahs, azkar, names, reciters;
  static late Map<String, dynamic> meta;
  static final Map<String, List<List<dynamic>>> azkarCats = {};
  static final Map<String, dynamic> _cache = {};
  static List<List<dynamic>>? _short;

  static Future<void> init() async {
    final c = jsonDecode(
      await rootBundle.loadString('assets/data/core.json'),
    ) as Map<String, dynamic>;
    pages = c['P'] as List<dynamic>;
    juz = c['J'] as List<dynamic>;
    surahs = c['S'] as List<dynamic>;
    azkar = c['A'] as List<dynamic>;
    names = c['N'] as List<dynamic>;
    reciters = c['R'] as List<dynamic>;
    meta = c['meta'] as Map<String, dynamic>;
    for (final x in azkar) {
      final z = x as List<dynamic>;
      (azkarCats[z[0] as String] ??= []).add(z);
    }
  }

  static String suraName(int s) =>
      (surahs[s - 1] as List<dynamic>)[1] as String;

  /// Lazily loads assets/data/<kind>/<i>.json
  static Future<dynamic> file(String kind, int i) async {
    final k = '$kind/$i';
    if (_cache.containsKey(k)) return _cache[k];
    final v = jsonDecode(await rootBundle.loadString('assets/data/$k.json'));
    _cache[k] = v;
    return v;
  }

  /// A short ayah, the same all day long: [sura, aya, text, ...].
  static List<dynamic> dailyAyah() {
    if (_short == null) {
      final out = <List<dynamic>>[];
      for (final p in pages) {
        for (final r in p as List<dynamic>) {
          final row = r as List<dynamic>;
          if (row[2].toString().length < 100) out.add(row);
        }
      }
      _short = out;
    }
    final s = _short!;
    return s[(DateTime.now().millisecondsSinceEpoch ~/ 86400000) % s.length];
  }
}

Future<dynamic> getJson(String url) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final rq = await c.getUrl(Uri.parse(url));
    final rs = await rq.close().timeout(const Duration(seconds: 12));
    final body = await rs.transform(utf8.decoder).join();
    return jsonDecode(body);
  } finally {
    c.close();
  }
}

class Settings {
  static late SharedPreferences _p;
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(
    ThemeMode.system,
  );
  static int reciter = 0;

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    final t = _p.getString('theme');
    themeMode.value = t == 'dark'
        ? ThemeMode.dark
        : t == 'light'
        ? ThemeMode.light
        : ThemeMode.system;
    Prayer.city = cities.firstWhere(
      (c) => c.id == _p.getString('city'),
      orElse: () => cities.first,
    );
    Prayer.method = methods.firstWhere(
      (m) => m.id == _p.getString('method'),
      orElse: () => methods.first,
    );
    final def = Data.reciters.indexWhere(
      (r) => (r as List<dynamic>)[0].toString().contains('العفاسي'),
    );
    reciter = _p.getInt('reciter') ?? math.max(0, def);
  }

  static int get lastPage => _p.getInt('page') ?? 1;
  static void saveLastPage(int v) {
    _p.setInt('page', v);
  }

  static int get tasbih => _p.getInt('tasbih') ?? 0;
  static void saveTasbih(int v) {
    _p.setInt('tasbih', v);
  }

  static void saveReciter(int v) {
    reciter = v;
    _p.setInt('reciter', v);
  }

  static void savePrayer() {
    _p.setString('city', Prayer.city.id);
    _p.setString('method', Prayer.method.id);
  }

  static void toggleTheme(bool currentlyDark) {
    final next = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    themeMode.value = next;
    _p.setString('theme', next == ThemeMode.dark ? 'dark' : 'light');
  }
}

/// Prayer times for the selected city: local calculation, replaced by the
/// Aladhan API result when it can be fetched.
class Prayer {
  static City city = cities.first;
  static Method method = methods.first;
  static Map<String, double>? _live;
  static String _liveKey = '';
  static String? liveHijri;

  static double get tz => tzOf(city, DateTime.now().toUtc());

  static String get _key {
    final d = localDate(tz);
    return '${city.id}|${method.id}|${d[0]}-${d[1]}-${d[2]}';
  }

  static bool get isLive => _live != null && _liveKey == _key;

  static Map<String, double> times() {
    if (isLive) return _live!;
    final d = localDate(tz);
    return computeTimes(city, method, d[0], d[1], d[2], tz);
  }

  static String hijri() {
    if (isLive && liveHijri != null) return liveHijri!;
    final d = localDate(tz);
    return hijriText(d[0], d[1], d[2]);
  }

  /// Returns true when new live data replaced the local calculation.
  static Future<bool> fetchLive() async {
    final k = _key;
    if (_liveKey == k) return false;
    _liveKey = k;
    _live = null;
    try {
      final j = await getJson(
        'https://api.aladhan.com/v1/timings'
        '?latitude=${city.lat}&longitude=${city.lng}&method=${method.api}',
      );
      final t = j['data']['timings'] as Map<String, dynamic>;
      final out = <String, double>{};
      for (final key in prayerKeys) {
        final m = RegExp(r'(\d+):(\d+)').firstMatch(t[key].toString())!;
        out[key] = int.parse(m.group(1)!) + int.parse(m.group(2)!) / 60;
      }
      final h = j['data']['date']['hijri'];
      liveHijri = '${ar(h['day'])} ${h['month']['ar']} ${ar(h['year'])} هـ';
      _live = out;
      return true;
    } catch (_) {
      return false;
    }
  }
}

final AudioPlayer player = AudioPlayer();

Future<void> playAyah(int s, int a) async {
  final base = (Data.reciters[Settings.reciter] as List<dynamic>)[1] as String;
  try {
    await player.stop();
    await player.play(
      UrlSource(
        '$base${s.toString().padLeft(3, '0')}${a.toString().padLeft(3, '0')}.mp3',
      ),
    );
  } catch (_) {}
}
