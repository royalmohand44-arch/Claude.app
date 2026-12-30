import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'data.dart';
import 'logic.dart';

class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});

  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  String q = '';
  bool busy = false;

  Future<void> _hisn() async {
    setState(() => busy = true);
    try {
      final j = await getJson(
        'https://www.hisnmuslim.com/api/ar/27.json',
      ) as Map<String, dynamic>;
      final k = j.keys.first;
      final items = <List<dynamic>>[];
      for (final x in j[k] as List<dynamic>) {
        items.add([
          'حصن المسلم: $k',
          '${x['ARABIC_TEXT'] ?? ''}'.trim(),
          '${x['LANGUAGE_ARABIC_TRANSLATED_TEXT'] ?? ''}'.trim(),
          int.tryParse('${x['REPEAT']}') ?? 1,
        ]);
      }
      Data.azkarCats['حصن المسلم: $k'] = items;
      if (mounted) setState(() => busy = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يحتاج هذا القسم اتصالًا بالإنترنت.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final nq = norm(q);
    final cats = [
      for (final k in Data.azkarCats.keys)
        if (q.isEmpty || norm(k).contains(nq)) k,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            const Expanded(child: Heading('الأذكـــار')),
            TextButton.icon(
              onPressed: busy ? null : _hisn,
              icon: busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_download_outlined),
              label: const Text('حصن المسلم'),
            ),
          ],
        ),
        TextField(
          onChanged: (v) => setState(() => q = v.trim()),
          decoration: InputDecoration(
            hintText: 'ابحث في الأذكار',
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        for (var i = 0; i < cats.length; i++)
          FolderCard(
            tab: folderColors[i % 3],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => AzkarDetail(cat: cats[i]),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    cats[i],
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  ar(Data.azkarCats[cats[i]]!.length),
                  style: TextStyle(color: cs.onSurface.withAlpha(170)),
                ),
                const Icon(Icons.chevron_left),
              ],
            ),
          ),
      ],
    );
  }
}

class AzkarDetail extends StatelessWidget {
  final String cat;
  const AzkarDetail({super.key, required this.cat});

  @override
  Widget build(BuildContext context) {
    final items = Data.azkarCats[cat] ?? const <List<dynamic>>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          cat,
          style: const TextStyle(fontFamily: 'Lalezar', fontSize: 22),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        itemBuilder: (_, i) => ZikrCard(items[i]),
      ),
    );
  }
}

class ZikrCard extends StatefulWidget {
  final List<dynamic> z; // [category, text, description, count]
  const ZikrCard(this.z, {super.key});

  @override
  State<ZikrCard> createState() => _ZikrCardState();
}

class _ZikrCardState extends State<ZikrCard> {
  late int left = widget.z[3] as int;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = widget.z[3] as int;
    final done = left <= 0;
    final desc = widget.z[2] as String;
    return Opacity(
      opacity: done ? 0.5 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: panel(context),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.z[1] as String, style: quranStyle(22)),
                  if (desc.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        desc,
                        style: TextStyle(
                          color: cs.onSurface.withAlpha(170),
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () {
                if (left > 0) {
                  setState(() => left--);
                  HapticFeedback.lightImpact();
                }
              },
              child: SizedBox(
                width: 66,
                height: 66,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 66,
                      height: 66,
                      child: CircularProgressIndicator(
                        value: 1 - left / total,
                        strokeWidth: 6,
                        backgroundColor: cs.outlineVariant,
                        color: kOrange,
                      ),
                    ),
                    Text(
                      done ? '✓' : ar(left),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NamesScreen extends StatefulWidget {
  const NamesScreen({super.key});

  @override
  State<NamesScreen> createState() => _NamesScreenState();
}

class _NamesScreenState extends State<NamesScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final nq = norm(q);
    final shown = <int>[
      for (var i = 0; i < Data.names.length; i++)
        if (q.isEmpty ||
            norm(
              '${(Data.names[i] as List<dynamic>)[0]} ${(Data.names[i] as List<dynamic>)[1]}',
            ).contains(nq))
          i,
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'أسمــاء الله الحُسنى',
          style: TextStyle(fontFamily: 'Lalezar', fontSize: 22),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          TextField(
            onChanged: (v) => setState(() => q = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث في الأسماء ومعانيها',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          for (final i in shown)
            FolderCard(
              tab: folderColors[i % 3],
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    '${ar(i + 1)}. ${(Data.names[i] as List<dynamic>)[0]}',
                    style: const TextStyle(fontFamily: 'Lalezar', fontSize: 22),
                  ),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${(Data.names[i] as List<dynamic>)[1]}',
                        style: TextStyle(
                          color: cs.onSurface.withAlpha(200),
                          fontSize: 16,
                          height: 1.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
