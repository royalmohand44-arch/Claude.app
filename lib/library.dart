import 'dart:async';

import 'package:audioplayers/audioplayers.dart' show AssetSource;
import 'package:flutter/material.dart';

import 'azkar.dart';
import 'common.dart';
import 'data.dart';
import 'logic.dart';
import 'quran.dart';

typedef LibLoader = Future<List<List<String>>> Function(int page);

Widget libScaffold(String title, Widget body) {
  return Scaffold(
    appBar: AppBar(
      title: Text(
        title,
        style: const TextStyle(fontFamily: 'Lalezar', fontSize: 22),
      ),
    ),
    body: body,
  );
}

List<String> _pair(dynamic x) {
  final l = x as List<dynamic>;
  return [l[0].toString(), l[1].toString()];
}

/// A paged, searchable list of [title, body] entries.
class LibraryView extends StatefulWidget {
  final int pages;
  final LibLoader load;
  const LibraryView({super.key, required this.pages, required this.load});

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  int pg = 0;
  bool loading = true;
  String? err;
  String q = '';
  List<List<String>> items = [];

  @override
  void initState() {
    super.initState();
    _go(0);
  }

  Future<void> _go(int n) async {
    final p = n.clamp(0, widget.pages - 1).toInt();
    setState(() {
      pg = p;
      loading = true;
      err = null;
    });
    try {
      final r = await widget.load(p);
      if (!mounted) return;
      setState(() {
        items = r;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        items = [];
        loading = false;
        err = 'تعذّر تحميل هذا الجزء. تأكد من الاتصال بالإنترنت.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final nq = norm(q);
    final shown = [
      for (final x in items)
        if (q.isEmpty || norm('${x[0]} ${x[1]}').contains(nq)) x,
    ];
    Widget content;
    if (loading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (err != null) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(err!, textAlign: TextAlign.center),
        ),
      );
    } else if (shown.isEmpty) {
      content = const Center(child: Text('لا توجد نتائج.'));
    } else {
      content = ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        itemCount: shown.length,
        itemBuilder: (_, i) => FolderCard(
          tab: folderColors[i % 3],
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                shown[i][0],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.7,
                ),
              ),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(shown[i][1], style: quranStyle(20)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            onChanged: (v) => setState(() => q = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث في هذه الصفحة',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        Expanded(child: content),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              FilledButton(
                onPressed: pg > 0 ? () => _go(pg - 1) : null,
                child: const Text('السابقة'),
              ),
              Expanded(
                child: Text(
                  'صفحة ${ar(pg + 1)} من ${ar(widget.pages)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.onSurface.withAlpha(170)),
                ),
              ),
              FilledButton(
                onPressed: pg < widget.pages - 1 ? () => _go(pg + 1) : null,
                child: const Text('التالية'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  static const per = 20;
  static const books = {
    'hb': 'صحيح البخاري',
    'hm': 'صحيح مسلم',
    'ha': 'سنن أبي داود (مباشر)',
  };
  String book = 'hb';

  int get pages =>
      ((book == 'ha' ? 4419 : Data.meta[book] as int) / per).ceil();

  List<String> _fmt(List<dynamic> h) {
    final t = h[1].toString();
    return ['${ar(h[0])} — ${t.length > 110 ? t.substring(0, 110) : t}…', t];
  }

  Future<List<List<String>>> _load(int pg) async {
    final raw = <List<dynamic>>[];
    if (book == 'ha') {
      final j = await getJson(
        'https://hadis-api-id.vercel.app/hadith/abu-dawud?page=${pg + 1}&limit=$per',
      );
      for (final x in j['items'] as List<dynamic>) {
        raw.add([x['number'], x['arab']]);
      }
    } else {
      final c = await Data.file(book, (pg * per) ~/ 500) as List<dynamic>;
      final o = (pg * per) % 500;
      for (final x in c.skip(o).take(per)) {
        raw.add(x as List<dynamic>);
      }
    }
    return [for (final h in raw) _fmt(h)];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return libScaffold(
      'الأحاديث',
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: panel(context, r: 14),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: book,
                  isExpanded: true,
                  dropdownColor: cs.surface,
                  items: [
                    for (final e in books.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => book = v);
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: LibraryView(key: ValueKey(book), pages: pages, load: _load),
          ),
        ],
      ),
    );
  }
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  static const per = 20;

  @override
  Widget build(BuildContext context) {
    final total = Data.meta['hist'] as int;
    return libScaffold(
      'التاريخ الإسلامي',
      LibraryView(
        pages: (total / per).ceil(),
        load: (pg) async {
          final c = await Data.file('hist', (pg * per) ~/ 100) as List<dynamic>;
          final o = (pg * per) % 100;
          return [
            for (final x in c.skip(o).take(per))
              [
                '${(x as List<dynamic>)[0]}${x[1].toString().isEmpty ? '' : ' (${x[1]})'}',
                x[2].toString(),
              ],
          ];
        },
      ),
    );
  }
}

class UmrahScreen extends StatelessWidget {
  const UmrahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return libScaffold(
      'دليل العمرة',
      LibraryView(
        pages: 1,
        load: (_) async {
          final d = await Data.file('umrah', 0) as List<dynamic>;
          return [for (final x in d) _pair(x)];
        },
      ),
    );
  }
}

class SajdaScreen extends StatelessWidget {
  const SajdaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return libScaffold(
      'مواضع السجود',
      FutureBuilder<dynamic>(
        future: Data.file('sajda', 0),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final l = (snap.data as List<dynamic>?) ?? const <dynamic>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (var i = 0; i < l.length; i++)
                FolderCard(
                  tab: folderColors[i % 3],
                  onTap: () =>
                      openMushaf(context, (l[i] as List<dynamic>)[2] as int),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (l[i] as List<dynamic>)[0].toString(),
                              style: const TextStyle(
                                fontFamily: 'Lalezar',
                                fontSize: 21,
                              ),
                            ),
                            Text(
                              'آية ${ar((l[i] as List<dynamic>)[1])} — ص ${ar((l[i] as List<dynamic>)[2])} — '
                              '${(l[i] as List<dynamic>)[3] == true ? 'واجبة' : 'مستحبة'}',
                              style: TextStyle(
                                color: cs.onSurface.withAlpha(170),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class TvScreen extends StatelessWidget {
  const TvScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return libScaffold(
      'البث المباشر',
      FutureBuilder<dynamic>(
        future: Data.file('tv', 0),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final l = (snap.data as List<dynamic>?) ?? const <dynamic>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (var i = 0; i < l.length; i++)
                FolderCard(
                  tab: folderColors[i % 3],
                  onTap: () =>
                      openUrl('${(l[i] as Map<String, dynamic>)['url']}'),
                  child: Row(
                    children: [
                      const Icon(Icons.live_tv_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${(l[i] as Map<String, dynamic>)['name']}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const cats = [
    'التفسير',
    'العقيدة',
    'الحديث',
    'الفقه',
    'التاريخ',
    'اللغة العربية',
  ];
  int stage = 0, qi = 0, score = 0, picked = -1, topicIdx = 0;
  bool loading = false, failed = false;
  List<dynamic> topics = [], questions = [], opts = [];

  Future<void> _cat(int id) async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final d = await Data.file('quiz', id) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        topics = d;
        stage = 1;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        failed = true;
      });
    }
  }

  void _shuffle() {
    final q = questions[qi] as List<dynamic>;
    opts = List<dynamic>.from(q[1] as List<dynamic>)..shuffle();
  }

  void _level(int l) {
    final t = topics[topicIdx] as List<dynamic>;
    final lv = (t[1] as List<dynamic>)[l] as List<dynamic>;
    if (lv.isEmpty) return;
    setState(() {
      questions = lv;
      qi = 0;
      score = 0;
      picked = -1;
      stage = 3;
      _shuffle();
    });
  }

  void _pick(int k) {
    if (picked >= 0) return;
    final ok = ((opts[k] as List<dynamic>)[1] as int) == 1;
    setState(() {
      picked = k;
      if (ok) score++;
    });
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() {
        qi++;
        picked = -1;
        if (qi >= questions.length) {
          stage = 4;
        } else {
          _shuffle();
        }
      });
    });
  }

  Widget _opt(int k) {
    final cs = Theme.of(context).colorScheme;
    final o = opts[k] as List<dynamic>;
    final correct = (o[1] as int) == 1;
    Color? bg;
    Color? fg;
    if (picked >= 0) {
      if (correct) {
        bg = kLime;
        fg = const Color(0xFF14210A);
      } else if (k == picked) {
        bg = const Color(0xFFD9534F);
        fg = Colors.white;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: bg ?? cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: cs.outlineVariant),
        ),
        child: InkWell(
          onTap: () => _pick(k),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                o[0].toString(),
                style: TextStyle(fontSize: 17, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    final cs = Theme.of(context).colorScheme;
    final muted = TextStyle(color: cs.onSurface.withAlpha(170), fontSize: 14);
    if (stage == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('اختر القسم لتبدأ', style: muted),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < cats.length; i++)
                ActionChip(label: Text(cats[i]), onPressed: () => _cat(i + 1)),
            ],
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: LinearProgressIndicator(),
            ),
          if (failed)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text('بيانات هذا القسم غير متاحة.', style: muted),
            ),
        ],
      );
    }
    if (stage == 1) {
      return Column(
        children: [
          for (var i = 0; i < topics.length; i++)
            FolderCard(
              tab: folderColors[i % 3],
              onTap: () => setState(() {
                topicIdx = i;
                stage = 2;
              }),
              child: Text(
                (topics[i] as List<dynamic>)[0].toString(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      );
    }
    if (stage == 2) {
      const names = ['سهل', 'متوسط', 'صعب'];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (topics[topicIdx] as List<dynamic>)[0].toString(),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            children: [
              for (var l = 0; l < 3; l++)
                FilledButton(onPressed: () => _level(l), child: Text(names[l])),
            ],
          ),
        ],
      );
    }
    if (stage == 3) {
      final q = questions[qi] as List<dynamic>;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('السؤال ${ar(qi + 1)} من ${ar(questions.length)}', style: muted),
          const SizedBox(height: 8),
          Text(
            q[0].toString(),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 14),
          for (var k = 0; k < opts.length; k++) _opt(k),
        ],
      );
    }
    return Column(
      children: [
        const SizedBox(height: 24),
        Text(
          'نتيجتك: ${ar(score)} من ${ar(questions.length)}',
          style: const TextStyle(fontFamily: 'Lalezar', fontSize: 30),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => setState(() {
            stage = 0;
            failed = false;
          }),
          child: const Text('اختبار جديد'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return libScaffold(
      'اختبر معلوماتك',
      ListView(padding: const EdgeInsets.all(16), children: [_body()]),
    );
  }
}

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _athan = false;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _athan = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _push(Widget w) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w));
  }

  Future<void> _toggleAthan() async {
    if (_athan) {
      await player.stop();
      if (mounted) setState(() => _athan = false);
      return;
    }
    setState(() => _athan = true);
    try {
      await player.stop();
      await player.play(AssetSource('azan.mp3'));
    } catch (_) {
      if (mounted) setState(() => _athan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      Capsule(
        title: 'الأسماء الحسنى',
        sub: '٩٩ اسمًا ومعانيها',
        onTap: () => _push(const NamesScreen()),
      ),
      Capsule(
        title: 'الأحاديث',
        sub: 'البخاري ومسلم وأبو داود',
        onTap: () => _push(const HadithScreen()),
      ),
      Capsule(
        title: 'اختبر معلوماتك',
        sub: 'أسئلة شرعية بثلاثة مستويات',
        onTap: () => _push(const QuizScreen()),
      ),
      Capsule(
        title: 'التاريخ الإسلامي',
        sub: 'أحداث وتواريخ',
        onTap: () => _push(const HistoryScreen()),
      ),
      Capsule(
        title: 'دليل العمرة',
        sub: 'الخطوات وأسئلة شائعة',
        onTap: () => _push(const UmrahScreen()),
      ),
      Capsule(
        title: 'مواضع السجود',
        sub: 'آيات السجدة',
        onTap: () => _push(const SajdaScreen()),
      ),
      Capsule(
        title: 'البث المباشر',
        sub: 'مكة والمدينة',
        onTap: () => _push(const TvScreen()),
      ),
      Capsule(
        title: 'الأذان',
        sub: _athan ? 'إيقاف الأذان' : 'تشغيل صوت الأذان',
        on: _athan,
        onTap: _toggleAthan,
      ),
      Capsule(
        title: 'تابعني',
        sub: 'على إنستجرام',
        onTap: () => openUrl(igUrl),
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Heading('المزيد'),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.15,
          children: tiles,
        ),
      ],
    );
  }
}
