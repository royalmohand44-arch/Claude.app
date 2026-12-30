import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'azkar.dart';
import 'common.dart';
import 'data.dart';
import 'home.dart';
import 'library.dart';
import 'quran.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Data.init();
  await Settings.init();
  runApp(const Mr1App());
}

class Mr1App extends StatelessWidget {
  const Mr1App({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: Settings.themeMode,
      builder: (context, mode, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'MR1',
        themeMode: mode,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Shell(),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  static const _pages = <Widget>[
    HomeScreen(),
    PrayerScreen(),
    QuranIndex(),
    AzkarScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: kOrange,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(width: 10),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'MR',
                    style: TextStyle(
                      fontFamily: 'Lalezar',
                      fontSize: 32,
                      letterSpacing: 1.5,
                      color: cs.primary,
                    ),
                  ),
                  const TextSpan(
                    text: '1',
                    style: TextStyle(
                      fontFamily: 'Lalezar',
                      fontSize: 32,
                      letterSpacing: 1.5,
                      color: kOrange,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          InkWell(
            onTap: () => openUrl(igUrl),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    Color(0xFFF9A83B),
                    Color(0xFFE1306C),
                    Color(0xFF833AB4),
                  ],
                ),
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          IconButton(
            icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'تبديل المظهر',
            onPressed: () => Settings.toggleTheme(dark),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        backgroundColor: cs.surface,
        indicatorColor: cs.primary.withAlpha(50),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'المواقيت',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'القرآن',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'الأذكار',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'المزيد',
          ),
        ],
      ),
    );
  }
}
