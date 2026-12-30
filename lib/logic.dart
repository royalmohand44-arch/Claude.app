import 'dart:math' as math;

const double rad = math.pi / 180;

String pd(int n) => n.toString().padLeft(2, '0');

String ar(Object n) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().replaceAllMapped(
    RegExp(r'\d'),
    (m) => d[int.parse(m[0]!)],
  );
}

final RegExp _marks = RegExp('[\u064B-\u0652\u0670\u0640]');
final RegExp _alef = RegExp('[أإآٱ]');

String norm(String s) => s
    .replaceAll(_marks, '')
    .replaceAll(_alef, 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

// ---------------------------------------------------------------- cities

const double egyptTz = -99.0;

class City {
  final String id, name;
  final double lat, lng, tz;
  const City(this.id, this.name, this.lat, this.lng, this.tz);
}

const cities = <City>[
  City('cairo', 'القاهرة', 30.0444, 31.2357, egyptTz),
  City('alex', 'الإسكندرية', 31.2001, 29.9187, egyptTz),
  City('aswan', 'أسوان', 24.0889, 32.8998, egyptTz),
  City('makkah', 'مكة المكرمة', 21.3891, 39.8579, 3.0),
  City('madinah', 'المدينة المنورة', 24.4672, 39.6111, 3.0),
  City('riyadh', 'الرياض', 24.7136, 46.6753, 3.0),
  City('dubai', 'دبي', 25.2048, 55.2708, 4.0),
  City('amman', 'عمّان', 31.9454, 35.9284, 3.0),
  City('istanbul', 'إسطنبول', 41.0082, 28.9784, 3.0),
];

class Method {
  final String id, name;
  final double fajr;
  final double? isha; // null = 90 minutes after Maghrib
  final int api; // Aladhan method id
  const Method(this.id, this.name, this.fajr, this.isha, this.api);
}

const methods = <Method>[
  Method('egy', 'الهيئة المصرية العامة للمساحة', 19.5, 17.5, 5),
  Method('mwl', 'رابطة العالم الإسلامي', 18, 17, 3),
  Method('umm', 'أم القرى', 18.5, null, 4),
  Method('gulf', 'منطقة الخليج', 19.5, null, 8),
  Method('isna', 'أمريكا الشمالية', 15, 15, 2),
];

const prayerKeys = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
const prayerNames = ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];

int _lastWeekday(int y, int mo, int weekday) {
  final last = DateTime.utc(y, mo + 1, 0);
  return last.day - ((last.weekday - weekday + 7) % 7);
}

/// Egypt summer time: last Friday of April to last Thursday of October.
bool egyptDst(int y, int mo, int d) {
  final s = _lastWeekday(y, 4, DateTime.friday);
  final e = _lastWeekday(y, 10, DateTime.thursday);
  final v = mo * 100 + d;
  return v >= 400 + s && v <= 1000 + e;
}

double tzOf(City c, DateTime utcNow) {
  if (c.tz != egyptTz) return c.tz;
  return egyptDst(utcNow.year, utcNow.month, utcNow.day) ? 3.0 : 2.0;
}

// ---------------------------------------------------------------- astronomy

double _sin(double x) => math.sin(x * rad);
double _cos(double x) => math.cos(x * rad);
double _tan(double x) => math.tan(x * rad);
double _asin(double x) => math.asin(x) / rad;
double _acos(double x) => math.acos(x.clamp(-1.0, 1.0).toDouble()) / rad;
double fx(double a, double b) => a - b * (a / b).floorToDouble();

/// Returns [declination, equation of time].
List<double> _sun(double j) {
  final d = j - 2451545;
  final g = fx(357.529 + .98560028 * d, 360);
  final q = fx(280.459 + .98564736 * d, 360);
  final l = fx(q + 1.915 * _sin(g) + .02 * _sin(2 * g), 360);
  final e = 23.439 - 3.6e-7 * d;
  final ra = fx(math.atan2(_cos(e) * _sin(l), _cos(l)) / rad / 15, 24);
  return [_asin(_sin(e) * _sin(l)), q / 15 - ra];
}

Map<String, double> prayerTimes(
  double lat,
  double lng,
  double tz,
  double fajrAngle,
  double? ishaAngle,
  int y0,
  int m0,
  int d0,
) {
  var y = y0, mo = m0;
  if (mo <= 2) {
    y--;
    mo += 12;
  }
  final a = (y / 100).floor();
  final jd =
      (365.25 * (y + 4716)).floor() +
      (30.6001 * (mo + 1)).floor() +
      d0 +
      2 -
      a +
      (a / 4).floor() -
      1524.5 -
      lng / 360;
  double mid(double t) => fx(12 - _sun(jd + t)[1], 24);
  double sat(double angle, double t, bool ccw) {
    final dc = _sun(jd + t)[0];
    final c = (-_sin(angle) - _sin(dc) * _sin(lat)) / (_cos(dc) * _cos(lat));
    return mid(t) + (ccw ? -1 : 1) * _acos(c) / 15;
  }

  final t = <String, double>{
    'Fajr': sat(fajrAngle, 5 / 24, true),
    'Sunrise': sat(.833, .25, true),
    'Dhuhr': mid(.5),
    'Maghrib': sat(.833, .75, false),
  };
  final dc = _sun(jd + 13 / 24)[0];
  t['Asr'] = sat(
    -math.atan(1 / (1 + _tan((lat - dc).abs()))) / rad,
    13 / 24,
    false,
  );
  t['Isha'] = ishaAngle == null
      ? t['Maghrib']! + 1.5
      : sat(ishaAngle, .75, false);
  return t.map((k, v) => MapEntry(k, v + tz - lng / 15));
}

Map<String, double> computeTimes(
  City c,
  Method m,
  int y,
  int mo,
  int d,
  double tz,
) => prayerTimes(c.lat, c.lng, tz, m.fajr, m.isha, y, mo, d);

/// Local date [y, m, d] in a zone with the given UTC offset.
List<int> localDate(double tz) {
  final n = DateTime.now().toUtc().add(Duration(minutes: (tz * 60).round()));
  return [n.year, n.month, n.day];
}

double localHours(double tz) {
  final n = DateTime.now().toUtc();
  return fx(n.hour + n.minute / 60 + n.second / 3600 + tz, 24);
}

class NextInfo {
  final int index, seconds;
  final double progress;
  const NextInfo(this.index, this.seconds, this.progress);
}

NextInfo nextPrayer(Map<String, double> t, double now) {
  final v = [for (final k in prayerKeys) t[k]!];
  var i = v.indexWhere((x) => x > now);
  double nx, pv;
  if (i < 0) {
    i = 0;
    nx = v[0] + 24;
    pv = v[5];
  } else {
    nx = v[i];
    pv = i > 0 ? v[i - 1] : v[5] - 24;
  }
  final s = math.max(0, ((nx - now) * 3600).round());
  final p = ((now - pv) / (nx - pv)).clamp(0.0, 1.0).toDouble();
  return NextInfo(i, s, p);
}

String fmt12(double t) {
  t = fx(t, 24);
  var h = t.floor();
  var mi = ((t - h) * 60).round();
  if (mi == 60) {
    mi = 0;
    h++;
  }
  h %= 24;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '${ar(h12)}:${ar(pd(mi))} ${h >= 12 ? 'م' : 'ص'}';
}

double qibla(double lat, double lng) {
  final p = 21.4225 * rad, l = lat * rad, d = (39.8262 - lng) * rad;
  final a =
      math.atan2(
        math.sin(d),
        math.cos(l) * math.tan(p) - math.sin(l) * math.cos(d),
      ) /
      rad;
  return fx(a, 360);
}

// ---------------------------------------------------------------- dates

const hijriMonths = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];
const gregMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
const weekDays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

int _fl(num a, num b) => (a / b).floor();

/// Tabular (civil) Hijri date, returns [year, month, day].
List<int> toHijri(int y, int m, int d) {
  final a = _fl(14 - m, 12);
  final yy = y + 4800 - a;
  final mm = m + 12 * a - 3;
  final jdn =
      d +
      _fl(153 * mm + 2, 5) +
      365 * yy +
      _fl(yy, 4) -
      _fl(yy, 100) +
      _fl(yy, 400) -
      32045;
  var l = jdn - 1948440 + 10632;
  final n = _fl(l - 1, 10631);
  l = l - 10631 * n + 354;
  final j =
      _fl(10985 - l, 5316) * _fl(50 * l, 17719) +
      _fl(l, 5670) * _fl(43 * l, 15238);
  l =
      l -
      _fl(30 - j, 15) * _fl(17719 * j, 50) -
      _fl(j, 16) * _fl(15238 * j, 43) +
      29;
  final mo = _fl(24 * l, 709);
  final day = l - _fl(709 * mo, 24);
  return [30 * n + j - 30, mo, day];
}

String hijriText(int y, int m, int d) {
  final h = toHijri(y, m, d);
  return '${ar(h[2])} ${hijriMonths[h[1] - 1]} ${ar(h[0])} هـ';
}

String gregText(int y, int m, int d) {
  final wd = DateTime.utc(y, m, d).weekday;
  return '${weekDays[wd - 1]} ${ar(d)} ${gregMonths[m - 1]} ${ar(y)}';
}

// ---------------------------------------------------------------- Mushaf layout

class Word {
  final String t, k;
  final double w;
  final bool mark;
  const Word(this.t, this.k, this.w, this.mark);
}

/// type 0 = sura banner, 1 = basmala, 2 = text line.
class PageRow {
  final int type;
  final String text;
  final List<Word> words;
  final bool center;
  const PageRow(this.type, this.text, this.words, this.center);
}

final RegExp _diacritics = RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED]');
double wordWeight(String w) => w.replaceAll(_diacritics, '').length + .6;

List<List<Word>> splitWords(List<Word> ws, int n) {
  final total = ws.fold<double>(0, (a, w) => a + w.w);
  final out = <List<Word>>[];
  var i = 0;
  var c = 0.0;
  for (var k = 1; k <= n; k++) {
    final ln = <Word>[];
    while (i < ws.length &&
        (k == n ||
            ln.isEmpty ||
            ws[i].mark ||
            c + ws[i].w / 2 <= total * k / n)) {
      ln.add(ws[i]);
      c += ws[i].w;
      i++;
    }
    out.add(ln);
  }
  return out;
}

class _Seg {
  final int head;
  final List<List<dynamic>> rows = [];
  _Seg(this.head);
}

const basmala = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

/// [rows]: ayat of one page, each [sura, aya, text, lineStart, lineEnd].
/// [surahs]: each [id, name, ayahCount, firstPage, type].
List<PageRow> buildPage(List<dynamic> rows, List<dynamic> surahs) {
  final segs = <_Seg>[];
  for (final r0 in rows) {
    final r = r0 as List<dynamic>;
    if (r[1] == 1 || segs.isEmpty) segs.add(_Seg(r[1] == 1 ? r[0] as int : 0));
    segs.last.rows.add(r);
  }
  final out = <PageRow>[];
  for (final sg in segs) {
    if (sg.head > 0) {
      final name = (surahs[sg.head - 1] as List<dynamic>)[1];
      out.add(PageRow(0, 'سورة $name', const [], true));
      if (sg.head != 1 && sg.head != 9)
        out.add(const PageRow(1, basmala, [], true));
    }
    final ws = <Word>[];
    for (final r in sg.rows) {
      final k = '${r[0]}:${r[1]}';
      for (final w in (r[2] as String).split(' ')) {
        if (w.isNotEmpty) ws.add(Word(w, k, wordWeight(w), false));
      }
      ws.add(Word('﴿${ar(r[1])}﴾', k, 3, true));
    }
    final first = sg.rows.first, last = sg.rows.last;
    final lastEnd = last[4] as int;
    final le = lastEnd < (last[3] as int) ? 15 : lastEnd;
    final n = math.max(1, math.min(ws.length, le - (first[3] as int) + 1));
    final lines = splitWords(ws, n);
    final lastSura = surahs[(last[0] as int) - 1] as List<dynamic>;
    final ends = last[1] == lastSura[2];
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].isNotEmpty) {
        out.add(PageRow(2, '', lines[i], ends && i == lines.length - 1));
      }
    }
  }
  return out;
}
