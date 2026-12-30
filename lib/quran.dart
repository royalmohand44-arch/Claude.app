import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';
import 'data.dart';
import 'logic.dart';

void openMushaf(BuildContext context, int page) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => MushafScreen(start: page.clamp(1, 604).toInt()),
    ),
  );
}

class QuranIndex extends StatefulWidget {
  const QuranIndex({super.key});

  @override
  State<QuranIndex> createState() => _QuranIndexState();
}

class _QuranIndexState extends State<QuranIndex> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final nq = norm(q);
    final list = [
      for (final s in Data.surahs)
        if (q.isEmpty ||
            norm((s as List<dynamic>)[1] as String).contains(nq) ||
            s[0].toString() == q)
          s as List<dynamic>,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Heading('القــرآن الكريم'),
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => q = v.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم السورة أو رقمها',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () => openMushaf(context, Settings.lastPage),
              child: Text('تابع من ص ${ar(Settings.lastPage)}'),
            ),
          ],
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var j = 1; j <= 30; j++)
                Padding(
                  padding: const EdgeInsets.only(left: 6, top: 12),
                  child: ActionChip(
                    label: Text('الجزء ${ar(j)}'),
                    onPressed: () =>
                        openMushaf(context, Data.juz.indexOf(j) + 1),
                  ),
                ),
            ],
          ),
        ),
        for (var i = 0; i < list.length; i++)
          FolderCard(
            tab: folderColors[i % 3],
            onTap: () => openMushaf(context, list[i][3] as int),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: kOrange, width: 1.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    ar(list[i][0]),
                    style: const TextStyle(
                      color: kOrange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        list[i][1] as String,
                        style: const TextStyle(
                          fontFamily: 'Lalezar',
                          fontSize: 22,
                          height: 1.4,
                        ),
                      ),
                      Text(
                        '${list[i][4]} — ${ar(list[i][2])} آية — ص ${ar(list[i][3])}',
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
  }
}

class MushafScreen extends StatefulWidget {
  final int start;
  const MushafScreen({super.key, required this.start});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final PageController _pc = PageController(initialPage: widget.start - 1);
  late int _page = widget.start;

  String _title(int p) {
    final names = <String>{};
    for (final r in Data.pages[p - 1] as List<dynamic>) {
      names.add(Data.suraName((r as List<dynamic>)[0] as int));
    }
    return names.join('، ');
  }

  @override
  void initState() {
    super.initState();
    Settings.saveLastPage(widget.start);
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _title(_page),
              style: const TextStyle(fontFamily: 'Lalezar', fontSize: 20),
            ),
            Text(
              'الجزء ${ar(Data.juz[_page - 1])} — صفحة ${ar(_page)} من ${ar(604)}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.headphones),
            tooltip: 'القارئ',
            onSelected: (i) => setState(() => Settings.saveReciter(i)),
            itemBuilder: (_) => [
              for (var i = 0; i < Data.reciters.length; i++)
                CheckedPopupMenuItem<int>(
                  value: i,
                  checked: i == Settings.reciter,
                  child: Text((Data.reciters[i] as List<dynamic>)[0] as String),
                ),
            ],
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pc,
        itemCount: 604,
        onPageChanged: (i) {
          setState(() => _page = i + 1);
          Settings.saveLastPage(i + 1);
        },
        itemBuilder: (_, i) => MushafPage(i + 1),
      ),
    );
  }
}

class MushafPage extends StatefulWidget {
  final int page;
  const MushafPage(this.page, {super.key});

  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage> {
  String? _sel;
  late final List<PageRow> _rows = buildPage(
    Data.pages[widget.page - 1] as List<dynamic>,
    Data.surahs,
  );

  double _measure(String t, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(fontFamily: 'AmiriQuran', fontSize: size, height: 1.0),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    return tp.width;
  }

  Future<void> _tap(Word w) async {
    setState(() => _sel = w.k);
    final p = w.k.split(':');
    await showAyahSheet(context, int.parse(p[0]), int.parse(p[1]));
    if (mounted) setState(() => _sel = null);
  }

  Widget _word(Word w, TextStyle st, Color selColor) {
    final on = _sel == w.k;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(w),
      child: Container(
        decoration: on
            ? BoxDecoration(
                color: selColor,
                borderRadius: BorderRadius.circular(6),
              )
            : null,
        child: Text(w.t, style: w.mark ? st.copyWith(color: kOrange) : st),
      ),
    );
  }

  Widget _row(PageRow r, double f, Color ink, Color primary, Color selColor) {
    if (r.type == 0) {
      return Container(
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          border: Border.symmetric(
            horizontal: BorderSide(color: kOrange, width: 1.5),
          ),
          color: Color(0x1AE8672A),
        ),
        child: Text(
          r.text,
          style: TextStyle(
            fontFamily: 'Lalezar',
            fontSize: f * .95,
            height: 1.0,
            color: primary,
          ),
        ),
      );
    }
    final st = TextStyle(
      fontFamily: 'AmiriQuran',
      fontSize: f,
      height: 1.0,
      color: ink,
    );
    if (r.type == 1) return Center(child: Text(r.text, style: st));
    return Row(
      mainAxisAlignment: r.center
          ? MainAxisAlignment.center
          : MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < r.words.length; i++) ...[
          if (i > 0 && r.center) SizedBox(width: f * .35),
          _word(r.words[i], st, selColor),
        ],
      ],
    );
  }

  Widget _body(double bw, double bh, Color ink, Color primary, Color selColor) {
    final n = _rows.length;
    if (n == 0 || bw <= 0 || bh <= 0) return const SizedBox();
    final rowH = bh / n;
    final base = math.min(rowH * .62, 44.0);
    var maxNat = 1.0;
    for (final r in _rows) {
      if (r.type != 2) continue;
      var s = (r.words.length - 1) * base * .2;
      for (final w in r.words) {
        s += _measure(w.t, base);
      }
      if (s > maxNat) maxNat = s;
    }
    final f = base * math.min(1.0, bw / maxNat * .985);
    return Column(
      children: [
        for (final r in _rows)
          SizedBox(height: rowH, child: _row(r, f, ink, primary, selColor)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF0F1946) : const Color(0xFFFFFBEF);
    final ink = dark ? const Color(0xFFF2F5FF) : const Color(0xFF1D1A12);
    final selColor = dark ? const Color(0x802D78C8) : const Color(0x99D6F23F);
    final hdStyle = TextStyle(
      fontFamily: 'Lalezar',
      fontSize: 14,
      color: cs.primary,
    );
    final names = <String>{};
    for (final r in Data.pages[widget.page - 1] as List<dynamic>) {
      names.add(Data.suraName((r as List<dynamic>)[0] as int));
    }
    return LayoutBuilder(
      builder: (context, c) {
        final pw = math.max(
          60.0,
          math.min(c.maxWidth - 16, (c.maxHeight - 16) / 1.5),
        );
        return Center(
          child: Container(
            width: pw,
            height: pw * 1.5,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kOrange, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: kOrange, width: 1),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'الجزء ${ar(Data.juz[widget.page - 1])}',
                          style: hdStyle,
                        ),
                        Flexible(
                          child: Text(
                            names.join('، '),
                            style: hdStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: LayoutBuilder(
                        builder: (context, bc) => _body(
                          bc.maxWidth,
                          bc.maxHeight,
                          ink,
                          cs.primary,
                          selColor,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: kOrange),
                      ),
                      child: Text(
                        ar(widget.page),
                        style: const TextStyle(
                          color: kOrange,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> showAyahSheet(BuildContext context, int s, int a) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => AyahSheet(s: s, a: a),
  );
}

String fmtKind(dynamic v) {
  if (v == null) return '';
  if (v is String) return v;
  if (v is List) {
    return v
        .map(
          (x) => x is List
              ? x
                    .map((e) => e.toString())
                    .where((e) => e.isNotEmpty)
                    .join(' — ')
              : x.toString(),
        )
        .join('\n\n');
  }
  return v.toString();
}

class AyahSheet extends StatelessWidget {
  final int s, a;
  const AyahSheet({super.key, required this.s, required this.a});

  static const tabs = [
    ['muy', 'تفسير الميسر'],
    ['sady', 'تفسير السعدي'],
    ['nz', 'أسباب النزول'],
    ['ref', 'تدبّر'],
    ['mean', 'معاني الكلمات'],
    ['tns', 'التناسب'],
    ['gr', 'الإعراب'],
  ];

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * .62;
    return SizedBox(
      height: h,
      child: DefaultTabController(
        length: tabs.length,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'سورة ${Data.suraName(s)} — آية ${ar(a)}',
                      style: const TextStyle(
                        fontFamily: 'Lalezar',
                        fontSize: 20,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => playAyah(s, a),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('استمع'),
                  ),
                ],
              ),
            ),
            TabBar(
              isScrollable: true,
              tabs: [for (final t in tabs) Tab(text: t[1])],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final t in tabs) KindView(kind: t[0], s: s, a: a),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KindView extends StatefulWidget {
  final String kind;
  final int s, a;
  const KindView({
    super.key,
    required this.kind,
    required this.s,
    required this.a,
  });

  @override
  State<KindView> createState() => _KindViewState();
}

class _KindViewState extends State<KindView>
    with AutomaticKeepAliveClientMixin {
  late final Future<dynamic> _f = Data.file(widget.kind, widget.s);

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<dynamic>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError)
          return const Center(child: Text('هذا القسم غير متاح.'));
        final d = snap.data;
        final v = d is Map ? d['${widget.a}'] : null;
        final text = fmtKind(v);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              text.isEmpty ? 'لا توجد بيانات لهذه الآية في هذا القسم.' : text,
              style: text.isEmpty
                  ? const TextStyle(fontSize: 16)
                  : quranStyle(21),
            ),
          ],
        );
      },
    );
  }
}
