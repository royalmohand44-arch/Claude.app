import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'azkar.dart';
import 'common.dart';
import 'data.dart';
import 'logic.dart';
import 'quran.dart';

class OrbitPainter extends CustomPainter {
  final double rot, prog;
  OrbitPainter(this.rot, this.prog);

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final dash = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const n = 90;
    final ring = Rect.fromCircle(center: c, radius: s.width * .47);
    for (var i = 0; i < n; i++) {
      canvas.drawArc(
        ring,
        rot + i * 2 * math.pi / n,
        math.pi / n * .8,
        false,
        dash,
      );
    }
    final r = Rect.fromCircle(center: c, radius: s.width * .27);
    canvas.drawArc(
      r,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = const Color(0x33FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawArc(
      r,
      -math.pi / 2,
      2 * math.pi * prog,
      false,
      Paint()
        ..color = kLime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(OrbitPainter old) => old.rot != rot || old.prog != prog;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rot;
  Timer? _timer;
  int _tasbih = Settings.tasbih;

  @override
  void initState() {
    super.initState();
    _rot = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 90),
    )..repeat();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    Prayer.fetchLive().then((updated) {
      if (updated && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _rot.dispose();
    super.dispose();
  }

  void _push(Widget w) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
  }

  Widget _pill(int i, Map<String, double> t, bool on) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? kLime : const Color(0x24FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: on ? kLime : const Color(0x61FFFFFF)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            prayerNames[i],
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: on ? const Color(0xFF14210A) : Colors.white,
            ),
          ),
          Text(
            fmt12(t[prayerKeys[i]]!),
            style: TextStyle(
              fontSize: 11,
              color: on ? const Color(0xFF14210A) : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _orbit(double s, Map<String, double> t, NextInfo nx) {
    final pw = s * .27, ph = pw * .55, r = s * .44;
    final sec = nx.seconds;
    final cd = '${pd(sec ~/ 3600)}:${pd(sec % 3600 ~/ 60)}:${pd(sec % 60)}';
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _rot,
            builder: (context, child) => CustomPaint(
              painter: OrbitPainter(_rot.value * 2 * math.pi, nx.progress),
            ),
          ),
        ),
        for (var i = 0; i < 6; i++)
          Positioned(
            left: s / 2 + r * math.cos(-math.pi / 2 + i * math.pi / 3) - pw / 2,
            top: s / 2 + r * math.sin(-math.pi / 2 + i * math.pi / 3) - ph / 2,
            width: pw,
            height: ph,
            child: _pill(i, t, nx.index == i),
          ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(s * .27),
            child: Container(
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: Alignment(-.3, -.45),
                  colors: [Color(0xFFFFC38A), kOrange, Color(0xFF8F3510)],
                  stops: [0, .55, 1],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x59000000),
                    blurRadius: 30,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    prayerNames[nx.index],
                    style: const TextStyle(
                      fontFamily: 'Lalezar',
                      fontSize: 24,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    ar(cd),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = Prayer.times();
    final nx = nextPrayer(t, localHours(Prayer.tz));
    final orb = math.min(MediaQuery.of(context).size.width - 48, 380.0);
    final ay = Data.dailyAyah();
    final words = (ay[2] as String).split(' ');
    final k = math.max(0, words.length - 3);
    final az = DateTime.now().hour < 15 ? 'أذكار الصباح' : 'أذكار المساء';
    final azCat = Data.azkarCats.containsKey(az)
        ? az
        : Data.azkarCats.keys.first;

    final hero = Container(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: dark
              ? const [Color(0xFF0F1B5C), Color(0xFF3341C0)]
              : const [Color(0xFF0B3D24), Color(0xFF1F8A3C)],
        ),
      ),
      child: Column(
        children: [
          Transform.rotate(
            angle: -0.05,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: kOrange,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'الصلاة القادمة',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'ابــدأ يومك بذكــر الله',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lalezar',
              fontSize: 34,
              height: 1.3,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(width: orb, height: orb, child: _orbit(orb, t, nx)),
          const SizedBox(height: 6),
          Text(
            '${Prayer.city.name} — ${Prayer.hijri()}',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );

    final message = Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF04460F), Color(0xFF0B8F1E)],
        ),
      ),
      child: Column(
        children: [
          const Text(
            'آيــة اليوم',
            style: TextStyle(
              fontFamily: 'Lalezar',
              fontSize: 30,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
                decoration: BoxDecoration(
                  color: const Color(0x14FFFFFF),
                  border: Border.all(
                    color: const Color(0xFF6FD81F),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: quranStyle(24, color: Colors.white),
                        children: [
                          TextSpan(text: '${words.take(k).join(' ')} '),
                          TextSpan(
                            text: words.skip(k).join(' '),
                            style: const TextStyle(
                              backgroundColor: Color(0xFF3FA81F),
                            ),
                          ),
                          TextSpan(
                            text: ' ﴿${ar(ay[1])}﴾',
                            style: const TextStyle(color: kLime),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'سورة ${Data.suraName(ay[0] as int)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: -16,
                right: 18,
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF7ED321),
                  ),
                  child: const Text(
                    '”',
                    style: TextStyle(
                      fontSize: 26,
                      height: 1.3,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0B3D0B),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final tiles = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Capsule(
            title: 'تابع القراءة',
            sub: 'صفحة ${ar(Settings.lastPage)}',
            onTap: () => _push(MushafScreen(start: Settings.lastPage)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Capsule(
            title: az,
            sub: 'اقرأ واعدّ',
            onTap: () => _push(AzkarDetail(cat: azCat)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Capsule(
            title: ar(_tasbih),
            sub: 'سبّح — اضغط للعدّ',
            onTap: () {
              setState(() => _tasbih++);
              Settings.saveTasbih(_tasbih);
              HapticFeedback.lightImpact();
            },
            onLong: () {
              setState(() => _tasbih = 0);
              Settings.saveTasbih(0);
            },
          ),
        ),
      ],
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        hero,
        const SizedBox(height: 16),
        message,
        const SizedBox(height: 16),
        tiles,
      ],
    );
  }
}

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _live();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _live() {
    Prayer.fetchLive().then((updated) {
      if (updated && mounted) setState(() {});
    });
  }

  Widget _drop<T>(
    T value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: panel(context, r: 14),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items,
          onChanged: onChanged,
          dropdownColor: Theme.of(context).colorScheme.surface,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Prayer.times();
    final nx = nextPrayer(t, localHours(Prayer.tz));
    final d = localDate(Prayer.tz);
    final sec = nx.seconds;
    final cd = '${pd(sec ~/ 3600)}:${pd(sec % 3600 ~/ 60)}:${pd(sec % 60)}';
    final muted = TextStyle(color: cs.onSurface.withAlpha(170), fontSize: 14);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Heading('مواقيــت الصلاة'),
        Text('${gregText(d[0], d[1], d[2])} — ${Prayer.hijri()}', style: muted),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _drop<String>(
                Prayer.city.id,
                [
                  for (final c in cities)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                (v) {
                  if (v == null) return;
                  setState(
                    () => Prayer.city = cities.firstWhere((c) => c.id == v),
                  );
                  Settings.savePrayer();
                  _live();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _drop<String>(
                Prayer.method.id,
                [
                  for (final m in methods)
                    DropdownMenuItem(
                      value: m.id,
                      child: Text(m.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                (v) {
                  if (v == null) return;
                  setState(
                    () => Prayer.method = methods.firstWhere((m) => m.id == v),
                  );
                  Settings.savePrayer();
                  _live();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Transform.rotate(
              angle: -0.05,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: kOrange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'الصلاة القادمة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${prayerNames[nx.index]} بعد ${ar(cd)}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.15,
          children: [
            for (var i = 0; i < 6; i++)
              Capsule(
                title: prayerNames[i],
                sub: fmt12(t[prayerKeys[i]]!),
                on: nx.index == i,
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'اتجاه القبلة من ${Prayer.city.name}: ${ar(qibla(Prayer.city.lat, Prayer.city.lng).round())}° '
          'من الشمال مع عقارب الساعة.',
          style: muted,
        ),
        Text(
          'المصدر: ${Prayer.isLive ? 'Aladhan API (مباشر)' : 'حساب محلي على جهازك'}',
          style: muted,
        ),
      ],
    );
  }
}
