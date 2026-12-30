import 'dart:convert';
import 'dart:io';

import '../lib/logic.dart';

void main() {
  final c = jsonDecode(
    File('assets/data/core.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final pages = c['P'] as List<dynamic>;
  final surahs = c['S'] as List<dynamic>;
  final t = computeTimes(cities[0], methods[3], 2026, 12, 29, 2.0);
  print(prayerKeys.map((k) => '$k ${fmt12(t[k]!)}').join(' | '));
  print(
    'hijri ${hijriText(2026, 12, 29)} | ${gregText(2026, 12, 29)} | qibla ${qibla(30.0444, 31.2357).toStringAsFixed(1)}',
  );
  print(
    'egypt dst 2026-07-01 ${egyptDst(2026, 7, 1)}, 2026-12-29 ${egyptDst(2026, 12, 29)}',
  );
  var odd = 0, total = 0;
  for (var p = 1; p <= 604; p++) {
    final rows = buildPage(pages[p - 1] as List<dynamic>, surahs);
    total += rows.length;
    if (rows.length < 7 || rows.length > 16) {
      odd++;
      if (odd < 6) print('page $p rows ${rows.length}');
    }
  }
  print('odd pages=$odd avg rows=${(total / 604).toStringAsFixed(2)}');
  for (final p in [1, 2, 3, 50, 604]) {
    final rows = buildPage(pages[p - 1] as List<dynamic>, surahs);
    print(
      'p$p: ${rows.map((r) => r.type == 2
          ? '${r.words.length}${r.center ? "c" : ""}'
          : r.type == 0
          ? "H"
          : "B").join(" ")}',
    );
  }
  final nx = nextPrayer(t, 13.0);
  print(
    'next idx ${nx.index} in ${nx.seconds}s progress ${nx.progress.toStringAsFixed(2)}',
  );
}
