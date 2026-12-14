import 'package:flutter/material.dart';

/// ألوان التطبيق
class C {
  static const bg = Color(0xFF0A0F1C);
  static const card = Color(0xFF121C31);
  static const card2 = Color(0xFF16223B);
  static const line = Color(0xFF22304D);
  static const txt = Color(0xFFE8EEFB);
  static const muted = Color(0xFF94A3BD);
  static const accent = Color(0xFF3DDC97);
  static const accent2 = Color(0xFF38BDF8);
  static const warn = Color(0xFFFBBF24);
  static const bad = Color(0xFFF87171);
  static const good = Color(0xFF4ADE80);
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.accent,
      secondary: C.accent2,
      surface: C.card,
      onSurface: C.txt,
    ),
    textTheme: base.textTheme.apply(bodyColor: C.txt, displayColor: C.txt).copyWith(
          bodyMedium: const TextStyle(color: C.txt, height: 1.6, fontSize: 14),
          bodySmall: const TextStyle(color: C.muted, height: 1.6, fontSize: 12),
        ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF0C1526),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.accent2),
      ),
      labelStyle: const TextStyle(color: C.muted),
      hintStyle: const TextStyle(color: C.muted),
    ),
  );
}

class AppCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final EdgeInsets padding;
  const AppCard({super.key, this.title, required this.child, this.padding = const EdgeInsets.all(14)});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding,
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: C.txt)),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}

class Note extends StatelessWidget {
  final String text;
  final Color? color;
  const Note(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(text, style: TextStyle(fontSize: 12.5, color: color ?? C.muted, height: 1.7)),
      );
}

class Mono extends StatelessWidget {
  final String text;
  const Mono(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          text,
          style: const TextStyle(fontSize: 12.5, color: C.accent2, fontFamily: 'monospace'),
        ),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const Pill(this.text, {super.key, this.bg = const Color(0xFF0F1A2D), this.fg = C.muted});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.line)),
        child: Text(text, style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600)),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: C.txt)),
      );
}
