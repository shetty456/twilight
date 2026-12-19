import 'package:flutter/material.dart';

abstract final class CalendarPaper {
  static const background = Color(0xFFF7EEDC);
  static const sheet = Color(0xFFFFFBF0);
  static const emptyCell = Color(0xFFEFE1C5);
  static const sundayCell = Color(0xFFFAEBE0);
  static const gold = Color(0xFFEDC66F);
  static const weekday = Color(0xFFF1D58E);
  static const ink = Color(0xFF271812);
  static const secondaryInk = Color(0xFF684735);
  static const maroon = Color(0xFF751E22);
  static const red = Color(0xFFAA241F);
  static const rule = Color(0xFF9E7354);
  static const gridRule = Color(0xFFC7A680);
  static const today = Color(0xFFF9DA89);
  static const todayRule = Color(0xFF9B5316);
  static const displayFont = 'NotoSerifKannada';
}

class CalendarMasthead extends StatelessWidget {
  const CalendarMasthead({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CalendarPaper.maroon,
        border: Border.symmetric(
          horizontal: BorderSide(color: CalendarPaper.gold, width: 2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Expanded(child: _MastheadRules()),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CalendarPaper.sheet,
                    fontFamily: CalendarPaper.displayFont,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const Expanded(child: _MastheadRules()),
          ],
        ),
      ),
    );
  }
}

class _MastheadRules extends StatelessWidget {
  const _MastheadRules();

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Divider(height: 1, color: CalendarPaper.gold),
      SizedBox(height: 3),
      Divider(height: 1, color: CalendarPaper.gold),
    ],
  );
}
