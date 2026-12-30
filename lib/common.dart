import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const igUrl = 'https://www.instagram.com/iammuhannd?jplx=eTdkejRqMnBmYXc2';
const kYellow = Color(0xFFDDAE45);
const kPurple = Color(0xFF9A6FBF);
const kBlue = Color(0xFF8FA8E0);
const kLime = Color(0xFFDFFF00);
const kOrange = Color(0xFFE8672A);
const folderColors = [kYellow, kPurple, kBlue];

Future<void> openUrl(String u) async {
  await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  const lightBg = Color(0xFFECDDD3),
      lightSf = Color(0xFFF7EFE9),
      green = Color(0xFF3E6B4A);
  const darkBg = Color(0xFF0B1230),
      darkSf = Color(0xFF141E4A),
      mint = Color(0xFF4DE0C0);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: dark ? mint : green,
        brightness: b,
      ).copyWith(
        primary: dark ? mint : green,
        onPrimary: dark ? darkBg : lightSf,
        surface: dark ? darkSf : lightSf,
        onSurface: dark ? const Color(0xFFF2F5FF) : const Color(0xFF1D3828),
        secondary: kOrange,
        outlineVariant: dark
            ? const Color(0x26FFFFFF)
            : const Color(0x291D3828),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? darkBg : lightBg,
    fontFamily: 'Tajawal',
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? darkBg : lightBg,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}

BoxDecoration panel(BuildContext c, {double r = 22}) {
  final cs = Theme.of(c).colorScheme;
  return BoxDecoration(
    color: cs.surface,
    borderRadius: BorderRadius.circular(r),
    border: Border.all(color: cs.outlineVariant),
  );
}

TextStyle quranStyle(double size, {Color? color}) => TextStyle(
  fontFamily: 'AmiriQuran',
  fontSize: size,
  height: 2.0,
  color: color,
);

/// Page title shown as a highlighted block (from the visual identity).
class Heading extends StatelessWidget {
  final String text;
  const Heading(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF2D78C8) : const Color(0xFF3E6B4A),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Lalezar',
            fontSize: 28,
            height: 1.5,
            color: dark ? Colors.white : const Color(0xFFF7EFE9),
          ),
        ),
      ),
    );
  }
}

/// A card with a folder tab on top.
class FolderCard extends StatelessWidget {
  final Color tab;
  final Widget child;
  final VoidCallback? onTap;
  const FolderCard({
    super.key,
    required this.tab,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const radius = BorderRadius.only(
      topLeft: Radius.circular(4),
      topRight: Radius.circular(22),
      bottomLeft: Radius.circular(16),
      bottomRight: Radius.circular(16),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -9,
            right: 14,
            child: Container(
              width: 46,
              height: 10,
              decoration: BoxDecoration(
                color: tab,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
              ),
            ),
          ),
          Material(
            color: cs.surface,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: cs.outlineVariant),
            ),
            child: InkWell(
              onTap: onTap,
              customBorder: const RoundedRectangleBorder(borderRadius: radius),
              child: Padding(padding: const EdgeInsets.all(14), child: child),
            ),
          ),
        ],
      ),
    );
  }
}

/// Arched capsule tile (prayer times, shortcuts).
class Capsule extends StatelessWidget {
  final String title, sub;
  final bool on;
  final VoidCallback? onTap, onLong;
  const Capsule({
    super.key,
    required this.title,
    required this.sub,
    this.on = false,
    this.onTap,
    this.onLong,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    final lime = dark ? kLime : const Color(0xFFD6F23F);
    const ink = Color(0xFF14210A);
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLong,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 22, 10, 14),
        decoration: BoxDecoration(
          color: on ? lime : cs.surface,
          border: Border.all(color: on ? lime : cs.outlineVariant),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(70),
            topRight: Radius.circular(70),
            bottomLeft: Radius.circular(22),
            bottomRight: Radius.circular(22),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.rotate(
              angle: math.pi / 4,
              child: Container(width: 9, height: 9, color: kOrange),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lalezar',
                fontSize: 21,
                height: 1.3,
                color: on ? ink : cs.primary,
              ),
            ),
            Text(
              sub,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: on ? ink : cs.onSurface.withAlpha(170),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
